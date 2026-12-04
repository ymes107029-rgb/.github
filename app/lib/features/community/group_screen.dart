import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../courses/course_widgets.dart';
import '../learning/models.dart';
import 'community_controller.dart';
import 'community_models.dart';
import 'community_screen.dart' show PostCard;
import 'community_widgets.dart';
import 'compose_post_screen.dart';

/// A study group, or a teacher's class with homework and progress.
class GroupScreen extends StatelessWidget {
  const GroupScreen({super.key, required this.groupId});
  final String groupId;

  Future<void> _assign(
    BuildContext context,
    CommunityController community,
    StudyGroup g,
  ) async {
    final l = AppLocalizations.of(context);
    final courses = AppScope.of(context).learning.courses.all;
    await showDialog<void>(
      context: context,
      builder: (context) => ListenableBuilder(
        listenable: community,
        builder: (context, _) => AlertDialog(
          title: Text(l.assignHomework),
          content: SizedBox(
            width: 360,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final c in courses)
                  CheckboxListTile(
                    key: Key('assign-${c.id}'),
                    value: g.assignments.contains(c.id),
                    title: Text(c.title),
                    onChanged: (_) => community.toggleAssignment(g, c.id),
                  ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              key: const Key('assignDone'),
              onPressed: () => Navigator.pop(context),
              child: Text(l.done),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final community = scope.community;
    return ListenableBuilder(
      listenable: Listenable.merge([community, scope.learning]),
      builder: (context, _) {
        final g = community.group(groupId);
        final me = community.me;
        if (g == null || me == null || !g.members.contains(me.uid)) {
          return Scaffold(appBar: AppBar(), body: EmptyNote(l.noGroups));
        }
        final owner = g.ownerUid == me.uid;
        final homework = [
          for (final id in g.assignments) ?scope.learning.courses.byId(id),
        ];
        final posts = community.groupPosts(g.id);
        return Scaffold(
          appBar: AppBar(
            title: Text(g.name),
            actions: [
              IconButton(
                key: const Key('leaveGroup'),
                tooltip: owner ? l.deleteGroup : l.leaveGroup,
                icon: Icon(
                  owner ? Icons.delete_outline_rounded : Icons.logout_rounded,
                ),
                onPressed: () async {
                  await community.leaveGroup(g);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            key: const Key('newGroupPost'),
            tooltip: l.newPost,
            child: const Icon(Icons.edit_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ComposePostScreen(groupId: g.id),
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              if (owner)
                CodeCard(
                  title: l.groupCode,
                  code: g.code,
                  hint: l.groupCodeHint,
                ),
              Text(
                l.memberCount(g.members.length),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(l.homework, style: theme.textTheme.titleMedium),
                  ),
                  if (owner)
                    TextButton.icon(
                      key: const Key('assignHomework'),
                      icon: const Icon(Icons.assignment_add),
                      label: Text(l.assignHomework),
                      onPressed: () => _assign(context, community, g),
                    ),
                ],
              ),
              if (homework.isEmpty) EmptyNote(l.noHomework),
              for (final c in homework)
                Card(
                  child: owner
                      ? _HomeworkProgress(group: g, course: c)
                      : ListTile(
                          leading: Icon(c.domain.icon, color: c.domain.color),
                          title: Text(c.title),
                          subtitle: Text(
                            l.courseProgress(
                              scope.learning.lessonsDone(c),
                              c.lessons.length,
                            ),
                          ),
                          trailing:
                              scope.learning.lessonsDone(c) == c.lessons.length
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: theme.colorScheme.primary,
                                )
                              : const Icon(Icons.chevron_right_rounded),
                          onTap: () => openCourse(context, c),
                        ),
                ),
              const SizedBox(height: 16),
              Text(l.groupDiscussion, style: theme.textTheme.titleMedium),
              if (posts.isEmpty) EmptyNote(l.noPosts),
              for (final p in posts) PostCard(post: p),
            ],
          ),
        );
      },
    );
  }
}

/// For the teacher: how far each member got in one assigned course.
class _HomeworkProgress extends StatelessWidget {
  const _HomeworkProgress({required this.group, required this.course});
  final StudyGroup group;
  final Course course;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final community = AppScope.of(context).community;
    return ExpansionTile(
      key: Key('progress-${course.id}'),
      leading: Icon(course.domain.icon, color: course.domain.color),
      title: Text(course.title),
      subtitle: Text(l.tapForProgress),
      children: [
        FutureBuilder(
          future: community.assignmentProgress(group, course),
          builder: (context, snap) {
            final data = snap.data;
            if (data == null) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: LinearProgressIndicator(),
              );
            }
            if (data.isEmpty) return EmptyNote(l.noStudentsYet);
            final finished = data.values
                .where((n) => n == course.lessons.length)
                .length;
            return Column(
              children: [
                ListTile(
                  dense: true,
                  title: Text(l.classCompletion(finished, data.length)),
                ),
                for (final e in data.entries)
                  ListTile(
                    dense: true,
                    title: Text(community.nameOf(e.key)),
                    trailing: Text(
                      l.courseProgress(e.value, course.lessons.length),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
