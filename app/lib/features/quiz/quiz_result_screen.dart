import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../learning/models.dart';
import 'quiz_screen.dart';

class QuizResultScreen extends StatelessWidget {
  const QuizResultScreen({
    super.key,
    required this.course,
    required this.results,
  });

  final Course course;
  final Map<String, bool> results;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final correct = results.values.where((ok) => ok).length;
    final wrong = course.quiz.where((q) => results[q.id] == false).toList();
    return Scaffold(
      appBar: AppBar(title: Text(l.quizResult)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(
            correct == results.length
                ? Icons.emoji_events_rounded
                : Icons.auto_graph_rounded,
            size: 72,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            l.scoreLabel(correct, results.length),
            key: const Key('scoreText'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 24),
          if (wrong.isNotEmpty) ...[
            Text(l.mistakeBook, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final q in wrong)
              Card(
                child: ListTile(
                  title: Text(q.prompt),
                  subtitle: Text('${l.correctAnswer}：${q.displayAnswer}'),
                ),
              ),
            const SizedBox(height: 16),
          ],
          FilledButton(
            key: const Key('backToCourse'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l.backToCourse),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => QuizScreen(course: course),
              ),
            ),
            child: Text(l.retry),
          ),
        ],
      ),
    );
  }
}
