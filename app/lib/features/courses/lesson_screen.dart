import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../learning/models.dart';
import 'course_widgets.dart';

class LessonScreen extends StatelessWidget {
  const LessonScreen({super.key, required this.course, required this.index});

  final Course course;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final learning = AppScope.of(context).learning;
    final lesson = course.lessons[index];
    final hasNext = index + 1 < course.lessons.length;
    return Scaffold(
      appBar: AppBar(title: Text(course.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(lesson.title, style: Theme.of(context).textTheme.headlineSmall),
          LessonBody(lesson.body),
          const SizedBox(height: 32),
          FilledButton(
            key: const Key('completeLesson'),
            onPressed: () async {
              await learning.completeLesson(course, lesson);
              if (!context.mounted) return;
              if (hasNext) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        LessonScreen(course: course, index: index + 1),
                  ),
                );
              } else {
                Navigator.of(context).pop();
              }
            },
            child: Text(
              hasNext ? '${l.markComplete} · ${l.nextLesson}' : l.markComplete,
            ),
          ),
        ],
      ),
    );
  }
}
