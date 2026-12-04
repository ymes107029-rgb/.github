import 'package:material_ui/material_ui.dart';

import 'core/settings/settings_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/login_screen.dart';
import 'features/shell/home_shell.dart';
import 'l10n/gen/app_localizations.dart';

class LearningApp extends StatelessWidget {
  const LearningApp({super.key, required this.settings, required this.auth});

  final SettingsController settings;
  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([settings, auth]),
      builder: (context, _) => MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: settings.themeMode,
        locale: settings.locale,
        supportedLocales: supportedAppLocales,
        localeResolutionCallback: (device, _) => resolveAppLocale(device),
        // material_ui's own delegates: the ones gen-l10n emits come from the
        // deprecated flutter_localizations Material classes.
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: auth.isSignedIn
            ? HomeShell(settings: settings, auth: auth)
            : LoginScreen(auth: auth),
      ),
    );
  }
}
