import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../engine/models.dart';

class SaveStore {
  static const _key = 'save_v1';

  Future<GameState?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final j = jsonDecode(raw);
      if (j is! Map<String, dynamic>) return null;
      return gameStateFromJson(j);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(GameState s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(s.toJson()));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
