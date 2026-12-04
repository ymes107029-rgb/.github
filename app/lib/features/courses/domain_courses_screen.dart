import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import 'course_widgets.dart';
import 'learning_domain.dart';

class DomainCoursesScreen extends StatelessWidget {
  const DomainCoursesScreen({super.key, required this.domain});

  final LearningDomain domain;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final courses = AppScope.of(context).learning.courses.byDomain(domain);
    return Scaffold(
      appBar: AppBar(title: Text(domain.label(l))),
      body: courses.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(domain.icon, size: 56, color: domain.color),
                    const SizedBox(height: 16),
                    Text(l.noCoursesYet, textAlign: TextAlign.center),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: courses.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => i < courses.length
                  ? CourseCard(course: courses[i])
                  : Text(
                      l.contentLanguageNote,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
            ),
    );
  }
}
