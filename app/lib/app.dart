import 'package:material_ui/material_ui.dart';

import 'core/app_scope.dart';
import 'core/settings/settings_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/login_screen.dart';
import 'features/community/community_controller.dart';
import 'features/game/game_controller.dart';
import 'features/learning/learning_controller.dart';
import 'features/shell/home_shell.dart';
import 'features/studio/studio_controller.dart';
import 'features/tutor/tutor_service.dart';
import 'l10n/gen/app_localizations.dart';

class LearningApp extends StatelessWidget {
  const LearningApp({
    super.key,
    required this.settings,
    required this.auth,
    required this.learning,
    required this.game,
    required this.tutor,
    required this.community,
    required this.studio,
  });

  final SettingsController settings;
  final AuthController auth;
  final LearningController learning;
  final GameController game;
  final TutorService tutor;
  final CommunityController community;
  final StudioController studio;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: settings,
      auth: auth,
      learning: learning,
      game: game,
      tutor: tutor,
      community: community,
      studio: studio,
      child: ListenableBuilder(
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
              ? HomeShell(key: ValueKey(auth.user!.uid))
              : LoginScreen(auth: auth),
        ),
      ),
    );
  }
}
