import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/health_strings.dart';
import 'package:prewev/models/health_profile.dart';
import 'package:prewev/state/health_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/bangla_digits.dart';
import 'package:prewev/utilities/date_format_helper.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/bin_icon.dart';
import 'package:prewev/widgets/confirm_dialog.dart';
import 'package:prewev/widgets/form_bits.dart';

/// What [HealthEventPage] needs: whose, and the treatment to edit (or none).
class HealthEventArgs {
  final String memberId;
  final HealthEvent? event;

  const HealthEventArgs(this.memberId, {this.event});
}

/// Add or edit an earlier treatment (approved design I5):
///   Navigator.pushNamed(context, HealthEventPage.id, arguments: HealthEventArgs(memberId))
/// Only the type, what it was and the year are needed.
class HealthEventPage extends StatefulWidget {
  static const String id = 'health_event_page';

  const HealthEventPage({super.key});

  @override
  State<HealthEventPage> createState() => _HealthEventPageState();
}

class _HealthEventPageState extends State<HealthEventPage> {
  HealthEventArgs? _args;
  HealthEventKind _kind = HealthEventKind.surgery;
  int? _month;
  final _title = TextEditingController();
  final _year = TextEditingController();
  final _place = TextEditingController();
  final _note = TextEditingController();
  bool _tried = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_args != null) return;
    final args = ModalRoute.of(context)?.settings.arguments as HealthEventArgs;
    _args = args;
    final e = args.event;
    if (e != null) {
      _kind = e.kind;
      _month = e.month;
      _title.text = e.title;
      _year.text = '${e.year}';
      _place.text = e.place ?? '';
      _note.text = e.note ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _year, _place, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _clean(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  /// The year typed (Bangla digits too), or null when it is not a real year.
  int? get _yearValue {
    final y = int.tryParse(fromBanglaDigits(_year.text.trim()));
    if (y == null || y < 1900 || y > DateTime.now().year) return null;
    return y;
  }

  Future<void> _submit() async {
    final s = AppStrings.of(context);
    final navigator = Navigator.of(context);
    setState(() => _tried = true);
    final title = _clean(_title);
    final year = _yearValue;
    if (title == null || year == null) return;

    setState(() => _saving = true);
    final store = HealthStore.instance!;
    final args = _args!;
    try {
      final old = args.event;
      if (old == null) {
        await store.addEvent(
          memberId: args.memberId,
          kind: _kind,
          title: title,
          year: year,
          month: _month,
          place: _clean(_place),
          note: _clean(_note),
        );
      } else {
        await store.updateEvent(HealthEvent(
          id: old.id,
          memberId: old.memberId,
          kind: _kind,
          title: title,
          year: year,
          month: _month,
          place: _clean(_place),
          note: _clean(_note),
          createdAt: old.createdAt,
        ));
      }
      if (!mounted) return;
      showAppToast(context, s.changesSaved);
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppToast(context, s.errSave, error: true);
    }
  }

  Future<void> _delete(HealthEvent event) async {
    final s = AppStrings.of(context);
    final navigator = Navigator.of(context);
    final yes = await showConfirmDialog(
      context,
      title: s.hpEventDeleteTitle,
      body: s.hpEventDeleteBody,
      confirmLabel: s.delete,
    );
    if (!yes) return;
    await HealthStore.instance!.deleteEvent(event);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final event = _args?.event;
    final titleError = _tried && _clean(_title) == null ? s.hpEventWhatError : null;
    final yearError = _tried && _yearValue == null ? s.hpEventYearError : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(event == null ? s.hpEventAdd : s.hpEventEdit),
        actions: [
          if (event != null)
            IconButton(
              tooltip: s.hpEventDeleteTip,
              icon: BinIcon(size: 22, color: colors.danger),
              onPressed: () => _delete(event),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          FieldLabel(s.hpEventKindLabel, required: true),
          ChoiceRow<HealthEventKind>(
            values: HealthEventKind.values,
            labels: [for (final k in HealthEventKind.values) s.hpKind(k)],
            selected: _kind,
            onChanged: (k) => setState(() => _kind = k),
            height: 40,
          ),
          const SizedBox(height: 14),
          FieldLabel(s.hpEventWhat, required: true),
          TextField(
            key: const Key('hp_event_title'),
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              if (_tried) setState(() {});
            },
            decoration: appInputDecoration(colors, s.hpEventWhatHint, const Icon(Icons.notes_rounded), error: titleError),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FieldLabel(s.hpEventYear, required: true),
                    TextField(
                      key: const Key('hp_event_year'),
                      controller: _year,
                      keyboardType: TextInputType.number,
                      onChanged: (_) {
              if (_tried) setState(() {});
            },
                      decoration: appInputDecoration(colors, s.number(DateTime.now().year), const Icon(Icons.calendar_today_outlined),
                          error: yearError),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FieldLabel(s.hpEventMonth, optionalText: s.hpOptional),
                    DropdownButtonFormField<int?>(
                      key: const Key('hp_event_month'),
                      initialValue: _month,
                      isExpanded: true,
                      decoration: appInputDecoration(colors, s.hpEventMonthHint, const Icon(Icons.calendar_month_outlined)),
                      items: [
                        DropdownMenuItem<int?>(value: null, child: Text(s.hpEventMonthHint)),
                        for (var m = 1; m <= 12; m++)
                          DropdownMenuItem<int?>(value: m, child: Text(DateFormatHelper.monthName(m, s.language))),
                      ],
                      onChanged: (m) => setState(() => _month = m),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FieldLabel(s.hpEventPlace, optionalText: s.hpOptional),
          TextField(
            key: const Key('hp_event_place'),
            controller: _place,
            decoration: appInputDecoration(colors, s.hpEventPlaceHint, const Icon(Icons.local_hospital_outlined)),
          ),
          const SizedBox(height: 14),
          FieldLabel(s.hpEventNote, optionalText: s.hpOptional),
          TextField(
            key: const Key('hp_event_note'),
            controller: _note,
            decoration: appInputDecoration(colors, s.hpEventNoteHint, const Icon(Icons.edit_outlined)),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: colors.soft, borderRadius: BorderRadius.circular(14)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 20, color: colors.onContainer),
                const SizedBox(width: 10),
                Expanded(child: Text(s.hpEventInfo, style: TextStyle(fontSize: 13, height: 1.55, color: colors.onContainer))),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              key: const Key('hp_event_save'),
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              child: Text(s.save),
            ),
          ),
        ),
      ),
    );
  }
}
