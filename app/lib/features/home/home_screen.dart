import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../community/community_screen.dart';
import '../courses/course_widgets.dart';
import '../game/game_widgets.dart';
import '../game/growth_screen.dart';
import '../notifications/inbox_screen.dart';
import '../quiz/quiz_screen.dart';

/// Home tab (plan section 7.2).
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.displayName,
    required this.onOpenTutor,
  });

  final String displayName;
  final VoidCallback onOpenTutor;

  void _push(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final learning = scope.learning;
    final game = scope.game;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([learning, game]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.greeting(displayName),
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  const InboxButton(),
                ],
              ),
              const SizedBox(height: 16),
              LevelCard(onTap: () => _push(context, const GrowthScreen())),
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.today_rounded,
                title: l.dailyLearning,
                trailing: game.dailyDone
                    ? Icon(
                        Icons.check_circle_rounded,
                        color: theme.colorScheme.primary,
                      )
                    : null,
                child: Text(
                  '${l.dailyChallengeDesc}  '
                  '${l.progressCount((game.todayLessons >= 1 ? 1 : 0) + (game.todayQuizzes >= 1 ? 1 : 0), 2)}',
                ),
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
                  onTap: onOpenTutor,
                ),
              ),
              const SizedBox(height: 12),
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  key: const Key('communityEntry'),
                  leading: const Icon(Icons.forum_rounded, size: 32),
                  title: Text(l.community),
                  subtitle: Text(l.communityEntryDesc),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _push(context, const CommunityScreen()),
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.event_available_rounded,
                title: l.dailyCheckIn,
                trailing: FilledButton.tonal(
                  key: const Key('checkInButton'),
                  onPressed: game.checkedInToday ? null : game.checkIn,
                  child: Text(
                    game.checkedInToday ? l.checkInDone : l.checkInAction,
                  ),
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
                child: Column(
                  children: [
                    for (final c in learning.courses.all.take(3))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.edit_note_rounded,
                          color: c.domain.color,
                        ),
                        title: Text(c.title),
                        subtitle: Text('${l.quiz} · ${c.quiz.length}'),
                        onTap: () => _push(context, QuizScreen(course: c)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                icon: Icons.leaderboard_rounded,
                title: l.leaderboard,
                child: Text(l.leaderboardOffline),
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
