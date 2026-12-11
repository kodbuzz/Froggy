import 'package:flutter/services.dart' show AssetManifest, rootBundle;

import '../models/weather.dart';

class SceneAssets {
  final String background;
  final String frog;
  const SceneAssets(this.background, this.frog);
}

class AssetCatalog {
  AssetCatalog._(this._available, this.scenes);

  final Set<String> _available;

  final List<String> scenes;

  static const _neutralOrder = <WeatherCondition>[
    WeatherCondition.cloudy,
    WeatherCondition.hazy,
    WeatherCondition.sunny,
    WeatherCondition.rainy,
    WeatherCondition.snowy,
  ];

  static Future<AssetCatalog> load() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final available = manifest
        .listAssets()
        .where((a) =>
            a.startsWith('assets/') &&
            (a.endsWith('_bg.webp') || a.endsWith('_frog.flr')))
        .toSet();

    final scenes = <String>{};
    for (final a in available) {
      if (a.endsWith('_frog.flr')) {
        scenes.add(a.substring('assets/'.length).split('_').first);
      }
    }
    final ordered = scenes.toList()..sort();
    return AssetCatalog._(available, ordered);
  }

  String _bg(String scene, DayPart tod, WeatherCondition cond) =>
      'assets/${scene}_${tod.asset}_${cond.asset}_bg.webp';

  String _frog(String scene, DayPart tod, WeatherCondition cond) =>
      'assets/${scene}_${tod.asset}_${cond.asset}_frog.flr';

  DayPart _adjacentTod(DayPart tod) {
    switch (tod) {
      case DayPart.morning:
        return DayPart.day;
      case DayPart.day:
        return DayPart.morning;
      case DayPart.sunset:
        return DayPart.night;
      case DayPart.night:
        return DayPart.sunset;
    }
  }

  String _resolveBackground(String scene, DayPart tod, WeatherCondition cond) {
    final exact = _bg(scene, tod, cond);
    if (_available.contains(exact)) return exact;

    for (final c in _neutralOrder) {
      final cand = _bg(scene, tod, c);
      if (_available.contains(cand)) return cand;
    }

    final alt = _adjacentTod(tod);
    final altExact = _bg(scene, alt, cond);
    if (_available.contains(altExact)) return altExact;
    for (final c in _neutralOrder) {
      final cand = _bg(scene, alt, c);
      if (_available.contains(cand)) return cand;
    }

    return _available.firstWhere(
      (a) => a.startsWith('assets/${scene}_') && a.endsWith('_bg.webp'),
      orElse: () => exact,
    );
  }

  String _resolveFrog(String scene, DayPart tod, WeatherCondition cond) {
    final exact = _frog(scene, tod, cond);
    if (_available.contains(exact)) return exact;
    final alt = _frog(scene, _adjacentTod(tod), cond);
    if (_available.contains(alt)) return alt;
    return _available.firstWhere(
      (a) => a.startsWith('assets/${scene}_') && a.endsWith('_frog.flr'),
      orElse: () => exact,
    );
  }

  /// Frog animations in which the frog wears a face mask: all the hazy ones,
  /// plus two cloudy ones that reuse the masked frog.
  static const maskedFrogs = <String>{
    'assets/fields_day_hazy_frog.flr',
    'assets/fields_morning_hazy_frog.flr',
    'assets/fields_night_hazy_frog.flr',
    'assets/fields_sunset_hazy_frog.flr',
    'assets/hill_day_hazy_frog.flr',
    'assets/hill_morning_hazy_frog.flr',
    'assets/hill_night_hazy_frog.flr',
    'assets/hill_sunset_cloudy_frog.flr',
    'assets/hill_sunset_hazy_frog.flr',
    'assets/mushroom_day_hazy_frog.flr',
    'assets/mushroom_morning_hazy_frog.flr',
    'assets/mushroom_night_cloudy_frog.flr',
    'assets/mushroom_night_hazy_frog.flr',
    'assets/mushroom_sunset_hazy_frog.flr',
  };

  /// Frog animations made for the mushroom scene but shipped under another
  /// scene's name, so their foreground does not line up with the background.
  static const misplacedFrogs = <String>{
    'assets/fields_day_snowy_frog.flr',
    'assets/fields_night_rainy_frog.flr',
    'assets/hill_day_snowy_frog.flr',
  };

  /// Every scene, time of day and weather combination, in a stable order
  /// (scene, then time of day, then weather). Combinations whose files are
  /// missing fall back the same way as [resolve], and repeats are dropped,
  /// as are the misplaced frogs and, unless [includeMasked], the masked ones.
  List<SceneAssets> allCombinations({bool includeMasked = true}) {
    const dayParts = [
      DayPart.morning,
      DayPart.day,
      DayPart.sunset,
      DayPart.night,
    ];
    const conditions = [
      WeatherCondition.sunny,
      WeatherCondition.cloudy,
      WeatherCondition.hazy,
      WeatherCondition.rainy,
      WeatherCondition.snowy,
    ];
    final seen = <String>{};
    final out = <SceneAssets>[];
    for (final scene in scenes) {
      for (final tod in dayParts) {
        for (final cond in conditions) {
          final a = resolve(scene: scene, dayPart: tod, condition: cond);
          if (misplacedFrogs.contains(a.frog)) continue;
          if (!includeMasked && maskedFrogs.contains(a.frog)) continue;
          if (seen.add('${a.background}|${a.frog}')) out.add(a);
        }
      }
    }
    return out;
  }

  SceneAssets resolve({
    required String scene,
    required DayPart dayPart,
    required WeatherCondition condition,
  }) {
    return SceneAssets(
      _resolveBackground(scene, dayPart, condition),
      _resolveFrog(scene, dayPart, condition),
    );
  }
}
