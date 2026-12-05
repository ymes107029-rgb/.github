import '../../core/settings/settings_controller.dart';
import '../community/community_controller.dart';
import '../game/game_controller.dart';
import '../learning/learning_controller.dart';
import '../studio/studio_controller.dart';

/// What a notification is about. Each belongs to one [NotifyKind] that
/// the user can switch off in notification settings.
enum InboxKind {
  dailyReminder(NotifyKind.daily),
  reviewMistakes(NotifyKind.exam),
  homework(NotifyKind.course),
  courseApproved(NotifyKind.course),
  courseRejected(NotifyKind.course),
  friendRequest(NotifyKind.community),
  familyRequest(NotifyKind.community),
  reply(NotifyKind.community);

  const InboxKind(this.category);
  final NotifyKind category;
}

/// One line in the notification inbox.
///
/// Reminders ([at] is null) stay while they apply; events with a time
/// count as unread until the inbox is opened after them.
class InboxItem {
  const InboxItem(
    this.kind, {
    this.at,
    this.ref,
    this.who,
    this.what,
    this.count,
  });

  final InboxKind kind;
  final DateTime? at;

  /// Id of the post, course, group or member the item opens.
  final String? ref;

  /// A person's name, where the message names one.
  final String? who;

  /// A title (course, post), where the message names one.
  final String? what;
  final int? count;
}

/// Collects the in-app notifications for the signed-in user (plan 11).
///
/// Push delivery (Firebase Cloud Messaging) sends the same categories
/// once Firebase is connected; see docs/DEVELOPMENT.md.
List<InboxItem> buildInbox({
  required SettingsController settings,
  required CommunityController community,
  required StudioController studio,
  required LearningController learning,
  required GameController game,
}) {
  final me = community.me;
  if (me == null) return const [];
  final items = <InboxItem>[
    for (final uid in community.incomingRequests)
      InboxItem(InboxKind.friendRequest, ref: uid, who: community.nameOf(uid)),
    for (final f in community.myParents)
      if (!f.approved)
        InboxItem(InboxKind.familyRequest, who: community.nameOf(f.parentUid)),
    if (!game.dailyDone) const InboxItem(InboxKind.dailyReminder),
    if (learning.mistakes.isNotEmpty)
      InboxItem(InboxKind.reviewMistakes, count: learning.mistakes.length),
    for (final g in community.myGroups)
      if (g.ownerUid != me.uid)
        for (final id in g.assignments)
          if (learning.courses.byId(id) case final c?)
            if (learning.lessonsDone(c) < c.lessons.length)
              InboxItem(InboxKind.homework, ref: g.id, what: c.title),
    for (final d in studio.mine)
      if (d.reviewedAt case final at?)
        if (d.status == DraftStatus.published)
          InboxItem(InboxKind.courseApproved, at: at, ref: d.id, what: d.title)
        else if (d.status == DraftStatus.rejected)
          InboxItem(InboxKind.courseRejected, at: at, ref: d.id, what: d.title),
    for (final p in community.state.posts)
      if (p.authorUid == me.uid)
        for (final r in community.visibleReplies(p))
          if (r.authorUid != me.uid)
            InboxItem(
              InboxKind.reply,
              at: r.at,
              ref: p.id,
              who: r.authorName,
              what: p.title,
            ),
  ];
  final visible = [
    for (final i in items)
      if (settings.notifyOn(i.kind.category)) i,
  ];
  // Reminders first, then events newest first.
  visible.sort((a, b) {
    if (a.at == null || b.at == null) {
      return (a.at == null ? 0 : 1) - (b.at == null ? 0 : 1);
    }
    return b.at!.compareTo(a.at!);
  });
  return visible;
}

/// Items that deserve the badge: requests waiting for an answer, and
/// events since the inbox was last opened.
int unreadCount(List<InboxItem> items, DateTime seen) => items
    .where(
      (i) =>
          i.kind == InboxKind.friendRequest ||
          i.kind == InboxKind.familyRequest ||
          (i.at != null && i.at!.isAfter(seen)),
    )
    .length;
