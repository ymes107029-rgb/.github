import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/settings/settings_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../about/about_screen.dart';
import '../admin/admin_screen.dart';
import '../auth/auth_repository.dart';
import '../community/community_screen.dart';
import '../community/family_screen.dart';
import '../courses/course_widgets.dart';
import '../studio/studio_screen.dart';
import '../game/game_models.dart';
import '../learning/models.dart';
import '../game/growth_screen.dart';
import '../game/room_screen.dart';
import '../learning/learning_controller.dart';
import '../notifications/notification_settings_screen.dart';
import '../quiz/mistakes_screen.dart';
import '../quiz/quiz_history_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final settings = scope.settings;
    final auth = scope.auth;
    return Scaffold(
      appBar: AppBar(title: Text(l.profileTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          settings,
          auth,
          scope.learning,
          scope.game,
        ]),
        builder: (context, _) {
          final user = auth.user;
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              if (user != null)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scope.game
                        .equipped(ItemCategory.avatarBg)
                        ?.color,
                    child: Text(
                      user.displayName.characters.first.toUpperCase(),
                    ),
                  ),
                  title: Text(user.displayName),
                  subtitle: Text(
                    '${user.email} · ${roleLabel(l, user.role.name)}',
                  ),
                ),
              _Stats(learning: scope.learning),
              ListTile(
                key: const Key('growthTile'),
                leading: const Icon(Icons.emoji_events_rounded),
                title: Text(l.achievements),
                trailing: Text(
                  '${scope.game.achievements.length}/${Achievement.values.length}',
                ),
                onTap: () => _push(context, const GrowthScreen()),
              ),
              ListTile(
                key: const Key('roomTile'),
                leading: const Icon(Icons.cottage_rounded),
                title: Text(l.myRoom),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const RoomScreen()),
              ),
              ListTile(
                key: const Key('mistakeBookTile'),
                leading: const Icon(Icons.menu_book_rounded),
                title: Text(l.mistakeBook),
                trailing: Text('${scope.learning.mistakes.length}'),
                onTap: () => _push(context, const MistakesScreen()),
              ),
              ListTile(
                key: const Key('quizHistoryTile'),
                leading: const Icon(Icons.history_rounded),
                title: Text(l.quizHistory),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const QuizHistoryScreen()),
              ),
              const Divider(),
              ListTile(
                key: const Key('communityTile'),
                leading: const Icon(Icons.forum_rounded),
                title: Text(l.community),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const CommunityScreen()),
              ),
              ListTile(
                key: const Key('familyTile'),
                leading: const Icon(Icons.family_restroom_rounded),
                title: Text(l.family),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const FamilyScreen()),
              ),
              if (user?.isTeacher ?? false)
                ListTile(
                  key: const Key('studioTile'),
                  leading: const Icon(Icons.co_present_rounded),
                  title: Text(l.teacherStudio),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _push(context, const StudioScreen()),
                ),
              if (user?.isAdmin ?? false)
                ListTile(
                  key: const Key('adminTile'),
                  leading: const Icon(Icons.admin_panel_settings_rounded),
                  title: Text(l.adminConsole),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _push(context, const AdminScreen()),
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
                key: const Key('stageTile'),
                leading: const Icon(Icons.school_rounded),
                title: Text(l.learnerStage),
                trailing: DropdownButton<CourseLevel>(
                  key: const Key('stageDropdown'),
                  value: settings.learnerStage,
                  underline: const SizedBox(),
                  onChanged: (s) =>
                      s == null ? null : settings.setLearnerStage(s),
                  items: [
                    for (final s in CourseLevel.values)
                      DropdownMenuItem(value: s, child: Text(levelLabel(s, l))),
                  ],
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
                onTap: () => _pickLanguage(context, l, settings),
              ),
              ListTile(
                key: const Key('notifyTile'),
                leading: const Icon(Icons.notifications_rounded),
                title: Text(l.notificationSettings),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const NotificationSettingsScreen()),
              ),
              ListTile(
                key: const Key('aboutTile'),
                leading: const Icon(Icons.info_rounded),
                title: Text(l.about),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const AboutScreen()),
              ),
              if (user != null)
                ListTile(
                  key: const Key('devRoleTile'),
                  leading: const Icon(Icons.science_rounded),
                  title: Text(l.devRole),
                  subtitle: Text(l.devRoleHint),
                  trailing: DropdownButton<UserRole>(
                    key: const Key('roleDropdown'),
                    value: user.role,
                    underline: const SizedBox(),
                    onChanged: (r) => r == null ? null : auth.devSetRole(r),
                    items: [
                      for (final r in UserRole.values)
                        DropdownMenuItem(
                          value: r,
                          child: Text(roleLabel(l, r.name)),
                        ),
                    ],
                  ),
                ),
              const Divider(),
              ListTile(
                key: const Key('signOut'),
                leading: const Icon(Icons.logout_rounded),
                title: Text(l.signOut),
                onTap: auth.signOut,
              ),
              ListTile(
                key: const Key('deleteAccount'),
                leading: Icon(
                  Icons.delete_forever_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  l.deleteAccount,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () => _confirmDelete(context, l),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, AppLocalizations l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_rounded),
        title: Text(l.deleteAccountTitle),
        content: Text(l.deleteAccountBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            key: const Key('confirmDelete'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.deleteAccount),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await deleteAccount(AppScope.of(context));
    }
  }

  void _push(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _pickLanguage(
    BuildContext context,
    AppLocalizations l,
    SettingsController settings,
  ) async {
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

class _Stats extends StatelessWidget {
  const _Stats({required this.learning});

  final LearningController learning;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final avg = learning.averagePercent;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _stat(context, l.statsLessons, '${learning.totalLessonsDone}'),
          _stat(context, l.statsQuizzes, '${learning.attempts.length}'),
          _stat(context, l.statsAverage, avg == null ? '–' : '$avg%'),
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Text(value, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Erases the signed-in user's data everywhere, then the account itself
/// (plan 12.3; also required by the app stores). With Firebase this
/// becomes one Cloud Function call so nothing is left half-deleted.
Future<void> deleteAccount(AppScope scope) async {
  await scope.community.deleteMyData();
  await scope.studio.deleteMyData();
  await scope.learning.deleteData();
  await scope.game.deleteData();
  await scope.auth.deleteAccount();
}
