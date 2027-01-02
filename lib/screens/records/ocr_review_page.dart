import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/ai/ai_pictures.dart';
import 'package:prewev/ai/ai_settings.dart';
import 'package:prewev/ai/prescription_reader.dart';
import 'package:prewev/localization/ai_strings.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/medicine_list_strings.dart';
import 'package:prewev/medicines/medicine_list.dart';
import 'package:prewev/models/medicine.dart';
import 'package:prewev/screens/more/ai_settings_page.dart';
import 'package:prewev/screens/records/attachment_viewer_page.dart';
import 'package:prewev/screens/records/prescription_form_page.dart';
import 'package:prewev/screens/records/widgets/add_prescription_sheet.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/attachment_picker.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/utilities/ocr_reader.dart';
import 'package:prewev/utilities/prescription_parser.dart';
import 'package:prewev/widgets/attachment_thumb.dart';
import 'package:prewev/widgets/bin_icon.dart';
import 'package:prewev/widgets/confirm_dialog.dart';
import 'package:prewev/widgets/form_bits.dart';

/// "পড়া লেখা যাচাই" (approved design E3, ধাপ E-c).
///
/// Reads the photo or PDF on the phone, then shows each possible medicine
/// with "যাচাই করুন". Only medicines the user marks "ঠিক আছে" go forward;
/// nothing is saved on this page (spec 8.1).
///
/// D-054 (designs E3b–E3d): "বদলান" picks another photo or PDF and reads it
/// again (asking first if medicines were confirmed or fixed). "এগিয়ে যান"
/// keeps this page underneath, so back from the details form returns here
/// exactly as it was; saving there closes both pages.
///
/// Open with: Navigator.pushNamed(context, OcrReviewPage.id, arguments: pendingAttachment)
class OcrReviewPage extends StatefulWidget {
  static const String id = 'ocr_review_page';

  const OcrReviewPage({super.key});

  @override
  State<OcrReviewPage> createState() => _OcrReviewPageState();
}

class _OcrReviewPageState extends State<OcrReviewPage> {
  late PendingAttachment _attachment;
  bool _started = false;
  bool _reading = true;
  bool _failed = false;
  List<MedicineSuggestion> _suggestions = [];
  final Set<MedicineSuggestion> _confirmed = {};

  /// Medicines the user fixed with ✏️ (lost too if the photo is changed).
  final Set<MedicineSuggestion> _fixed = {};
  DateTime? _date;

  /// AI reading (D-066, designs A4–A6).
  bool _aiReading = false; // A4: "AI পড়ছে…"
  bool _byAi = false; // A5: the results came from AI
  AiProblem? _aiProblem; // A6: AI could not read; the phone read instead
  String? _doctor;

  /// Each reading gets a number; an older reading's late answer is ignored
  /// ("অপেক্ষা না করে phone-এ পড়ুন", or a new photo).
  int _readNumber = 0;

  /// MN3 (D-069): what the medicine list says about each name, by name,
  /// and the ones the user chose to "keep as it is".
  final Map<String, MedicineMatch> _matches = {};
  final Set<MedicineSuggestion> _keptAsIs = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _attachment = ModalRoute.of(context)!.settings.arguments as PendingAttachment;
    _aiReading = AiSettings.instance.active;
    _read();
  }

  /// With AI on: AI first (A4); if it can't, the phone reads (A6).
  /// Without AI: the phone reads, as before.
  Future<void> _read({bool useAi = true}) async {
    final number = ++_readNumber;
    _failed = false;
    _byAi = false;
    _aiProblem = null;
    _doctor = null;
    final reader = useAi ? AiSettings.instance.reader : null;
    if (reader != null) {
      try {
        final result = await reader.read(await AiPictures.of(_attachment));
        if (number != _readNumber || !mounted) return;
        unawaited(AiSettings.instance.countOne());
        setState(() {
          _suggestions = [for (final m in result.medicines) AiPictures.toSuggestion(m)];
          _date = result.date;
          _doctor = result.doctorName;
          _byAi = true;
          _aiReading = false;
          _reading = false;
        });
        return;
      } on AiReadException catch (e) {
        _aiProblem = e.problem == AiProblem.off ? null : e.problem;
      } catch (_) {
        _aiProblem = AiProblem.badAnswer;
      }
      if (number != _readNumber || !mounted) return;
      setState(() => _aiReading = false);
    }
    try {
      final text = await OcrReader.read(_attachment);
      final list = MedicineList.instance;
      final parsed = PrescriptionParser.parse(text, list: list.isLoaded ? list : null);
      if (number != _readNumber) return;
      _suggestions = parsed.medicines;
      _date = parsed.date;
    } catch (_) {
      if (number != _readNumber) return;
      _failed = true;
    }
    if (mounted) setState(() => _reading = false);
  }

  /// A4: "অপেক্ষা না করে phone-এ পড়ুন" — the AI's late answer is ignored.
  void _readOnPhone() {
    setState(() => _aiReading = false);
    _read(useAi: false);
  }

  /// A6: "আবার AI দিয়ে চেষ্টা".
  void _retryAi() {
    if (_suggestions.where(_confirmed.contains).isNotEmpty || _fixed.isNotEmpty) {
      // Nothing confirmed is thrown away silently: ask like "বদলান" does.
      _change(sameFile: true);
      return;
    }
    setState(() {
      _suggestions = [];
      _confirmed.clear();
      _fixed.clear();
      _date = null;
      _reading = true;
      _aiReading = AiSettings.instance.active;
    });
    _read();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(s.ocrTitle)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              key: const Key('ocr_list'),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                _originalCard(s, colors),
                const SizedBox(height: 12),
                if (_reading && _aiReading)
                  _aiReadingBox(s, colors)
                else if (_reading)
                  _readingBox(s, colors)
                else ...[
                  if (_aiProblem != null) ...[_problemBox(s, colors, _aiProblem!), const SizedBox(height: 12)],
                  ..._results(s, colors),
                ],
              ],
            ),
          ),
          _continueBar(s, colors),
        ],
      ),
    );
  }

  /// ================= ORIGINAL =================
  Widget _originalCard(AppStrings s, AppColors colors) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: colors.border)),
      child: Row(
        children: [
          AttachmentThumb(kind: _attachment.kind, bytes: _attachment.bytes, pageCount: _attachment.pageCount, width: 64, height: 82),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).pushNamed(AttachmentViewerPage.id, arguments: _attachment),
                    icon: const Icon(Icons.zoom_in_rounded, size: 18),
                    label: Text(s.ocrViewOriginal),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.container,
                      foregroundColor: colors.onContainer,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // E3b: another photo or PDF, read again.
                  FilledButton.icon(
                    key: const Key('ocr_change'),
                    onPressed: _reading ? null : _change,
                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                    label: Text(s.ocrChange),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.container,
                      foregroundColor: colors.onContainer,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// E3c–E3d: asks first if anything would be lost, then the three sources.
  /// Choosing nothing keeps everything as it was.
  Future<void> _change({bool sameFile = false}) async {
    final s = AppStrings.of(context);
    final confirmed = _suggestions.where(_confirmed.contains).length;
    final fixed = _suggestions.where(_fixed.contains).length;
    if (confirmed > 0 || fixed > 0) {
      final yes = await showConfirmDialog(
        context,
        title: s.ocrChangeAsk,
        body: s.ocrChangeBody(confirmed, fixed),
        confirmLabel: s.ocrChange,
        danger: false,
        icon: Icons.swap_horiz_rounded,
      );
      if (!yes || !mounted) return;
    }
    if (sameFile) {
      setState(() {
        _suggestions = [];
        _confirmed.clear();
        _fixed.clear();
        _date = null;
        _reading = true;
        _aiReading = AiSettings.instance.active;
      });
      await _read();
      return;
    }
    final source = await showAttachmentSourceSheet(
      context,
      title: s.ocrChangeTitle,
      subtitle: s.ocrChangeSub,
      note: s.ocrChangeNote,
    );
    if (source == null || !mounted) return;
    final picked = await pickAttachment(context, source);
    if (picked == null || !mounted) return;
    setState(() {
      _attachment = picked;
      _suggestions = [];
      _confirmed.clear();
      _fixed.clear();
      _date = null;
      _reading = true;
      _aiReading = AiSettings.instance.active;
    });
    await _read();
  }

  Widget _readingBox(AppStrings s, AppColors colors) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(s.ocrReading, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: colors.text2)),
        ],
      ),
    );
  }

  /// ================= AI (A4–A6) =================
  Color _purpleBg(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2F2950) : const Color(0xFFF4F0FD);
  Color _purpleFg(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? const Color(0xFFC7B8F5) : const Color(0xFF4A3399);

  /// A4: "AI পড়ছে…", with a way to read on the phone instead.
  Widget _aiReadingBox(AppStrings s, AppColors colors) {
    return Container(
      key: const Key('ai_reading'),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: colors.border)),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 14),
          Text(s.aiReadingTitle, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: colors.text1)),
          const SizedBox(height: 6),
          Text(s.aiReadingBody, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, height: 1.6, color: colors.text2)),
          const SizedBox(height: 6),
          TextButton(key: const Key('ai_read_on_phone'), onPressed: _readOnPhone, child: Text(s.aiReadOnPhone, textAlign: TextAlign.center)),
        ],
      ),
    );
  }

  /// A5: "AI (Gemini) পড়েছে। AI ভুল করতে পারে…"
  Widget _aiBanner(AppStrings s, AppColors colors) {
    final fg = _purpleFg(context);
    return Container(
      key: const Key('ai_result_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: _purpleBg(context), borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: s.aiResultBold, style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: MedicineList.instance.isLoaded ? s.aiResultRestList : s.aiResultRest),
                ],
              ),
              style: TextStyle(fontSize: 13, height: 1.55, color: fg),
            ),
          ),
        ],
      ),
    );
  }

  /// A5: the doctor and the date the AI found.
  Widget _infoCard(AppStrings s, AppColors colors, DateTime? date) {
    final parts = [
      if (_doctor != null) _doctor!,
      if (date != null) DateFormatHelper.formatDate(date, s.language),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: colors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.aiInfoTitle, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: colors.text3)),
          const SizedBox(height: 4),
          Text(parts.join(' · '), style: TextStyle(fontSize: 14, color: colors.text1)),
        ],
      ),
    );
  }

  /// A6: why AI could not read, with "আবার AI দিয়ে চেষ্টা" or "AI সেটিং খুলুন".
  Widget _problemBox(AppStrings s, AppColors colors, AiProblem problem) {
    final (bold, rest) = s.aiProblemText(problem);
    final fg = colors.onAmberContainer;
    final badKey = problem == AiProblem.badKey;
    return Container(
      key: const Key('ai_problem'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(color: colors.amberContainer, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, size: 20, color: fg),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: bold, style: const TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: rest),
                    ],
                  ),
                  style: TextStyle(fontSize: 13, height: 1.55, color: fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('ai_problem_action'),
            onPressed: badKey
                ? () async {
                    await Navigator.of(context).pushNamed(AiSettingsPage.id);
                    if (mounted) setState(() {});
                  }
                : _retryAi,
            style: OutlinedButton.styleFrom(
              foregroundColor: fg,
              backgroundColor: colors.surface,
              side: BorderSide(color: colors.amber),
              shape: const StadiumBorder(),
              visualDensity: VisualDensity.compact,
            ),
            child: Text(badKey ? s.aiOpenSettings : s.aiRetry, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }

  /// ================= RESULTS =================
  List<Widget> _results(AppStrings s, AppColors colors) {
    if (_failed || _suggestions.isEmpty) {
      return [_note(colors, _failed ? s.ocrFailed : (_byAi ? s.aiNothing : s.ocrNone), warning: false)];
    }
    final date = _date;
    return [
      if (_byAi) ...[
        _aiBanner(s, colors),
        if (_doctor != null || date != null) ...[const SizedBox(height: 10), _infoCard(s, colors, date)],
      ] else
        _note(colors, s.ocrWarning, warning: true),
      if (date != null && !_byAi) ...[
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(Icons.event_available_rounded, size: 18, color: colors.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${s.ocrDateFound}: ${DateFormatHelper.formatDate(date, s.language)}',
                style: TextStyle(fontSize: 13, color: colors.text2),
              ),
            ),
          ],
        ),
      ],
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
        child: Text(s.ocrFoundCount(_suggestions.length), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
      ),
      for (final suggestion in _suggestions) _suggestionRow(s, colors, suggestion),
    ];
  }

  /// Yellow warning, or a plain grey note when nothing was found.
  Widget _note(AppColors colors, String text, {required bool warning}) {
    final fg = warning ? colors.onAmberContainer : colors.text2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: warning ? colors.amberContainer : colors.surface2, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(warning ? Icons.warning_amber_rounded : Icons.info_outline_rounded, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13, height: 1.55, color: fg))),
        ],
      ),
    );
  }

  /// One possible medicine: status label, name, details, and
  /// ✏️ fix · 🗑 remove · "ঠিক আছে".
  Widget _suggestionRow(AppStrings s, AppColors colors, MedicineSuggestion m) {
    final confirmed = _confirmed.contains(m);
    final doubtful = m.confidence == SuggestionConfidence.doubtful;
    final (label, bg, fg, border) = confirmed
        ? (s.ocrConfirmed, colors.successContainer, colors.onSuccessContainer, colors.border)
        : doubtful
            ? (s.ocrDoubtful, colors.dangerContainer, colors.onDangerContainer, colors.danger)
            : (s.ocrCheck, colors.amberContainer, colors.onAmberContainer, colors.amber);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border, width: confirmed ? 1 : 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
                      child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
                    ),
                    const SizedBox(height: 4),
                    Text(m.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.text1)),
                    Text(_details(s, m), style: TextStyle(fontSize: 13, color: colors.text2)),
                    if (_listLine(s, colors, m) case final line?) line,
                    if (m.note.isNotEmpty) Text(m.note, style: TextStyle(fontSize: 12, color: colors.text3)),
                    if (!m.isComplete)
                      Text(s.ocrIncomplete, style: TextStyle(fontSize: 12, color: colors.onAmberContainer)),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.edit,
                icon: Icon(Icons.edit_outlined, color: colors.text2),
                onPressed: () => _edit(m),
              ),
              IconButton(
                tooltip: s.delete,
                icon: BinIcon(size: 20, color: colors.danger),
                onPressed: () => setState(() {
                  _suggestions.remove(m);
                  _confirmed.remove(m);
                }),
              ),
            ],
          ),
          if (_didYouMean(s, colors, m) case final box?) box,
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: confirmed
                  ? TextButton(onPressed: () => setState(() => _confirmed.remove(m)), child: Text(s.ocrUndo))
                  : FilledButton.icon(
                      onPressed: m.isComplete ? () => setState(() => _confirmed.add(m)) : null,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(s.ocrLooksRight),
                      style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// ================= MEDICINE LIST (MN3, D-069) =================
  MedicineMatch _matchOf(MedicineSuggestion m) =>
      _matches.putIfAbsent(m.name, () => MedicineList.instance.check(m.name));

  /// "✓ তালিকায় আছে · Paracetamol", or "তালিকায় এই নাম পাওয়া যায়নি…".
  /// Nothing while the list is not there.
  Widget? _listLine(AppStrings s, AppColors colors, MedicineSuggestion m) {
    if (!MedicineList.instance.isLoaded) return null;
    final match = _matchOf(m);
    if (match.kind == MatchKind.found) {
      return Text(
        '✓ ${s.medListInTag} · ${match.entry!.generic}',
        key: const Key('med_list_found'),
        style: TextStyle(fontSize: 12, color: colors.onSuccessContainer),
      );
    }
    if (match.kind == MatchKind.close && !_keptAsIs.contains(m)) return null;
    return Text(s.medListNotFound, key: const Key('med_list_none'), style: TextStyle(fontSize: 12, color: colors.text2));
  }

  /// "Sergol" → [Sergel 20mg] [Seclo 20mg] · "যেমন আছে রাখুন".
  /// Only the brand changes; the strength stays as it was read.
  Widget? _didYouMean(AppStrings s, AppColors colors, MedicineSuggestion m) {
    if (!MedicineList.instance.isLoaded || _keptAsIs.contains(m)) return null;
    final match = _matchOf(m);
    if (match.kind != MatchKind.close) return null;
    final fg = colors.onAmberContainer;
    return Container(
      key: const Key('med_did_you_mean'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8, right: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: colors.amberContainer, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: s.medListNoSuch(match.brandText), style: const TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(text: s.medListDidYouMean),
              ],
            ),
            style: TextStyle(fontSize: 13, height: 1.45, color: fg),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < match.options.length; i++)
                _optionButton(colors, m, match, match.options[i], Key('med_option_$i')),
              TextButton(
                key: const Key('med_keep'),
                onPressed: () => setState(() => _keptAsIs.add(m)),
                child: Text(s.medListKeep),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _optionButton(AppColors colors, MedicineSuggestion m, MedicineMatch match, MedicineEntry e, Key key) {
    final newName = m.name.replaceFirst(match.brandText, e.brand);
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.primary, width: 1.5),
      ),
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() {
          m.name = newName;
          _fixed.add(m);
        }),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(newName, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: colors.primary)),
              Text(e.generic, style: TextStyle(fontSize: 12, color: colors.text2)),
            ],
          ),
        ),
      ),
    );
  }

  /// "১+০+১ · খাবারের পরে · ৭ দিন", with "?" where something was not found.
  String _details(AppStrings s, MedicineSuggestion m) {
    final pattern = m.pattern;
    final food = switch (m.food) {
      FoodTiming.before => s.foodBefore,
      FoodTiming.after => s.foodAfter,
      FoodTiming.any => s.foodAny,
      null => s.ocrMissing,
    };
    final days = m.days;
    return [
      pattern == null ? s.ocrMissing : s.number(PrescriptionParser.patternText(pattern)),
      food,
      m.ongoing ? s.durOngoing : (days == null ? '${s.ocrMissing} ${s.fieldDays}' : s.daysCount(days)),
    ].join(' · ');
  }

  Future<void> _edit(MedicineSuggestion m) async {
    final changed = await showDialog<bool>(context: context, builder: (_) => _EditSuggestionDialog(suggestion: m));
    if (changed == true && mounted) {
      setState(() {
        // A corrected name is the user's own reading now.
        m.confidence = SuggestionConfidence.check;
        _fixed.add(m);
      });
    }
  }

  /// ================= CONTINUE =================
  /// Goes on to the prescription details with only the confirmed medicines.
  Widget _continueBar(AppStrings s, AppColors colors) {
    final confirmed = _suggestions.where(_confirmed.contains).toList();
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: colors.border))),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: _reading
                ? null
                // Not a replacement: back from the form returns here (D-054).
                : () => Navigator.of(context).pushNamed(
                      PrescriptionFormPage.id,
                      arguments: PrescriptionFormArgs(
                        attachment: _attachment,
                        medicines: confirmed,
                        date: _date,
                        doctorName: _doctor,
                      ),
                    ),
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(confirmed.isEmpty ? s.ocrContinue : s.ocrContinueCount(confirmed.length)),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fix one suggestion: name, ১+০+১, before/after food, number of days.
/// Owns its text controllers (they live as long as the dialog).
class _EditSuggestionDialog extends StatefulWidget {
  final MedicineSuggestion suggestion;

  const _EditSuggestionDialog({required this.suggestion});

  @override
  State<_EditSuggestionDialog> createState() => _EditSuggestionDialogState();
}

class _EditSuggestionDialogState extends State<_EditSuggestionDialog> {
  late final _name = TextEditingController(text: widget.suggestion.name);

  /// সকাল · দুপুর · রাত amounts. 0 = not taken at that time. Tapping a chip
  /// turns it on (1) or off (0). An amount the prescription gave (e.g. ½)
  /// is kept when the chip stays on.
  late final List<double> _amounts = List<double>.of(widget.suggestion.pattern ?? const [0, 0, 0]);
  late final List<double> _readAmounts = List<double>.of(_amounts);
  late final _days = TextEditingController(text: widget.suggestion.days?.toString() ?? '');
  late FoodTiming _food = widget.suggestion.food ?? FoodTiming.any;

  /// দিন সংখ্যা, or নিয়মিত চলবে (no end date).
  late bool _ongoing = widget.suggestion.ongoing;
  String? _nameError;
  String? _patternError;
  String? _daysError;

  @override
  void dispose() {
    _name.dispose();
    _days.dispose();
    super.dispose();
  }

  void _save() {
    final s = AppStrings.of(context);
    final pattern = List<double>.of(_amounts);
    final days = int.tryParse(_days.text.trim());
    setState(() {
      _nameError = _name.text.trim().isEmpty ? s.errMedName : null;
      _patternError = !pattern.any((n) => n > 0) ? s.errSlot : null;
      _daysError = !_ongoing && (days == null || days < 1 || days > 365) ? s.errDays : null;
    });
    if (_nameError != null || _patternError != null || _daysError != null) return;
    final m = widget.suggestion;
    m.name = _name.text.trim();
    m.pattern = pattern;
    m.ongoing = _ongoing;
    m.days = _ongoing ? null : days;
    m.food = _food;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return AlertDialog(
      title: Text(s.editSuggestion),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FieldLabel(s.fieldMedName, required: true),
            TextField(
              key: const Key('suggestion_name'),
              controller: _name,
              decoration: appInputDecoration(colors, s.hintMedName, const Icon(Icons.medication_outlined), error: _nameError),
            ),
            const SizedBox(height: 12),
            FieldLabel(s.fieldWhen, required: true),
            Row(
              children: [
                // 3 chips, or 4 for a ১+১+১+১ prescription (D-040).
                for (var i = 0; i < _amounts.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _SlotToggle(
                      key: Key('suggestion_slot_$i'),
                      label: s.slotNames(_amounts.length)[i],
                      selected: _amounts[i] > 0,
                      onTap: () => setState(() {
                        _patternError = null;
                        _amounts[i] = _amounts[i] > 0 ? 0 : (_readAmounts[i] > 0 ? _readAmounts[i] : 1);
                      }),
                    ),
                  ),
                ],
              ],
            ),
            if (_patternError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text(_patternError!, style: TextStyle(color: colors.danger, fontSize: 12.5)),
              ),
            const SizedBox(height: 12),
            FieldLabel(s.fieldFood),
            ChoiceRow<FoodTiming>(
              values: const [FoodTiming.before, FoodTiming.after, FoodTiming.any],
              labels: [s.foodBeforeShort, s.foodAfterShort, s.foodAny],
              selected: _food,
              onChanged: (value) => setState(() => _food = value),
              height: 40,
            ),
            const SizedBox(height: 12),
            FieldLabel(s.fieldDuration, required: true),
            ChoiceRow<bool>(
              values: const [false, true],
              labels: [s.durDays, s.durOngoing],
              selected: _ongoing,
              onChanged: (value) => setState(() => _ongoing = value),
              height: 40,
            ),
            if (!_ongoing) ...[
              const SizedBox(height: 8),
              TextField(
                key: const Key('suggestion_days'),
                controller: _days,
                keyboardType: TextInputType.number,
                decoration: appInputDecoration(colors, '7', const Icon(Icons.date_range_outlined), error: _daysError),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(s.cancel)),
        FilledButton(onPressed: _save, child: Text(s.ok)),
      ],
    );
  }
}

/// One time-of-day chip in the edit dialog. Several can be on at once.
class _SlotToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SlotToggle({super.key, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.soft : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? colors.primary : colors.border, width: selected ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  Icon(Icons.check_rounded, size: 16, color: colors.primary),
                  const SizedBox(width: 3),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? colors.primary : colors.text2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
