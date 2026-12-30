import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/localization/weather_strings.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/weather/open_meteo.dart';
import 'package:prewev/weather/weather_models.dart';
import 'package:prewev/weather/weather_store.dart';
import 'package:prewev/widgets/app_toast.dart';

/// "এলাকা যোগ করুন" (approved design J4, D-058): type a name, pick a place
/// anywhere in the world. Uses Open-Meteo's geocoding (GeoNames); Bangla
/// names when GeoNames has them, otherwise English.
class WeatherSearchPage extends StatefulWidget {
  static const String id = 'weather_search';

  const WeatherSearchPage({super.key});

  @override
  State<WeatherSearchPage> createState() => _WeatherSearchPageState();
}

class _WeatherSearchPageState extends State<WeatherSearchPage> {
  final _controller = TextEditingController();

  /// Waits a moment after the last key press, so not every letter is sent.
  Timer? _wait;
  bool _searching = false;
  List<WeatherPlace>? _results;
  WeatherFailure? _failure;

  /// Counts searches, so an old answer never replaces a newer one.
  int _searchNumber = 0;

  @override
  void dispose() {
    _wait?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onTyped(String text, String language) {
    _wait?.cancel();
    setState(() {});
    if (text.trim().length < 2) {
      setState(() {
        _results = null;
        _failure = null;
        _searching = false;
      });
      return;
    }
    _wait = Timer(const Duration(milliseconds: 500), () => _search(text, language));
  }

  Future<void> _search(String text, String language) async {
    final number = ++_searchNumber;
    setState(() => _searching = true);
    List<WeatherPlace>? results;
    WeatherFailure? failure;
    try {
      results = await OpenMeteo.search(text, language);
    } on WeatherException catch (error) {
      failure = error.failure;
    } catch (_) {
      failure = WeatherFailure.broken;
    }
    if (!mounted || number != _searchNumber) return;
    setState(() {
      _searching = false;
      _results = results;
      _failure = failure;
    });
  }

  Future<void> _add(WeatherPlace place) async {
    final s = AppStrings.of(context);
    final store = WeatherStore.instance;
    if (!store.canAddMore) {
      showAppToast(context, s.wxFull(WeatherStore.maxSaved), error: true);
      return;
    }
    final added = await store.addPlace(place);
    if (!mounted) return;
    if (added) {
      showAppToast(context, s.wxAdded(place.name));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);
    final results = _results;

    return Scaffold(
      appBar: AppBar(title: Text(s.wxAddTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TextField(
            key: const Key('weather_search_field'),
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (text) => _onTyped(text, s.language),
            onSubmitted: (text) {
              _wait?.cancel();
              if (text.trim().length >= 2) _search(text, s.language);
            },
            decoration: InputDecoration(
              hintText: s.wxSearchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _controller.clear();
                        _onTyped('', s.language);
                      },
                    ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 6),
          _note(colors, s.wxSearchHelp),
          const SizedBox(height: 16),
          if (_searching)
            // Work is going on: a turning circle with the words.
            Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: colors.primary),
                ),
                const SizedBox(width: 10),
                _note(colors, s.wxSearching),
              ],
            )
          else if (_failure == WeatherFailure.noInternet)
            _note(colors, s.wxNoNetTitle)
          else if (_failure != null)
            _note(colors, s.wxBrokenTitle)
          else if (results != null && results.isEmpty)
            _note(colors, s.wxNothingFound)
          else if (results != null) ...[
            Text(s.wxFound(results.length),
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
            const SizedBox(height: 8),
            for (final place in results) _resultRow(s, colors, place),
          ],
          const SizedBox(height: 10),
          _note(colors, s.wxMaxNote(WeatherStore.maxSaved)),
        ],
      ),
    );
  }

  Widget _resultRow(AppStrings s, AppColors colors, WeatherPlace place) {
    final added = WeatherStore.instance.isSaved(place);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.place_outlined, size: 20, color: colors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(place.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.text1)),
                  if (place.detail.isNotEmpty)
                    Text(place.detail, style: TextStyle(fontSize: 12.5, color: colors.text2)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (added)
              Text(s.wxAlreadyAdded, style: TextStyle(fontSize: 12, color: colors.text3))
            else
              FilledButton.tonal(
                onPressed: () => _add(place),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.container,
                  foregroundColor: colors.onContainer,
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: const StadiumBorder(),
                ),
                child: Text(s.wxAdd, style: const TextStyle(fontSize: 13)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _note(AppColors colors, String text) {
    return Text(text, style: TextStyle(fontSize: 12, height: 1.5, color: colors.text2));
  }
}
