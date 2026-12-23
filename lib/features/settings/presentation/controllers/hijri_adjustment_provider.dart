import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../service/settings_database.dart';

/// Days the user shifts every Hijri date in the app by, for countries whose
/// month started before or after the Umm al-Qura calendar's.
class HijriAdjustmentNotifier extends StateNotifier<int> {
  HijriAdjustmentNotifier() : super(0) {
    _load();
  }

  Future<void> _load() async {
    final days = await SettingsDatabase().getHijriAdjustment();
    if (mounted) state = days;
  }

  Future<void> set(int days) async {
    await SettingsDatabase().setHijriAdjustment(days);
    if (mounted) state = days;
  }
}

final hijriAdjustmentProvider =
    StateNotifierProvider<HijriAdjustmentNotifier, int>(
      (ref) => HijriAdjustmentNotifier(),
    );
