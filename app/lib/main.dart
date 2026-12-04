import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/settings/settings_controller.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/auth_repository.dart';
import 'features/learning/course_repository.dart';
import 'features/learning/learning_controller.dart';
import 'features/learning/learning_record_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final courses = await loadStarterCourses(rootBundle);
  // Swap the Dev/Local repositories for Firebase-backed ones after
  // `flutterfire configure` (see docs/DEVELOPMENT.md).
  final auth = AuthController(DevAuthRepository(prefs));
  final learning = LearningController(
    LocalLearningRecordRepository(prefs),
    courses,
  );
  await bindLearningToAuth(auth, learning);
  runApp(
    LearningApp(
      settings: SettingsController(prefs),
      auth: auth,
      learning: learning,
    ),
  );
}

/// Keeps the learning records in step with whoever is signed in.
Future<void> bindLearningToAuth(
  AuthController auth,
  LearningController learning,
) async {
  auth.addListener(() => learning.bindUser(auth.user?.uid));
  await learning.bindUser(auth.user?.uid);
}
