import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:prewev/ai/prescription_reader.dart';

/// Reads a prescription with Google Gemini, using the user's own API key
/// (D-064). Uses dart:io's HttpClient, so no extra package is needed.
class GeminiReader implements PrescriptionReader {
  /// Preferred models, best first. Google renames models often, so the
  /// app also asks Google which models this key can use (see
  /// [chooseModels]) and uses these names only if they are on that list,
  /// or when the list cannot be read.
  static List<String> models = ['gemini-3.6-flash', 'gemini-3.5-flash-lite'];

  /// The models found for this key (asked once per app start).
  static List<String>? _found;

  /// For tests.
  static void resetModels() => _found = null;

  static const String _host = 'generativelanguage.googleapis.com';

  /// How long to wait for Google.
  /// How long one model may take. When it is slower, the next model is
  /// tried (the user can also tap "phone-এ পড়ুন" at any time).
  static Duration timeout = const Duration(seconds: 60);

  static void _log(String line) {
    if (kDebugMode) debugPrint('PreWev AI: $line');
  }

  /// Tests replace this to answer without the internet:
  /// (url, key, body or null for GET) → (status code, response text).
  static Future<(int, String)> Function(Uri url, String key, String? body) send = _send;

  final String apiKey;

  GeminiReader(this.apiKey);

  /// What we ask Gemini. The answer must be JSON in exactly this shape.
  static const String prompt = '''
You read doctors' prescriptions from Bangladesh and other countries. They may be handwritten, printed, or mixed, in English and/or Bangla.
Return ONLY JSON in this shape:
{"doctor": string or null, "date": "YYYY-MM-DD" or null,
 "medicines": [{"name": string, "pattern": [morning, noon, night] numbers or null, "food": "before" | "after" | null, "days": integer or null, "ongoing": boolean, "form": "tablet" | "capsule" | "syrup" | "drop" | "cream" | "inhaler" | "injection" | "other", "unsure": boolean, "note": string}]}
Rules:
- "name" is the medicine brand or generic name with strength as written, e.g. "Napa Extend 665mg". Fix obvious spelling of well-known medicine names.
- "pattern": "1+0+1" means [1,0,1]; four times a day "1+1+1+1" means [1,1,1,1]; "½+0+½" means [0.5,0,0.5]; Bangla digits count too (১+০+১). BD = twice daily [1,0,1], TDS = [1,1,1], OD/HS = once [0,0,1] unless the time is written.
- If only "twice daily" / "২ বার" is written without times, use morning and night, e.g. [1,0,1] (or [2,0,2] for 2 drops). Once daily without a time = night [0,0,1] unless written.
- "form": Tab = tablet, Cap = capsule, Syp/Susp = syrup, drops (eye, ear, nasal) = drop, cream/ointment/gel = cream.
- "food": খাবার আগে / before meal / AC = "before"; খাবার পরে / after meal / PC = "after".
- "days": "৭ দিন" / "7 days" = 7; "১ মাস" = 30. "চলবে" / continue / long term: "days": null and "ongoing": true; otherwise "ongoing": false.
- If you are not sure about a medicine name or its numbers, set "unsure": true and say why in "note" in under 8 words, in Bangla.
- Do not include tests, advice, or the doctor's degrees as medicines.
- "date": only if the day, month and full year can be read; if any part is cut off or unclear, null.
- If the picture is not a prescription, return {"doctor": null, "date": null, "medicines": []}.''';

  @override
  Future<AiReadResult> read(List<AiPicture> pictures) async {
    try {
      return await _read(pictures);
    } on AiReadException {
      rethrow;
    } catch (e) {
      // Anything unexpected is logged and shown as "Google not answering".
      _log('unexpected: ${e.runtimeType}: $e');
      throw AiReadException(AiProblem.busy, '$e');
    }
  }

  Future<AiReadResult> _read(List<AiPicture> pictures) async {
    if (apiKey.trim().isEmpty) throw const AiReadException(AiProblem.off);
    final size = pictures.fold<int>(0, (sum, p) => sum + p.bytes.length);
    _log('sending ${pictures.length} picture(s), ${(size / 1024 / 1024).toStringAsFixed(1)} MB');
    final parts = [
      {'text': prompt},
      for (final p in pictures)
        {
          'inline_data': {'mime_type': p.mimeType, 'data': base64Encode(p.bytes)},
        },
    ];
    // Gemini 3 models think before answering; "low" is enough for reading
    // and much faster. Older models don't know this setting.
    String bodyFor(bool lowThinking) => jsonEncode({
          'contents': [
            {'parts': parts},
          ],
          'generationConfig': {
            'temperature': 0,
            'responseMimeType': 'application/json',
            if (lowThinking) 'thinkingConfig': {'thinkingLevel': 'low'},
          },
        });

    AiReadException? last;
    for (final model in await _modelsToTry()) {
      final url = Uri.https(_host, '/v1beta/models/$model:generateContent');
      var lowThinking = model.startsWith('gemini-3');
      var started = DateTime.now();
      (int, String) answer;
      try {
        answer = await _call(url, bodyFor(lowThinking));
        // A model that does not know the setting: once more without it.
        if (lowThinking && answer.$1 == 400 && answer.$2.toLowerCase().contains('thinking')) {
          _log('$model does not take thinkingLevel; asking again without it');
          lowThinking = false;
          started = DateTime.now();
          answer = await _call(url, bodyFor(false));
        }
      } on AiReadException catch (e) {
        final seconds = DateTime.now().difference(started).inSeconds;
        _log('$model → ${e.problem.name} after $seconds s ${e.detail}');
        // Too slow: the next (faster) model may still manage.
        if (e.problem == AiProblem.busy) {
          last = e;
          continue;
        }
        rethrow;
      }
      final (status, text) = answer;
      final seconds = DateTime.now().difference(started).inSeconds;
      if (status == 200) {
        _log('$model → OK ($seconds s)');
        try {
          return parseAnswer(text);
        } on AiReadException catch (e) {
          _log('answer not understood: ${e.detail}');
          rethrow;
        }
      }
      // Only Google's error text is logged — never the key or the picture.
      _log('$model → HTTP $status ($seconds s): ${_short(text)}');
      last = problemFor(status, text);
      // Over the limit, gone, or Google busy: try the next model.
      if (status == 429 || status == 404 || status >= 500) {
        if (status == 404) _found = null; // ask Google for the list again next time
        continue;
      }
      throw last;
    }
    throw last ?? const AiReadException(AiProblem.busy);
  }

  static String _short(String text) {
    final t = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t.length > 300 ? '${t.substring(0, 300)}…' : t;
  }

  /// The models to try for this key: asked from Google once per app start.
  /// If the list cannot be read, the preferred [models] are tried.
  Future<List<String>> _modelsToTry() async {
    final found = _found;
    if (found != null && found.isNotEmpty) return found;
    try {
      final (status, text) = await _call(Uri.https(_host, '/v1beta/models', {'pageSize': '200'}), null);
      if (status == 200) {
        final chosen = chooseModels(text);
        if (chosen.isNotEmpty) {
          _found = chosen;
          _log('models for this key: ${chosen.join(', ')}');
          return chosen;
        }
      }
      _log('model list not read: HTTP $status ${_short(text)}');
    } catch (e) {
      _log('model list not read: $e');
    }
    return models;
  }

  /// From Google's model list, the "flash" models that can read pictures,
  /// best first: our preferred names, then newer stable ones, then "lite"
  /// ones as the fallback. At most 3. Public for tests.
  static List<String> chooseModels(String listJson) {
    try {
      final map = jsonDecode(listJson) as Map<String, dynamic>;
      final names = <String>[];
      for (final m in (map['models'] as List<dynamic>? ?? const [])) {
        if (m is! Map) continue;
        final methods = (m['supportedGenerationMethods'] as List<dynamic>? ?? const []);
        if (!methods.contains('generateContent')) continue;
        final name = (m['name'] ?? '').toString().replaceFirst('models/', '');
        const skip = ['image', 'tts', 'live', 'audio', 'embedding', 'robotics', 'computer', 'thinking', 'learnlm'];
        if (!name.startsWith('gemini-') || !name.contains('flash') || skip.any(name.contains)) continue;
        names.add(name);
      }
      double version(String n) => double.tryParse(RegExp(r'gemini-(\d+(\.\d+)?)').firstMatch(n)?.group(1) ?? '') ?? 0;
      bool unstable(String n) => n.contains('preview') || n.contains('exp');
      int score(String n) {
        final preferred = models.indexOf(n);
        if (preferred >= 0) return -1000 + preferred;
        return (n.contains('lite') ? 500 : 0) + (unstable(n) ? 200 : 0) - (version(n) * 10).round();
      }

      names.sort((a, b) => score(a).compareTo(score(b)));
      final best = names.where((n) => !n.contains('lite')).take(2).toList();
      final lite = names.where((n) => n.contains('lite')).take(1).toList();
      return [...best, ...lite];
    } catch (_) {
      return const [];
    }
  }

  /// Checks the key with a small request ("পরীক্ষা করে চালু করুন").
  /// Returns normally when the key works; throws [AiReadException].
  static Future<void> testKey(String key) async {
    if (key.trim().isEmpty) throw const AiReadException(AiProblem.badKey);
    final url = Uri.https(_host, '/v1beta/models', {'pageSize': '200'});
    final (status, text) = await GeminiReader(key)._call(url, null);
    if (status == 200) {
      // The same list tells which models this key can use.
      final chosen = chooseModels(text);
      _found = chosen.isEmpty ? null : chosen;
      _log('key works; models: ${chosen.isEmpty ? '(list empty, using defaults)' : chosen.join(', ')}');
      return;
    }
    _log('key check → HTTP $status: ${_short(text)}');
    throw problemFor(status, text);
  }

  Future<(int, String)> _call(Uri url, String? body) async {
    try {
      return await send(url, apiKey.trim(), body).timeout(timeout);
    } on TimeoutException {
      throw const AiReadException(AiProblem.busy, 'timeout');
    } on SocketException catch (e) {
      throw AiReadException(AiProblem.noInternet, e.message);
    } on HandshakeException catch (e) {
      throw AiReadException(AiProblem.noInternet, e.message);
    } on HttpException catch (e) {
      throw AiReadException(AiProblem.busy, e.message);
    }
  }

  static Future<(int, String)> _send(Uri url, String key, String? body) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = body == null ? await client.getUrl(url) : await client.postUrl(url);
      // The key goes in a header, never in the address.
      request.headers.set('x-goog-api-key', key);
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(body));
      }
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      return (response.statusCode, text);
    } finally {
      client.close(force: true);
    }
  }

  /// Google's error → our [AiProblem].
  static AiReadException problemFor(int status, String text) {
    final lower = text.toLowerCase();
    if (status == 429) return const AiReadException(AiProblem.limit);
    if (status == 401 || status == 403) return const AiReadException(AiProblem.badKey);
    if (status == 400 && (lower.contains('api key') || lower.contains('api_key'))) {
      return const AiReadException(AiProblem.badKey);
    }
    return AiReadException(AiProblem.busy, 'HTTP $status');
  }

  /// Gemini's reply → [AiReadResult]. Public for tests.
  static AiReadResult parseAnswer(String text) {
    try {
      final outer = jsonDecode(text) as Map<String, dynamic>;
      final candidates = outer['candidates'] as List<dynamic>? ?? const [];
      if (candidates.isEmpty) {
        throw AiReadException(AiProblem.badAnswer, 'no candidates ${outer['promptFeedback'] ?? ''}');
      }
      final first = candidates.first as Map;
      final parts = (first['content'] as Map?)?['parts'] as List<dynamic>? ?? const [];
      // Thinking models may add "thought" parts: only the answer counts.
      final inner = parts.where((p) => p is Map && p['thought'] != true).map((p) => (p as Map)['text'] ?? '').join();
      if (inner.trim().isEmpty) {
        throw AiReadException(AiProblem.badAnswer, 'empty answer, finishReason ${first['finishReason']}');
      }
      return parseJson(inner);
    } on AiReadException {
      rethrow;
    } catch (e) {
      throw AiReadException(AiProblem.badAnswer, '$e');
    }
  }

  /// The JSON we asked for → [AiReadResult]. Accepts ```json fences.
  static AiReadResult parseJson(String raw) {
    var t = raw.trim();
    if (t.startsWith('```')) {
      t = t.replaceFirst(RegExp(r'^```[a-zA-Z]*'), '').replaceFirst(RegExp(r'```$'), '').trim();
    }
    final map = jsonDecode(t) as Map<String, dynamic>;
    final meds = <AiMedicine>[];
    for (final m in (map['medicines'] as List<dynamic>? ?? const [])) {
      if (m is! Map) continue;
      final name = (m['name'] ?? '').toString().trim();
      if (name.isEmpty) continue;
      List<double>? pattern;
      final p = m['pattern'];
      if (p is List && (p.length == 3 || p.length == 4) && p.every((v) => v is num)) {
        pattern = [for (final v in p) (v as num).toDouble()];
      }
      final food = switch (m['food']) {
        'before' => AiFood.before,
        'after' => AiFood.after,
        _ => null,
      };
      final days = m['days'] is num ? (m['days'] as num).round() : null;
      meds.add(AiMedicine(
        name: name,
        pattern: pattern,
        food: food,
        days: (days != null && days > 0 && days <= 365) ? days : null,
        ongoing: m['ongoing'] == true,
        form: (m['form'] ?? '').toString(),
        unsure: m['unsure'] == true,
        note: (m['note'] ?? '').toString().trim(),
      ));
    }
    final doctor = (map['doctor'] ?? '').toString().trim();
    return AiReadResult(
      doctorName: doctor.isEmpty ? null : doctor,
      date: DateTime.tryParse((map['date'] ?? '').toString()),
      medicines: meds,
    );
  }
}
