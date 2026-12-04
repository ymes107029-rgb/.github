import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../courses/course_widgets.dart';

/// Home tab (plan section 7.2). Data is placeholder until Phase 3.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.displayName,
    required this.onOpenTutor,
  });

  final String displayName;
  final VoidCallback onOpenTutor;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Check-in will be validated by a trusted backend in Phase 5.
  bool _checkedIn = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final learning = AppScope.of(context).learning;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: learning,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                l.greeting(widget.displayName),
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              _SectionCard(
                icon: Icons.today_rounded,
                title: l.dailyLearning,
                child: Text(l.dailyLearningDesc),
              ),
              const SizedBox(height: 12),
              Card(
                color: theme.colorScheme.primaryContainer,
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  key: const Key('tutorEntry'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: const Icon(Icons.psychology_rounded, size: 36),
                  title: Text(l.aiTutorEntry),
                  subtitle: Text(l.aiTutorEntryDesc),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: widget.onOpenTutor,
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.event_available_rounded,
                title: l.dailyCheckIn,
                trailing: FilledButton.tonal(
                  key: const Key('checkInButton'),
                  onPressed: _checkedIn
                      ? null
                      : () => setState(() => _checkedIn = true),
                  child: Text(_checkedIn ? l.checkInDone : l.checkInAction),
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.trending_up_rounded,
                title: l.learningProgress,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                      value: learning.totalLessons == 0
                          ? 0
                          : learning.totalLessonsDone / learning.totalLessons,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.progressSummary(
                        learning.totalLessonsDone,
                        learning.totalLessons,
                      ),
                      key: const Key('progressSummary'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.recommend_rounded,
                title: l.recommendedCourses,
                child: Column(
                  children: [
                    for (final c in learning.recommended.take(3))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(c.domain.icon, color: c.domain.color),
                        title: Text(c.title),
                        subtitle: Text(
                          l.courseProgress(
                            learning.lessonsDone(c),
                            c.lessons.length,
                          ),
                        ),
                        onTap: () => openCourse(context, c),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.quiz_rounded,
                title: l.popularQuizzes,
                child: Text(l.comingSoon),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.leaderboard_rounded,
                title: l.leaderboard,
                child: Text(l.comingSoon),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                ?trailing,
              ],
            ),
            if (child != null) ...[const SizedBox(height: 12), child!],
          ],
        ),
      ),
    );
  }
}
