import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../tutor/tutor_screen.dart';

class MistakesScreen extends StatelessWidget {
  const MistakesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final learning = AppScope.of(context).learning;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.mistakeBook)),
      body: ListenableBuilder(
        listenable: learning,
        builder: (context, _) {
          final items = learning.mistakes;
          if (items.isEmpty) {
            return Center(
              child: Text(l.mistakeBookEmpty, key: const Key('mistakesEmpty')),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final m = items[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.course.title, style: theme.textTheme.labelMedium),
                      const SizedBox(height: 4),
                      Text(
                        m.question.prompt,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('${l.correctAnswer}：${m.question.displayAnswer}'),
                      if (m.question.explanation case final e?) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${l.explanation}：$e',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      OverflowBar(
                        alignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            key: Key('askAi-${m.course.id}-${m.question.id}'),
                            icon: const Icon(Icons.psychology_rounded),
                            label: Text(l.askAiAboutThis),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TutorScreen(
                                  initialQuestion: l.askAiPrompt(
                                    m.question.prompt,
                                    m.question.displayAnswer,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          TextButton.icon(
                            key: Key(
                              'mastered-${m.course.id}-${m.question.id}',
                            ),
                            icon: const Icon(Icons.done_rounded),
                            label: Text(l.mastered),
                            onPressed: () => learning.markMastered(m),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
