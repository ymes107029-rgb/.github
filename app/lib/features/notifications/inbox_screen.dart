import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../community/community_screen.dart';
import '../community/community_widgets.dart' show EmptyNote, formatWhen;
import '../community/family_screen.dart';
import '../community/group_screen.dart';
import '../community/post_detail_screen.dart';
import '../quiz/mistakes_screen.dart';
import '../studio/course_editor_screen.dart';
import 'inbox.dart';
import 'notification_settings_screen.dart';

/// Builds the inbox from the app-wide controllers.
List<InboxItem> inboxOf(BuildContext context) {
  final s = AppScope.of(context);
  return buildInbox(
    settings: s.settings,
    community: s.community,
    studio: s.studio,
    learning: s.learning,
    game: s.game,
  );
}

Listenable inboxSources(BuildContext context) {
  final s = AppScope.of(context);
  return Listenable.merge([
    s.settings,
    s.community,
    s.studio,
    s.learning,
    s.game,
  ]);
}

/// Bell with the unread count, for the home page.
class InboxButton extends StatelessWidget {
  const InboxButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: inboxSources(context),
      builder: (context, _) {
        final uid = scope.auth.user?.uid;
        final n = uid == null
            ? 0
            : unreadCount(inboxOf(context), scope.settings.inboxSeen(uid));
        return IconButton(
          key: const Key('inboxButton'),
          tooltip: l.notifications,
          icon: Badge(
            isLabelVisible: n > 0,
            label: Text('$n', key: const Key('inboxBadge')),
            child: const Icon(Icons.notifications_rounded),
          ),
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const InboxScreen())),
        );
      },
    );
  }
}

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  late final _scope = AppScope.of(context);

  @override
  void dispose() {
    // Opening the inbox reads everything in it.
    if (_scope.auth.user?.uid case final uid?) {
      _scope.settings.markInboxSeen(uid, DateTime.now());
    }
    super.dispose();
  }

  void _push(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  void _open(InboxItem i) => switch (i.kind) {
    InboxKind.friendRequest => _push(const CommunityScreen(initialTab: 1)),
    InboxKind.familyRequest => _push(const FamilyScreen()),
    InboxKind.reply => _push(PostDetailScreen(postId: i.ref!)),
    InboxKind.homework => _push(GroupScreen(groupId: i.ref!)),
    InboxKind.courseApproved ||
    InboxKind.courseRejected => _push(CourseEditorScreen(id: i.ref!)),
    InboxKind.reviewMistakes => _push(const MistakesScreen()),
    InboxKind.dailyReminder => Navigator.pop(context),
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.notifications),
        actions: [
          IconButton(
            key: const Key('notifySettings'),
            tooltip: l.notificationSettings,
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _push(const NotificationSettingsScreen()),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: inboxSources(context),
        builder: (context, _) {
          final items = inboxOf(context);
          final seen = _scope.settings.inboxSeen(_scope.auth.user!.uid);
          if (items.isEmpty) return EmptyNote(l.inboxEmpty);
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              for (final i in items)
                ListTile(
                  key: Key('inbox-${i.kind.name}-${i.ref ?? ''}'),
                  leading: Icon(_icon(i.kind)),
                  title: Text(_text(l, i)),
                  subtitle: i.at == null
                      ? null
                      : Text(formatWhen(context, i.at!)),
                  trailing: i.at != null && i.at!.isAfter(seen)
                      ? const Badge(smallSize: 10)
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: () => _open(i),
                ),
            ],
          );
        },
      ),
    );
  }

  static IconData _icon(InboxKind k) => switch (k) {
    InboxKind.dailyReminder => Icons.today_rounded,
    InboxKind.reviewMistakes => Icons.menu_book_rounded,
    InboxKind.homework => Icons.assignment_rounded,
    InboxKind.courseApproved => Icons.verified_rounded,
    InboxKind.courseRejected => Icons.feedback_rounded,
    InboxKind.friendRequest => Icons.person_add_rounded,
    InboxKind.familyRequest => Icons.family_restroom_rounded,
    InboxKind.reply => Icons.chat_bubble_rounded,
  };

  static String _text(AppLocalizations l, InboxItem i) => switch (i.kind) {
    InboxKind.dailyReminder => l.inboxDaily,
    InboxKind.reviewMistakes => l.inboxMistakes(i.count ?? 0),
    InboxKind.homework => l.inboxHomework(i.what ?? ''),
    InboxKind.courseApproved => l.inboxApproved(i.what ?? ''),
    InboxKind.courseRejected => l.inboxRejected(i.what ?? ''),
    InboxKind.friendRequest => l.inboxFriend(i.who ?? ''),
    InboxKind.familyRequest => l.inboxFamily(i.who ?? ''),
    InboxKind.reply => l.inboxReply(i.who ?? '', i.what ?? ''),
  };
}
