import 'package:material_ui/material_ui.dart';

import '../features/auth/auth_controller.dart';
import '../features/learning/learning_controller.dart';
import 'settings/settings_controller.dart';

/// Makes the app-wide controllers reachable from any screen.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.settings,
    required this.auth,
    required this.learning,
    required super.child,
  });

  final SettingsController settings;
  final AuthController auth;
  final LearningController learning;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) =>
      settings != old.settings || auth != old.auth || learning != old.learning;
}
