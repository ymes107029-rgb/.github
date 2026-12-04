import 'package:material_ui/material_ui.dart';

import '../../core/settings/settings_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_controller.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.settings, required this.auth});

  final SettingsController settings;
  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final user = auth.user;
    return Scaffold(
      appBar: AppBar(title: Text(l.profileTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            if (user != null)
              ListTile(
                leading: CircleAvatar(
                  child: Text(user.displayName.characters.first.toUpperCase()),
                ),
                title: Text(user.displayName),
                subtitle: Text(user.email),
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                l.settings,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode_rounded),
              title: Text(l.theme),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SegmentedButton<ThemeMode>(
                  key: const Key('themeSelector'),
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(l.themeSystem),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(l.themeLight),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(l.themeDark),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => settings.setThemeMode(s.first),
                ),
              ),
            ),
            ListTile(
              key: const Key('languageTile'),
              leading: const Icon(Icons.language_rounded),
              title: Text(l.language),
              subtitle: Text(
                settings.locale == null
                    ? l.languageSystem
                    : localeDisplayName(settings.locale!),
              ),
              onTap: () => _pickLanguage(context, l),
            ),
            const Divider(),
            ListTile(
              key: const Key('signOut'),
              leading: const Icon(Icons.logout_rounded),
              title: Text(l.signOut),
              onTap: auth.signOut,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickLanguage(BuildContext context, AppLocalizations l) async {
    // Wrapped in a record so "follow system" (null) differs from "cancelled".
    final picked = await showDialog<({Locale? locale})>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l.language),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, (locale: null)),
            child: Text(l.languageSystem),
          ),
          for (final locale in supportedAppLocales)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, (locale: locale)),
              child: Text(localeDisplayName(locale)),
            ),
        ],
      ),
    );
    if (picked != null) await settings.setLocale(picked.locale);
  }
}
