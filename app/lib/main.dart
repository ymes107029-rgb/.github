import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/settings/settings_controller.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // Swap DevAuthRepository for a Firebase-backed one after
  // `flutterfire configure` (see docs/DEVELOPMENT.md).
  runApp(
    LearningApp(
      settings: SettingsController(prefs),
      auth: AuthController(DevAuthRepository(prefs)),
    ),
  );
}
