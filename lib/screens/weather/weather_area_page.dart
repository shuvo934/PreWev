import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/weather_strings.dart';
import 'package:prewev/screens/weather/weather_alert_list_page.dart';
import 'package:prewev/screens/weather/weather_search_page.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/weather/weather_store.dart';
import 'package:prewev/widgets/app_toast.dart';

/// "আবহাওয়ার এলাকা" (approved design J3, D-058).
///
/// - the "বর্তমান অবস্থান ব্যবহার করুন" switch
/// - the cards in order: current location first, then up to 3 saved areas,
///   each with 🔔 (alerts, used in J6) and the saved ones with 🗑
/// - "এলাকা যোগ করুন (২/৩)" opens J4
class WeatherAreaPage extends StatelessWidget {
  static const String id = 'weather_areas';

  const WeatherAreaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = WeatherStore.instance;

    return Scaffold(
      appBar: AppBar(title: Text(s.wxAreasTitle)),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final lastName = store.lastKnown?.name ?? '';
          return ListView(
            key: const Key('weather_area_list'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              /// ================= J10: WEATHER ALERTS =================
              _box(
                colors,
                Row(
                  children: [
                    _tile(colors, Icons.notifications_none_rounded),
                    const SizedBox(width: 12),
                    Expanded(child: _titleAndSub(colors, s.wxAlertsTitle, s.wxAlertsSub)),
                    Switch(
                      key: const Key('weather_alerts_switch'),
                      value: store.alertsEnabled,
                      onChanged: store.setAlertsEnabled,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              _note(colors, s.wxAlertsNote),
              const SizedBox(height: 8),
              Material(
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: colors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const Key('weather_alert_list'),
                  onTap: () => Navigator.of(context).pushNamed(WeatherAlertListPage.id),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                    child: Row(
                      children: [
                        _tile(colors, Icons.list_rounded),
                        const SizedBox(width: 12),
                        Expanded(child: _titleAndSub(colors, s.wxAlertListRow, s.wxAlertListRowSub)),
                        Icon(Icons.chevron_right_rounded, color: colors.text3),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              /// ================= USE CURRENT LOCATION =================
              _box(
                colors,
                Row(
                  children: [
                    _tile(colors, Icons.my_location_rounded),
                    const SizedBox(width: 12),
                    Expanded(child: _titleAndSub(colors, s.wxUseLocation, s.wxUseLocationSub)),
                    Switch(
                      key: const Key('weather_use_location'),
                      value: store.useLocation,
                      onChanged: (on) => store.setUseLocation(on, s.language),
                    ),
                  ],
                ),
              ),
              // J8: the switch is on, but the location may not be used.
              if (store.permissionMissing) ...[
                const SizedBox(height: 10),
                Container(
                  key: const Key('weather_no_permission_note'),
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                  decoration: BoxDecoration(color: colors.amberContainer, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 18, color: colors.onAmberContainer),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.wxNoPermNote,
                          style: TextStyle(fontSize: 12.5, height: 1.5, color: colors.onAmberContainer),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        key: const Key('weather_allow'),
                        onPressed: () => store.turnOnLocation(s.language),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(s.wxAllow, style: const TextStyle(fontSize: 13)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Text(s.wxOrder, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
              const SizedBox(height: 8),

              /// ================= THE CARDS IN ORDER =================
              if (store.useLocation)
                _placeRow(
                  context,
                  key: WeatherStore.currentKey,
                  icon: Icons.near_me_rounded,
                  iconColor: colors.primary,
                  name: s.wxCurrent,
                  detail: _currentDetail(s, store, lastName),
                  canRemove: false,
                ),
              for (final place in store.saved)
                _placeRow(
                  context,
                  key: WeatherStore.keyOf(place),
                  icon: Icons.place_outlined,
                  iconColor: colors.text2,
                  name: place.name,
                  detail: place.detail,
                  canRemove: true,
                ),

              /// ================= ADD AN AREA =================
              const SizedBox(height: 4),
              OutlinedButton.icon(
                key: const Key('weather_add_area'),
                onPressed: store.canAddMore ? () => Navigator.of(context).pushNamed(WeatherSearchPage.id) : null,
                icon: const Icon(Icons.add_rounded),
                label: Text(s.wxAddArea(store.saved.length, WeatherStore.maxSaved)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  foregroundColor: colors.onContainer,
                  side: BorderSide(color: store.canAddMore ? colors.primary : colors.border, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              if (!store.canAddMore) ...[const SizedBox(height: 6), _note(colors, s.wxMaxNote(WeatherStore.maxSaved))],
              const SizedBox(height: 14),
              _note(colors, s.wxAlertBellNote),
              const SizedBox(height: 8),
              _note(colors, s.wxLastKnownNote),
              const SizedBox(height: 8),
              _note(colors, s.wxPrivacyNote),
            ],
          );
        },
      ),
    );
  }

  /// "এখন: সাভার", "শেষ জানা: সাভার" or "এখনো জানা নেই".
  String _currentDetail(AppStrings s, WeatherStore store, String lastName) {
    if (store.lastKnown == null) return s.wxNotKnown;
    final place = lastName.isEmpty ? s.wxCurrent : lastName;
    return store.currentIsLive ? s.wxNow(place) : s.wxLastKnownAt(place);
  }

  /// One card in the list: icon, name, detail, 🔔, and 🗑 for saved areas.
  Widget _placeRow(
    BuildContext context, {
    required String key,
    required IconData icon,
    required Color iconColor,
    required String name,
    required String detail,
    required bool canRemove,
  }) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = WeatherStore.instance;
    final on = store.alertsOn(key);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _box(
        colors,
        Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 12),
            Expanded(child: _titleAndSub(colors, name, detail)),
            // Getting the location or the weather for this card right now.
            if (store.isBusy(key))
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: colors.primary),
                ),
              ),
            IconButton(
              key: Key('weather_bell_$key'),
              tooltip: on ? s.wxAlertsOn : s.wxAlertsOff,
              onPressed: () => store.setAlerts(key, !on),
              style: IconButton.styleFrom(backgroundColor: on ? colors.container : colors.surface2),
              icon: Icon(
                on ? Icons.notifications_none_rounded : Icons.notifications_off_outlined,
                size: 19,
                color: on ? colors.onContainer : colors.text3,
              ),
            ),
            if (canRemove)
              IconButton(
                key: Key('weather_remove_$key'),
                tooltip: s.wxRemove,
                onPressed: () async {
                  await store.removePlace(key);
                  if (context.mounted) showAppToast(context, s.wxRemoved(name));
                },
                icon: Icon(Icons.delete_outline_rounded, size: 20, color: colors.text3),
              ),
          ],
        ),
      ),
    );
  }

  Widget _box(AppColors colors, Widget child) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: child,
    );
  }

  Widget _tile(AppColors colors, IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, size: 20, color: colors.onContainer),
    );
  }

  Widget _titleAndSub(AppColors colors, String title, String sub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
        if (sub.isNotEmpty) Text(sub, style: TextStyle(fontSize: 12, color: colors.text2)),
      ],
    );
  }

  Widget _note(AppColors colors, String text) {
    return Text(text, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text2));
  }
}
