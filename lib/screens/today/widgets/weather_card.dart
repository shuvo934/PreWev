import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/weather_strings.dart';
import 'package:prewev/screens/weather/weather_area_page.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/weather/open_meteo.dart';
import 'package:prewev/weather/phone_location.dart';
import 'package:prewev/weather/weather_models.dart';
import 'package:prewev/weather/weather_store.dart';
import 'package:prewev/widgets/app_toast.dart';

/// The weather card(s) at the top of Today (approved designs J1, J1b, J2,
/// J2b; D-058).
///
/// - Swipe left/right to move between the current-location card and the
///   saved areas. The dots below show which card is open (➤ = current).
/// - Without data a "waiting" card shows `--°C` and what to do.
/// - Tapping a card opens "আবহাওয়ার এলাকা" (J3).
class WeatherCards extends StatefulWidget {
  const WeatherCards({super.key});

  @override
  State<WeatherCards> createState() => _WeatherCardsState();
}

class _WeatherCardsState extends State<WeatherCards> {
  int _index = 0;

  WeatherStore get _store => WeatherStore.instance;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final keys = _store.cardKeys;
        if (keys.isEmpty) return _chooseCard(context);
        if (_index >= keys.length) _index = keys.length - 1;
        final key = keys[_index];

        return Column(
          children: [
            GestureDetector(
              // Swipe: a fast move to the left shows the next card.
              onHorizontalDragEnd: (details) {
                final speed = details.primaryVelocity ?? 0;
                if (speed < -200 && _index < keys.length - 1) setState(() => _index++);
                if (speed > 200 && _index > 0) setState(() => _index--);
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: KeyedSubtree(key: ValueKey(key), child: _cardFor(context, key)),
              ),
            ),
            if (keys.length > 1) ...[
              const SizedBox(height: 8),
              _Dots(count: keys.length, active: _index, firstIsCurrent: keys.first == WeatherStore.currentKey),
            ],
          ],
        );
      },
    );
  }

  void _openAreas(BuildContext context) => Navigator.of(context).pushNamed(WeatherAreaPage.id);

  /// No card can be shown: location not used and no area saved.
  Widget _chooseCard(BuildContext context) {
    final s = AppStrings.of(context);
    return _WaitCard(
      key: const Key('weather_choose'),
      title: s.wxChooseTitle,
      sub: s.wxChooseSub,
      icon: Icons.place_outlined,
      button: s.wxChoose,
      onButton: () => _openAreas(context),
      onTap: () => _openAreas(context),
    );
  }

  /// Picks the right card for one key (J1 data card, or a J2b state).
  Widget _cardFor(BuildContext context, String key) {
    final s = AppStrings.of(context);
    final language = s.language;
    final isCurrent = key == WeatherStore.currentKey;
    final reading = _store.readingFor(key);
    void retry() => _store.sync(key, language);

    if (reading != null) {
      return _DataCard(
        cardKey: key,
        reading: reading,
        onTap: () => _openAreas(context),
        onSync: () => _sync(context, key),
      );
    }
    if (_store.isBusy(key)) {
      return _WaitCard(
        title: s.wxSyncing,
        sub: s.wxSyncingSub,
        icon: Icons.sync_rounded,
        spinning: true,
        onTap: () => _openAreas(context),
      );
    }
    final failure = _store.failureFor(key);
    if (isCurrent && _store.lastKnown == null) {
      final access = _store.access;
      if (access == LocationAccess.noPermission || access == LocationAccess.deniedForever) {
        // ক: no permission yet.
        return _WaitCard(
          key: const Key('weather_no_permission'),
          title: s.wxNoPermTitle,
          sub: s.wxNoPermSub,
          icon: Icons.place_outlined,
          button: s.wxTurnOn,
          onButton: () => _store.turnOnLocation(language),
          onTap: () => _openAreas(context),
        );
      }
      if (access == LocationAccess.serviceOff) {
        // খ: allowed, but the phone's location is off.
        return _WaitCard(
          key: const Key('weather_location_off'),
          title: s.wxOffTitle,
          sub: s.wxOffSub,
          icon: Icons.location_off_outlined,
          button: s.wxTurnOn,
          onButton: () => _store.turnOnLocation(language),
          onTap: () => _store.turnOnLocation(language),
        );
      }
      if (failure == null) {
        // Allowed and on, but the phone could not tell where it is.
        return _WaitCard(
          title: s.wxNoFixTitle,
          sub: s.wxNoFixSub,
          icon: Icons.location_searching_rounded,
          button: s.wxTryAgain,
          onButton: retry,
          onTap: () => _openAreas(context),
        );
      }
    }
    if (failure == WeatherFailure.noInternet) {
      return _WaitCard(
        key: const Key('weather_no_internet'),
        title: s.wxNoNetTitle,
        sub: s.wxNoNetSub,
        icon: Icons.wifi_off_rounded,
        button: s.wxTryAgain,
        onButton: retry,
        onTap: () => _openAreas(context),
      );
    }
    if (failure == WeatherFailure.broken) {
      return _WaitCard(
        title: s.wxBrokenTitle,
        sub: s.wxBrokenSub,
        icon: Icons.cloud_off_rounded,
        button: s.wxTryAgain,
        onButton: retry,
        onTap: () => _openAreas(context),
      );
    }
    // Nothing yet, the fetch is about to start.
    return _WaitCard(
      title: s.wxSyncing,
      sub: s.wxSyncingSub,
      icon: Icons.sync_rounded,
      spinning: true,
      onTap: () => _openAreas(context),
    );
  }

  Future<void> _sync(BuildContext context, String key) async {
    final s = AppStrings.of(context);
    final answer = await _store.sync(key, s.language);
    if (!context.mounted) return;
    if (answer == SyncAnswer.tooSoon) {
      showAppToast(context, s.wxJustUpdated);
      return;
    }
    // Tried, but it did not work: say so (the old reading stays).
    final failure = _store.failureFor(key);
    if (failure == WeatherFailure.noInternet) showAppToast(context, s.wxSyncNoNet, error: true);
    if (failure == WeatherFailure.broken) showAppToast(context, s.wxSyncFailed, error: true);
  }
}

/// ================= J1: THE CARD WITH DATA =================
class _DataCard extends StatelessWidget {
  final String cardKey;
  final WeatherReading reading;
  final VoidCallback onTap;
  final VoidCallback onSync;

  const _DataCard({required this.cardKey, required this.reading, required this.onTap, required this.onSync});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final store = WeatherStore.instance;
    final isCurrent = cardKey == WeatherStore.currentKey;
    final saved = store.savedPlace(cardKey);

    final lastName = store.lastKnown?.name ?? '';
    final place = isCurrent ? (lastName.isEmpty ? s.wxCurrent : lastName) : (saved?.name ?? '');
    final where = isCurrent ? (store.currentIsLive ? s.wxCurrent : s.wxLastKnown) : s.wxSavedArea;
    final busy = store.isBusy(cardKey);
    final sky = skyFor(reading.weatherCode);
    final aqi = reading.aqi;

    return _CardBox(
      key: const Key('weather_card'),
      onTap: onTap,
      children: [
        Row(
          children: [
            _SkyIcon(sky: sky, isDay: reading.isDay),
            const SizedBox(width: 12),

            /// ================= TEMPERATURE + PLACE =================
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.wxTemp(reading.temperatureC),
                    style: TextStyle(fontSize: 24, height: 1.25, fontWeight: FontWeight.w700, color: colors.text1),
                  ),
                  Text('$place · ${s.wxSky(sky)}', style: TextStyle(fontSize: 12.5, color: colors.text2)),
                ],
              ),
            ),
            const SizedBox(width: 8),

            /// ================= DETAILS (at the right edge) =================
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _detail(colors, s.percentLabel(s.humidity, reading.humidityPercent)),
                  _detail(colors, s.percentLabel(s.rain, reading.rainChancePercent)),
                  if (aqi != null) ...[const SizedBox(height: 2), _AqiPill(aqi: aqi)],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Divider(height: 1, color: colors.border),
        const SizedBox(height: 8),

        /// ================= FOOTER: where · updated · sync =================
        // The source (Open-Meteo, CC BY 4.0) is named on the area page (J3).
        Row(
          children: [
            // J9: no location permission → a yellow ⓘ instead of the arrow.
            if (isCurrent && store.permissionMissing)
              Icon(Icons.info_outline_rounded, key: const Key('weather_no_permission_icon'), size: 13, color: colors.amber)
            else
              Icon(
                isCurrent ? Icons.near_me_rounded : Icons.place_outlined,
                size: 13,
                color: isCurrent && store.currentIsLive ? colors.primary : colors.text3,
              ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                '$where · ${s.wxUpdated(reading.fetchedAt)}',
                style: TextStyle(fontSize: 11.5, color: colors.text3),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            _SyncChip(busy: busy, onTap: onSync),
          ],
        ),
      ],
    );
  }

  Widget _detail(AppColors colors, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Text(text, style: TextStyle(fontSize: 12, color: colors.text2)),
    );
  }
}

/// ================= J2: THE WAITING CARD =================
class _WaitCard extends StatelessWidget {
  final String title;
  final String sub;
  final IconData icon;
  final String? button;
  final VoidCallback? onButton;
  final VoidCallback onTap;

  /// true = a turning circle instead of the icon (work is going on).
  final bool spinning;

  const _WaitCard({
    super.key,
    required this.title,
    required this.sub,
    required this.icon,
    this.spinning = false,
    this.button,
    this.onButton,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final grey = TextStyle(fontSize: 12, color: colors.muted);

    return _CardBox(
      onTap: onTap,
      children: [
        // The same shape as the data card, with --°C instead of numbers.
        Row(
          children: [
            Container(
              width: 48,
              height: 42,
              decoration: BoxDecoration(color: colors.surface2, borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.cloud_rounded, size: 28, color: colors.muted),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '--°C',
                    style: TextStyle(fontSize: 24, height: 1.25, fontWeight: FontWeight.w700, color: colors.muted),
                  ),
                  Text('${s.wxYourArea} · ···', style: TextStyle(fontSize: 12.5, color: colors.text3)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${s.humidity} --%', style: grey),
                Text('${s.rain} --%', style: grey),
                Text('AQI ··', style: grey),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),

        /// What is happening / what to do.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              if (spinning)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: colors.onContainer),
                )
              else
                Icon(icon, size: 18, color: colors.onContainer),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.onContainer),
                    ),
                    const SizedBox(height: 1),
                    Text(sub, style: TextStyle(fontSize: 12, height: 1.4, color: colors.text2)),
                  ],
                ),
              ),
              if (button != null) ...[
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('weather_button'),
                  onPressed: onButton,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    minimumSize: const Size(0, 36),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(button!, style: const TextStyle(fontSize: 13)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// ================= SMALL PIECES =================

/// The white card box both cards use (design J1/J2).
class _CardBox extends StatelessWidget {
  final List<Widget> children;
  final VoidCallback onTap;

  const _CardBox({super.key, required this.children, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // White card with a thin border, like the other Today cards (AppCard).
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
        boxShadow: isDark ? null : const [BoxShadow(color: Color(0x0F10292A), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ),
    );
  }
}

class _SkyIcon extends StatelessWidget {
  final Sky sky;
  final bool isDay;

  const _SkyIcon({required this.sky, required this.isDay});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final sunOrMoon = isDay
        ? const Icon(Icons.wb_sunny_rounded, size: 28, color: AppColors.logoAmber)
        : Icon(Icons.nightlight_round, size: 26, color: colors.cloud);

    Widget single(IconData icon, Color color) => Center(child: Icon(icon, size: 32, color: color));

    final Widget child = switch (sky) {
      Sky.clear => Center(child: sunOrMoon),
      // Sun (or moon) behind a cloud.
      Sky.mostlyClear || Sky.partlyCloudy => Stack(
          children: [
            Positioned(left: 0, top: 0, child: sunOrMoon),
            Positioned(right: 0, bottom: 0, child: Icon(Icons.cloud_rounded, size: 30, color: colors.cloud)),
          ],
        ),
      Sky.cloudy => single(Icons.cloud_rounded, colors.cloud),
      Sky.fog => single(Icons.blur_on_rounded, colors.cloud),
      Sky.drizzle || Sky.rain || Sky.heavyRain => single(Icons.water_drop_rounded, colors.info),
      Sky.snow => single(Icons.ac_unit_rounded, colors.info),
      Sky.storm => single(Icons.flash_on_rounded, AppColors.logoAmber),
    };
    return SizedBox(width: 48, height: 42, child: child);
  }
}

/// "AQI ১৫২ · অস্বাস্থ্যকর" in a colored pill.
class _AqiPill extends StatelessWidget {
  final int aqi;

  const _AqiPill({required this.aqi});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final level = aqiLevel(aqi);
    final Color bg;
    final Color fg;
    if (level == AqiLevel.good) {
      bg = colors.successContainer;
      fg = colors.onSuccessContainer;
    } else if (level == AqiLevel.moderate) {
      bg = colors.amberContainer;
      fg = colors.onAmberContainer;
    } else if (level == AqiLevel.sensitive) {
      bg = colors.orangeContainer;
      fg = colors.onOrangeContainer;
    } else {
      bg = colors.dangerContainer;
      fg = colors.onDangerContainer;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        s.wxAqi(aqi),
        textAlign: TextAlign.end,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _SyncChip extends StatelessWidget {
  final bool busy;
  final VoidCallback onTap;

  const _SyncChip({required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    return Material(
      color: colors.container,
      shape: const StadiumBorder(),
      child: InkWell(
        key: const Key('weather_sync'),
        customBorder: const StadiumBorder(),
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 1.6, color: colors.onContainer),
                )
              else
                Icon(Icons.sync_rounded, size: 13, color: colors.onContainer),
              const SizedBox(width: 4),
              Text(
                busy ? s.wxSyncing : s.wxSync,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: colors.onContainer),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The dots under the cards; the first is ➤ when it is the current location.
class _Dots extends StatelessWidget {
  final int count;
  final int active;
  final bool firstIsCurrent;

  const _Dots({required this.count, required this.active, required this.firstIsCurrent});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: i == 0 && firstIsCurrent
                ? Icon(Icons.near_me_rounded, size: 12, color: i == active ? colors.primary : colors.muted)
                : AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: i == active ? 16 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == active ? colors.primary : colors.muted,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
          ),
      ],
    );
  }
}
