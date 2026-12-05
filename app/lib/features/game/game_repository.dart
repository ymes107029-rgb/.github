import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'game_models.dart';

/// Storage for game progress.
///
/// SECURITY: the local implementation is for development only. In
/// production, coins, diamonds and XP must be granted and spent by Cloud
/// Functions (plan section 12.3); the app may only read them.
abstract interface class GameRepository {
  Future<GameState> load(String uid);
  Future<void> save(String uid, GameState state);
  Future<void> delete(String uid);
}

class LocalGameRepository implements GameRepository {
  LocalGameRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<GameState> load(String uid) async {
    final raw = _prefs.getString('game.$uid');
    return raw == null
        ? GameState()
        : GameState.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }

  @override
  Future<void> save(String uid, GameState state) =>
      _prefs.setString('game.$uid', jsonEncode(state.toJson()));

  @override
  Future<void> delete(String uid) => _prefs.remove('game.$uid');
}
