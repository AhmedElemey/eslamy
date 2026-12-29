import 'dart:io';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import 'widget_content.dart';
import 'widget_content_kind.dart';

/// Bridges Flutter data to the native home-screen and Lock Screen widgets
/// (iOS WidgetKit extension `EslamyWidgetExtension` / Android
/// `EslamyWidgetProvider`).
///
/// Both native widgets read plain string keys from shared storage — an App
/// Group `UserDefaults` suite on iOS, `SharedPreferences` on Android — so
/// this class only needs to write those keys and ask the OS to redraw.
class WidgetDataService {
  WidgetDataService._();

  /// Must match the `com.apple.security.application-groups` entry in both
  /// Runner.entitlements and EslamyWidgetExtension.entitlements.
  static const String _appGroupId = 'group.com.eslamy.eslamy';

  /// The two Android widgets: the one that rotates between the content kinds,
  /// and the one with prayer times only. With their Kotlin package, because
  /// home_widget would otherwise look for them under the app's id.
  static const String _androidRotating =
      'com.eslamy.eslamy.EslamyWidgetProvider';
  static const String _androidPrayer =
      'com.eslamy.eslamy.EslamyPrayerWidgetProvider';

  static const _place = MethodChannel('com.eslamy.eslamy/place');

  /// Extra iOS `kind:` strings that show one content kind on the Lock Screen
  /// (see EslamyWidgetBundle.swift). WidgetKit only reloads the exact kind you
  /// name.
  static const Map<WidgetContentKind, String> _iosLockScreenKinds = {
    WidgetContentKind.prayer: 'EslamyPrayerLockWidget',
    WidgetContentKind.ayah: 'EslamyAyahLockWidget',
    WidgetContentKind.dua: 'EslamyDuaLockWidget',
    WidgetContentKind.hijri: 'EslamyHijriLockWidget',
  };

  /// What was last written, so that unchanged data doesn't redraw the widget.
  static final Map<String, Object> _written = {};

  /// The coming days' content for the Android widget, see WidgetTimeline.
  static Future<void> pushTimeline(String timeline) async {
    if (await _save({'widget_timeline': timeline})) await _update();
  }

  /// One content kind's current text, which is all the iOS widgets read.
  static Future<void> pushIosContent(WidgetContent content) async {
    final prefix = 'widget_${content.kind.storageKey}';
    final changed = await _save({
      '${prefix}_kicker': content.kicker,
      '${prefix}_primary': content.primary,
      '${prefix}_secondary': content.secondary,
    });
    if (!changed) return;
    await _update();
    await _update(iOSName: _iosLockScreenKinds[content.kind]!);
  }

  /// The iOS prayer card's 5-column schedule row, plus [date] for its header.
  static Future<void> pushIosPrayerSchedule(
    List<PrayerScheduleEntry> entries, {
    required String date,
  }) async {
    final changed = await _save({
      'widget_prayer_names': entries.map((e) => e.name).join(','),
      'widget_prayer_times': entries.map((e) => e.time).join(','),
      'widget_prayer_next_index': entries.indexWhere((e) => e.isNext),
      'widget_prayer_date': date,
    });
    if (changed) await _update();
  }

  /// Tells the native rotating home-screen widget which kinds the user has
  /// switched on (see WidgetCustomizationPage) and their rotation order.
  static Future<void> pushEnabledKinds(List<WidgetContentKind> kinds) async {
    final changed = await _save({
      'widget_enabled_kinds': kinds.map((k) => k.storageKey).join(','),
    });
    if (changed) await _update();
  }

  /// How long the rotating Android widget stays on each kind, 0 to not move by
  /// itself.
  static Future<void> pushTurnSeconds(int seconds) async {
    if (await _save({'widget_turn_seconds': '$seconds'})) await _update();
  }

  /// Whether the launcher lets the app offer its widget for the home screen.
  static Future<bool> canAddToHomeScreen() async =>
      Platform.isAndroid &&
      (await HomeWidget.isRequestPinWidgetSupported() ?? false);

  /// Opens the launcher's own "add this widget" dialog, for the widget with
  /// prayer times only or for the rotating one.
  static Future<void> addToHomeScreen({required bool prayerOnly}) =>
      HomeWidget.requestPinWidget(
        qualifiedAndroidName: prayerOnly ? _androidPrayer : _androidRotating,
      );

  /// Gives the Android widgets the name of the city the prayer times are for.
  /// The phone's geocoder needs the internet, so a name that was found is kept
  /// until the place or the [language] changes.
  static Future<void> pushCity(
    double latitude,
    double longitude,
    String language,
  ) async {
    final place =
        '${latitude.toStringAsFixed(2)},${longitude.toStringAsFixed(2)},$language';
    if (await HomeWidget.getWidgetData<String>('widget_city_place') == place) {
      return;
    }
    final city = await _place.invokeMethod<String>('cityName', {
      'latitude': latitude,
      'longitude': longitude,
      'language': language,
    });
    final changed = await _save({
      'widget_city': city ?? '',
      'widget_city_place': city == null ? '' : place,
    });
    if (changed) await _update();
  }

  /// Saves the [values] that changed and says whether any did.
  static Future<bool> _save(Map<String, Object> values) async {
    await HomeWidget.setAppGroupId(_appGroupId);
    var changed = false;
    for (final MapEntry(:key, :value) in values.entries) {
      if (_written[key] == value) continue;
      // Before the write, so that a second change made meanwhile isn't
      // compared with the value this one replaces.
      _written[key] = value;
      await HomeWidget.saveWidgetData<Object>(key, value);
      changed = true;
    }
    return changed;
  }

  static Future<void> _update({String iOSName = 'EslamyWidget'}) async {
    if (!Platform.isAndroid) {
      await HomeWidget.updateWidget(iOSName: iOSName);
      return;
    }
    for (final name in const [_androidRotating, _androidPrayer]) {
      await HomeWidget.updateWidget(qualifiedAndroidName: name);
    }
  }
}
