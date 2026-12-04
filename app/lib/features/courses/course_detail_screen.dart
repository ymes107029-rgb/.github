import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../learning/models.dart';
import '../quiz/quiz_screen.dart';
import 'course_widgets.dart';
import 'lesson_screen.dart';

class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({super.key, required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final learning = AppScope.of(context).learning;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(course.title)),
      body: ListenableBuilder(
        listenable: learning,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(course.summary, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                Chip(label: Text(course.domain.label(l))),
                Chip(label: Text(levelLabel(course.level, l))),
                Chip(label: Text(l.minutes(course.minutes))),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${l.lessons} · ${l.courseProgress(learning.lessonsDone(course), course.lessons.length)}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final (i, lesson) in course.lessons.indexed)
                    ListTile(
                      key: Key('lesson-${lesson.id}'),
                      leading: learning.isLessonDone(course, lesson)
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: theme.colorScheme.primary,
                            )
                          : CircleAvatar(radius: 12, child: Text('${i + 1}')),
                      title: Text(lesson.title),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              LessonScreen(course: course, index: i),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('startQuiz'),
              icon: const Icon(Icons.quiz_rounded),
              label: Text('${l.startQuiz}（${course.quiz.length}）'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => QuizScreen(course: course),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
