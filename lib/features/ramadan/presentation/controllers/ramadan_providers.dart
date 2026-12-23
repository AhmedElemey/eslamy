import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../prayer_times/presentation/controllers/prayer_times_providers.dart';
import '../../../settings/service/settings_database.dart';
import '../../models/ramadan_schedule.dart';

class ImsakMinutesNotifier extends StateNotifier<int> {
  ImsakMinutesNotifier() : super(10) {
    _load();
  }

  static const options = [0, 5, 10, 15, 20];

  Future<void> _load() async {
    final minutes = await SettingsDatabase().getImsakMinutes();
    if (mounted) state = minutes;
  }

  Future<void> set(int minutes) async {
    await SettingsDatabase().setImsakMinutes(minutes);
    if (mounted) state = minutes;
  }
}

final imsakMinutesProvider = StateNotifierProvider<ImsakMinutesNotifier, int>(
  (ref) => ImsakMinutesNotifier(),
);

/// Null until the prayer times are known. Also refreshed when the day
/// changes, because the prayer times are.
final ramadanScheduleProvider = Provider<RamadanSchedule?>((ref) {
  final config = ref.watch(prayerTimesProvider.select((s) => s.config));
  if (config == null) return null;
  return RamadanSchedule.around(
    DateTime.now(),
    config,
    imsakMinutes: ref.watch(imsakMinutesProvider),
  );
});
