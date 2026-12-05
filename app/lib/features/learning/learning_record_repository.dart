import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Stores each learner's progress. Moves to Firestore
/// (users/{uid}/progress) once Firebase is connected.
abstract interface class LearningRecordRepository {
  Future<LearningRecord> load(String uid);
  Future<void> save(String uid, LearningRecord record);
  Future<void> delete(String uid);
}

class LocalLearningRecordRepository implements LearningRecordRepository {
  LocalLearningRecordRepository(this._prefs);

  final SharedPreferences _prefs;

  String _key(String uid) => 'learning.$uid';

  @override
  Future<LearningRecord> load(String uid) async {
    final raw = _prefs.getString(_key(uid));
    if (raw == null) return LearningRecord();
    return LearningRecord.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }

  @override
  Future<void> save(String uid, LearningRecord record) =>
      _prefs.setString(_key(uid), jsonEncode(record.toJson()));

  @override
  Future<void> delete(String uid) => _prefs.remove(_key(uid));
}
