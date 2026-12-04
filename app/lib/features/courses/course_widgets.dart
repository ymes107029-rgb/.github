import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../learning/models.dart';
import 'course_detail_screen.dart';

String levelLabel(CourseLevel level, AppLocalizations l) => switch (level) {
  CourseLevel.elementary => l.levelElementary,
  CourseLevel.junior => l.levelJunior,
  CourseLevel.senior => l.levelSenior,
  CourseLevel.adult => l.levelAdult,
};

void openCourse(BuildContext context, Course course) => Navigator.of(context)
    .push(
      MaterialPageRoute<void>(
        builder: (_) => CourseDetailScreen(course: course),
      ),
    );

class CourseCard extends StatelessWidget {
  const CourseCard({super.key, required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final learning = AppScope.of(context).learning;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: learning,
      builder: (context, _) {
        final done = learning.lessonsDone(course);
        final total = course.lessons.length;
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('course-${course.id}'),
            onTap: () => openCourse(context, course),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: course.domain.color.withValues(
                      alpha: 0.35,
                    ),
                    foregroundColor: theme.colorScheme.onSurface,
                    child: Icon(course.domain.icon),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(course.title, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          '${levelLabel(course.level, l)} · '
                          '${l.lessonCount(total)} · ${l.minutes(course.minutes)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: total == 0 ? 0 : done / total,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                  ),
                  if (done == total && total > 0) ...[
                    const SizedBox(width: 12),
                    Icon(
                      Icons.check_circle_rounded,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Renders lesson text: blank-line separated paragraphs, "## " headings.
class LessonBody extends StatelessWidget {
  const LessonBody(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final children = <Widget>[];
    for (final block in text.split(RegExp(r'\n\s*\n'))) {
      for (final (i, line) in block.split('\n').indexed) {
        if (line.startsWith('## ')) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Text(
                line.substring(3),
                style: theme.textTheme.titleMedium,
              ),
            ),
          );
        } else {
          children.add(
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 8 : 2),
              child: Text(
                line,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
              ),
            ),
          );
        }
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
