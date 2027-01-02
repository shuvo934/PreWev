import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/ai/ai_settings.dart';
import 'package:prewev/ai/gemini_reader.dart';
import 'package:prewev/ai/prescription_reader.dart';

// AI prescription reading (D-064): Gemini's answer is understood, errors
// become the right message, models fall back, and the key is kept safe.

/// Gemini's reply around our JSON.
String envelope(String json) =>
    '{"candidates":[{"content":{"parts":[{"text":${jsonEncode(json)}}]}}]}';

void main() {
  late Future<(int, String)> Function(Uri, String, String?) realSend;
  setUp(() {
    realSend = GeminiReader.send;
    GeminiReader.resetModels();
    SharedPreferences.setMockInitialValues({});
    AiSettings.instance
      ..box = MemorySecretBox()
      ..resetForTests();
  });
  tearDown(() => GeminiReader.send = realSend);

  test('AI: the JSON answer becomes medicines with dose, food and days', () {
    final r = GeminiReader.parseJson('''```json
{"doctor": "Dr. Samia Rahman", "date": "2026-12-28",
 "medicines": [
  {"name": "Napa Extend 665mg", "pattern": [1, 0, 1], "food": "after", "days": 5, "unsure": false, "note": ""},
  {"name": "Fexo 120mg", "pattern": [0, 0, 1], "food": null, "days": null, "unsure": true, "note": "দিন স্পষ্ট নয়"},
  {"name": "", "pattern": null},
  {"name": "Sergel 20mg", "pattern": [1, 0], "food": "before", "days": 9999}
 ]}
```''');
    expect(r.doctorName, 'Dr. Samia Rahman');
    expect(r.date, DateTime(2026, 12, 28));
    expect(r.medicines.map((m) => m.name), ['Napa Extend 665mg', 'Fexo 120mg', 'Sergel 20mg']);
    expect(r.medicines[0].pattern, [1, 0, 1]);
    expect(r.medicines[0].food, AiFood.after);
    expect(r.medicines[0].days, 5);
    expect(r.medicines[1].unsure, isTrue);
    expect(r.medicines[1].note, 'দিন স্পষ্ট নয়');
    expect(r.medicines[2].pattern, isNull); // not three numbers
    expect(r.medicines[2].days, isNull); // not believable
    expect(r.medicines[2].food, AiFood.before);

    final again = GeminiReader.parseAnswer(envelope('{"doctor": null, "date": null, "medicines": []}'));
    expect(again.medicines, isEmpty);
    expect(again.doctorName, isNull);
    expect(() => GeminiReader.parseAnswer('not json'), throwsA(isA<AiReadException>()));
  });

  test('AI: over the limit tries the next model; other errors become messages', () async {
    final asked = <String>[];
    GeminiReader.send = (url, key, body) async {
      expect(key, 'AIzaTEST1234');
      if (body == null) return (500, ''); // the model list can't be read: preferred names
      asked.add(url.path);
      if (url.path.contains(GeminiReader.models.first)) return (429, '{"error":{"status":"RESOURCE_EXHAUSTED"}}');
      return (200, envelope('{"medicines":[{"name":"Napa 500mg","pattern":[1,1,1]}]}'));
    };
    final result = await GeminiReader(' AIzaTEST1234 ').read([AiPicture(Uint8ListFake.bytes, 'image/jpeg')]);
    expect(result.medicines.single.name, 'Napa 500mg');
    expect(asked, hasLength(2));

    Future<AiProblem> problemFor((int, String) answer) async {
      GeminiReader.send = (url, key, body) async => answer;
      try {
        await GeminiReader('AIzaTEST1234').read([AiPicture(Uint8ListFake.bytes, 'image/png')]);
      } on AiReadException catch (e) {
        return e.problem;
      }
      return AiProblem.off;
    }

    expect(await problemFor((429, '')), AiProblem.limit); // every model over the limit
    expect(await problemFor((403, '')), AiProblem.badKey);
    expect(await problemFor((400, '{"error":{"message":"API key not valid"}}')), AiProblem.badKey);
    expect(await problemFor((503, '')), AiProblem.busy);

    GeminiReader.send = (url, key, body) async => throw const SocketException('no network');
    await expectLater(
      GeminiReader('AIzaTEST1234').read([AiPicture(Uint8ListFake.bytes, 'image/png')]),
      throwsA(isA<AiReadException>().having((e) => e.problem, 'problem', AiProblem.noInternet)),
    );
    await expectLater(
      GeminiReader('').read([AiPicture(Uint8ListFake.bytes, 'image/png')]),
      throwsA(isA<AiReadException>().having((e) => e.problem, 'problem', AiProblem.off)),
    );
  });

  test('AI settings: a working key is saved and masked; a bad one is not saved', () async {
    final ai = AiSettings.instance;
    final box = ai.box as MemorySecretBox;
    GeminiReader.send = (url, key, body) async => key == 'AIzaGOOD5678xyz' ? (200, '{}') : (400, 'API key not valid');

    await expectLater(ai.testAndSave('AIzaBAD'), throwsA(isA<AiReadException>()));
    expect(ai.hasKey, isFalse);
    expect(box.values, isEmpty);

    await ai.testAndSave('  AIzaGOOD5678xyz ');
    expect(ai.active, isTrue);
    expect(ai.maskedKey, 'AIza••••••••8xyz');
    expect(box.values.values.single, 'AIzaGOOD5678xyz');
    expect(ai.reader, isA<GeminiReader>());

    await ai.countOne();
    await ai.countOne();
    expect(ai.todayCount, 2);

    await ai.setOn(false);
    expect(ai.active, isFalse);
    expect(ai.reader, isNull);

    // Read back after a restart.
    ai.resetForTests();
    await ai.load();
    expect(ai.hasKey, isTrue);
    expect(ai.switchOn, isFalse);
    expect(ai.todayCount, 2);

    await ai.removeKey();
    expect(ai.hasKey, isFalse);
    expect(box.values, isEmpty);
  });

  test('AI: Gemini 3 is asked to think less; a slow model gives way to the next', () async {
    final bodies = <String>[];
    GeminiReader.send = (url, key, body) async {
      if (body == null) return (500, '');
      bodies.add(body);
      // The first model does not know thinkingLevel: asked again without it.
      if (bodies.length == 1) return (400, 'Invalid JSON payload received. Unknown name "thinkingLevel"');
      return (200, envelope('{"medicines":[{"name":"Rynex Nasal Drop 0.05%","pattern":[2,0,2],"form":"drop"}]}'));
    };
    final r = await GeminiReader('AIzaTEST1234').read([AiPicture(Uint8ListFake.bytes, 'image/png')]);
    expect(bodies.first, contains('"thinkingLevel":"low"'));
    expect(bodies[1], isNot(contains('thinkingLevel')));
    expect(r.medicines.single.form, 'drop');

    // The first model never answers: after the time limit the next one reads.
    final realTimeout = GeminiReader.timeout;
    addTearDown(() => GeminiReader.timeout = realTimeout);
    GeminiReader.timeout = const Duration(milliseconds: 50);
    final asked = <String>[];
    GeminiReader.send = (url, key, body) {
      if (body == null) return Future.value((500, ''));
      asked.add(url.path);
      if (url.path.contains(GeminiReader.models.first)) return Completer<(int, String)>().future;
      return Future.value((200, envelope('{"medicines":[{"name":"Napa One"}]}')));
    };
    final again = await GeminiReader('AIzaTEST1234').read([AiPicture(Uint8ListFake.bytes, 'image/png')]);
    expect(again.medicines.single.name, 'Napa One');
    expect(asked, hasLength(2));
  });

  test('AI: the models this key can use are picked from Google\'s list', () {
    const list = '''{"models": [
      {"name": "models/gemini-2.5-flash", "supportedGenerationMethods": ["generateContent"]},
      {"name": "models/gemini-3.7-flash", "supportedGenerationMethods": ["generateContent", "countTokens"]},
      {"name": "models/gemini-3.8-flash-preview", "supportedGenerationMethods": ["generateContent"]},
      {"name": "models/gemini-3.5-flash-lite", "supportedGenerationMethods": ["generateContent"]},
      {"name": "models/gemini-3.6-flash-image", "supportedGenerationMethods": ["generateContent"]},
      {"name": "models/gemini-3.1-pro", "supportedGenerationMethods": ["generateContent"]},
      {"name": "models/text-embedding-004", "supportedGenerationMethods": ["embedContent"]}
    ]}''';
    // gemini-3.6-flash (preferred) is not on this list: newest stable first, then lite.
    expect(GeminiReader.chooseModels(list), ['gemini-3.7-flash', 'gemini-2.5-flash', 'gemini-3.5-flash-lite']);
    expect(GeminiReader.chooseModels('{"models": []}'), isEmpty);
    expect(GeminiReader.chooseModels('not json'), isEmpty);
  });
}

/// A few bytes standing in for a picture.
class Uint8ListFake {
  static final bytes = Uint8List.fromList([1, 2, 3]);
}
