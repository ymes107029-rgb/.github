import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/settings/settings_controller.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/auth_repository.dart';
import 'features/community/community_controller.dart';
import 'features/game/game_controller.dart';
import 'features/game/game_repository.dart';
import 'features/learning/course_repository.dart';
import 'features/learning/learning_controller.dart';
import 'features/learning/learning_record_repository.dart';
import 'features/studio/studio_controller.dart';
import 'features/tutor/tutor_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final courses = await loadStarterCourses(rootBundle);
  // Swap the Dev/Local repositories for Firebase-backed ones after
  // `flutterfire configure` (see docs/DEVELOPMENT.md).
  final auth = AuthController(DevAuthRepository(prefs));
  final records = LocalLearningRecordRepository(prefs);
  final learning = LearningController(records, courses);
  final community = CommunityController(
    LocalCommunityStore(prefs),
    loadRecord: records.load,
  );
  final studio = StudioController(LocalStudioStore(prefs), courses);
  final game = GameController(LocalGameRepository(prefs));
  // Real AI answers need the deployed Cloud Functions and Firebase sign-in:
  // flutter run --dart-define=TUTOR_ENDPOINT=https://asia-east1-<project>.cloudfunctions.net
  const endpoint = String.fromEnvironment('TUTOR_ENDPOINT');
  final TutorService tutor = endpoint.isEmpty
      ? OfflineTutorService(courses)
      : CloudTutorService(baseUrl: endpoint, idToken: auth.idToken);
  await bindToAuth(auth, learning, game, community, studio);
  runApp(
    LearningApp(
      settings: SettingsController(prefs),
      auth: auth,
      learning: learning,
      game: game,
      tutor: tutor,
      community: community,
      studio: studio,
    ),
  );
}

/// Keeps per-user progress in step with whoever is signed in, and turns
/// learning events into game rewards.
Future<void> bindToAuth(
  AuthController auth,
  LearningController learning,
  GameController game,
  CommunityController community,
  StudioController studio,
) async {
  learning.addEventListener(game.handle);
  // Re-bind only when the account or its role changes, not on every
  // notification (such as the busy flag while signing out or deleting).
  Object? bound = #none;
  Future<void> bind() async {
    final u = auth.user;
    final key = u == null ? null : (u.uid, u.role, u.displayName);
    if (key == bound) return;
    bound = key;
    await Future.wait([
      learning.bindUser(u?.uid),
      game.bindUser(u?.uid),
      community.bindUser(u),
      studio.bindUser(u),
    ]);
  }

  auth.addListener(bind);
  await bind();
}
