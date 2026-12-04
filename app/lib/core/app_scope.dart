import 'package:material_ui/material_ui.dart';

import '../features/auth/auth_controller.dart';
import '../features/game/game_controller.dart';
import '../features/learning/learning_controller.dart';
import '../features/tutor/tutor_service.dart';
import 'settings/settings_controller.dart';

/// Makes the app-wide controllers reachable from any screen.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.settings,
    required this.auth,
    required this.learning,
    required this.game,
    required this.tutor,
    required super.child,
  });

  final SettingsController settings;
  final AuthController auth;
  final LearningController learning;
  final GameController game;
  final TutorService tutor;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) =>
      settings != old.settings ||
      auth != old.auth ||
      learning != old.learning ||
      game != old.game ||
      tutor != old.tutor;
}
