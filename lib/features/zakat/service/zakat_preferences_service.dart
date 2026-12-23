import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Remembers what was typed into the zakat calculator, as typed, so next
/// year's calculation starts from this one.
class ZakatPreferencesService {
  static const _key = 'zakat_calculator_fields';

  Future<Map<String, String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
  }

  Future<void> save(Map<String, String> fields) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(fields));
  }
}
