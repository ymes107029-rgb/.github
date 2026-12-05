import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../core/settings/settings_controller.dart';
import '../../l10n/gen/app_localizations.dart';

/// Notification management (plan 11): each kind can be turned off.
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = AppScope.of(context).settings;
    String title(NotifyKind k) => switch (k) {
      NotifyKind.daily => l.notifyDaily,
      NotifyKind.exam => l.notifyExam,
      NotifyKind.course => l.notifyCourse,
      NotifyKind.community => l.notifyCommunity,
      NotifyKind.rewards => l.notifyRewards,
    };
    String subtitle(NotifyKind k) => switch (k) {
      NotifyKind.daily => l.notifyDailyDesc,
      NotifyKind.exam => l.notifyExamDesc,
      NotifyKind.course => l.notifyCourseDesc,
      NotifyKind.community => l.notifyCommunityDesc,
      NotifyKind.rewards => l.notifyRewardsDesc,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.notificationSettings)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          children: [
            for (final k in NotifyKind.values) ...[
              SwitchListTile(
                key: Key('notify-${k.name}'),
                title: Text(title(k)),
                subtitle: Text(subtitle(k)),
                value: settings.notifyOn(k),
                onChanged: (v) => settings.setNotify(k, v),
              ),
              if (k == NotifyKind.daily && settings.notifyOn(k))
                ListTile(
                  key: const Key('reminderTime'),
                  contentPadding: const EdgeInsets.only(left: 32, right: 24),
                  leading: const Icon(Icons.schedule_rounded),
                  title: Text(l.reminderTime),
                  trailing: Text(settings.reminderTime.format(context)),
                  onTap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: settings.reminderTime,
                    );
                    if (t != null) await settings.setReminderTime(t);
                  },
                ),
            ],
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l.pushNotice,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
