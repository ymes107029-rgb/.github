import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';

class QuizHistoryScreen extends StatelessWidget {
  const QuizHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final learning = AppScope.of(context).learning;
    final locale = Localizations.localeOf(context).toString();
    final attempts = learning.attempts;
    return Scaffold(
      appBar: AppBar(title: Text(l.quizHistory)),
      body: attempts.isEmpty
          ? Center(child: Text(l.quizHistoryEmpty))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: attempts.length,
              itemBuilder: (context, i) {
                final a = attempts[i];
                final title =
                    learning.courses.byId(a.courseId)?.title ?? a.courseId;
                return ListTile(
                  leading: CircleAvatar(
                    child: Text('${(a.correct * 100 / a.total).round()}'),
                  ),
                  title: Text(title),
                  subtitle: Text(
                    '${l.scoreLabel(a.correct, a.total)} · '
                    '${DateFormat.yMMMd(locale).add_Hm().format(a.at)}',
                  ),
                );
              },
            ),
    );
  }
}
