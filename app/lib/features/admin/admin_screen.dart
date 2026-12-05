import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../about/about_screen.dart' show feedbackKindLabel;
import '../community/community_models.dart';
import '../community/community_widgets.dart';
import '../courses/course_widgets.dart';
import '../studio/studio_controller.dart';

String roleLabel(AppLocalizations l, String role) => switch (role) {
  'parent' => l.roleParent,
  'teacher' => l.roleTeacher,
  'admin' => l.roleAdmin,
  _ => l.roleLearner,
};

/// A tab that redraws whenever community or course data changes.
abstract class _LiveTab extends StatelessWidget {
  const _LiveTab();

  Widget buildLive(BuildContext context);

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.community, scope.studio]),
      builder: (context, _) => buildLive(context),
    );
  }
}

/// Administrator console (plan 6.4): overview, reports, course review
/// and members.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.adminConsole),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: l.overview),
              Tab(key: const Key('tabReports'), text: l.reports),
              Tab(key: const Key('tabReview'), text: l.courseReview),
              Tab(key: const Key('tabMembers'), text: l.members),
              Tab(key: const Key('tabFeedback'), text: l.feedbackInbox),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _Overview(),
            _Reports(),
            _Review(),
            _Members(),
            _Feedback(),
          ],
        ),
      ),
    );
  }
}

class _Overview extends _LiveTab {
  const _Overview();

  @override
  Widget buildLive(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final s = scope.community.state;
    final stats = [
      (Icons.people_rounded, l.members, s.profiles.length),
      (Icons.forum_rounded, l.forumPosts, s.posts.length),
      (Icons.flag_rounded, l.openReports, scope.community.openReports.length),
      (
        Icons.rate_review_rounded,
        l.pendingCourses,
        scope.studio.pending.length,
      ),
      (Icons.school_rounded, l.teacherCourses, scope.studio.publishedCount),
      (Icons.groups_rounded, l.groups, s.groups.length),
    ];
    return GridView(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200,
        mainAxisExtent: 110,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
      ),
      children: [
        for (final (icon, label, n) in stats)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: Theme.of(context).colorScheme.primary),
                  const Spacer(),
                  Text('$n', style: Theme.of(context).textTheme.headlineSmall),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Reports extends _LiveTab {
  const _Reports();

  @override
  Widget buildLive(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final community = AppScope.of(context).community;
    final reports = community.openReports;
    if (reports.isEmpty) return EmptyNote(l.noReports);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final r in reports)
          Card(
            key: Key('report-${r.id}'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(_icon(r), size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          reasonLabel(l, r.reason),
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      Text(
                        formatWhen(context, r.at),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(r.excerpt),
                  const SizedBox(height: 8),
                  Text(
                    l.reportedBy(
                      community.nameOf(r.reporterUid),
                      community.nameOf(r.targetUid),
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        key: Key('dismiss-${r.id}'),
                        onPressed: () => community.moderate(r, remove: false),
                        child: Text(l.dismissReport),
                      ),
                      if (r.postId != null || r.messageId != null)
                        FilledButton.tonal(
                          key: Key('remove-${r.id}'),
                          onPressed: () => community.moderate(r, remove: true),
                          child: Text(l.removeContent),
                        ),
                      TextButton(
                        onPressed: () async {
                          await community.setSuspended(r.targetUid, true);
                          await community.moderate(r, remove: true);
                        },
                        child: Text(l.suspendAuthor),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  IconData _icon(Report r) => r.messageId != null
      ? Icons.chat_rounded
      : r.replyId != null
      ? Icons.reply_rounded
      : r.postId != null
      ? Icons.article_rounded
      : Icons.person_rounded;
}

class _Review extends _LiveTab {
  const _Review();

  Future<void> _reject(BuildContext context, CourseDraft d) async {
    final l = AppLocalizations.of(context);
    final note = await askForText(
      context,
      l.rejectCourse,
      label: l.rejectReason,
    );
    if (note == null || !context.mounted) return;
    final ok = await AppScope.of(context).studio
        .review(d, approve: false, note: note);
    if (!ok && context.mounted) {
      showOutcome(context, null, ok: l.rejectReasonRequired);
    }
  }

  @override
  Widget buildLive(BuildContext context) {
    final l = AppLocalizations.of(context);
    final studio = AppScope.of(context).studio;
    final pending = studio.pending;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l.reviewChecklist, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        if (pending.isEmpty) EmptyNote(l.noPendingCourses),
        for (final d in pending)
          Card(
            key: Key('pending-${d.id}'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.title, style: Theme.of(context).textTheme.titleMedium),
                  Text(
                    '${d.authorName} · ${d.domain.label(l)} · '
                    '${levelLabel(d.level, l)} · '
                    '${l.lessonCount(d.lessons.length)} · '
                    '${l.questionCount(d.quiz.length)}',
                  ),
                  const SizedBox(height: 4),
                  Text(d.summary),
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        key: Key('preview-${d.id}'),
                        onPressed: () => openCourse(context, d.toCourse()),
                        child: Text(l.preview),
                      ),
                      TextButton(
                        key: Key('reject-${d.id}'),
                        onPressed: () => _reject(context, d),
                        child: Text(l.rejectCourse),
                      ),
                      FilledButton(
                        key: Key('approve-${d.id}'),
                        onPressed: () => studio.review(d, approve: true),
                        child: Text(l.approveCourse),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Members extends _LiveTab {
  const _Members();

  @override
  Widget buildLive(BuildContext context) {
    final l = AppLocalizations.of(context);
    final community = AppScope.of(context).community;
    final me = community.me?.uid;
    final members = community.state.profiles.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (final m in members)
          SwitchListTile(
            key: Key('member-${m.uid}'),
            secondary: CircleAvatar(child: Text(m.name.characters.first)),
            title: Text(m.name),
            subtitle: Text(
              '${roleLabel(l, m.role)}'
              '${m.suspended ? ' · ${l.suspended}' : ''}',
            ),
            value: !m.suspended,
            onChanged: m.uid == me
                ? null
                : (active) => community.setSuspended(m.uid, !active),
          ),
      ],
    );
  }
}

class _Feedback extends _LiveTab {
  const _Feedback();

  @override
  Widget buildLive(BuildContext context) {
    final l = AppLocalizations.of(context);
    final community = AppScope.of(context).community;
    final items = community.feedback;
    if (items.isEmpty) return EmptyNote(l.noFeedback);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final f in items)
          Card(
            child: ListTile(
              title: Text(f.body),
              subtitle: Text(
                '${feedbackKindLabel(l, f.kind)} · '
                '${community.nameOf(f.uid)} · ${formatWhen(context, f.at)}',
              ),
              trailing: IconButton(
                tooltip: l.done,
                icon: const Icon(Icons.done_rounded),
                onPressed: () => community.resolveFeedback(f),
              ),
            ),
          ),
      ],
    );
  }
}
