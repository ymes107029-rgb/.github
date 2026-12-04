import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../community/community_widgets.dart' show EmptyNote;
import 'course_editor_screen.dart';
import 'studio_controller.dart';

String statusLabel(AppLocalizations l, DraftStatus s) => switch (s) {
  DraftStatus.draft => l.statusDraft,
  DraftStatus.pending => l.statusPending,
  DraftStatus.published => l.statusPublished,
  DraftStatus.rejected => l.statusRejected,
};

/// Teacher studio (plan 6.3): write courses and send them for review.
class StudioScreen extends StatelessWidget {
  const StudioScreen({super.key});

  void _open(BuildContext context, CourseDraft d) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => CourseEditorScreen(id: d.id)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final studio = AppScope.of(context).studio;
    return Scaffold(
      appBar: AppBar(title: Text(l.teacherStudio)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('newCourse'),
        icon: const Icon(Icons.add_rounded),
        label: Text(l.newCourse),
        onPressed: () async {
          final d = await studio.create();
          if (d != null && context.mounted) _open(context, d);
        },
      ),
      body: ListenableBuilder(
        listenable: studio,
        builder: (context, _) {
          final drafts = studio.mine;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Text(l.studioHint, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              if (drafts.isEmpty) EmptyNote(l.noCourses),
              for (final d in drafts)
                Card(
                  child: ListTile(
                    key: Key('draft-${d.id}'),
                    leading: Icon(d.domain.icon, color: d.domain.color),
                    title: Text(d.title.isEmpty ? l.untitled : d.title),
                    subtitle: Text(
                      '${statusLabel(l, d.status)} · '
                      '${l.lessonCount(d.lessons.length)} · '
                      '${l.questionCount(d.quiz.length)}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _open(context, d),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
