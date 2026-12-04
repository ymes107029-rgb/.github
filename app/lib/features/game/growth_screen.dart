import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import 'game_l10n.dart';
import 'game_models.dart';
import 'game_widgets.dart';

/// Level, streaks, daily / weekly challenges and achievements.
class GrowthScreen extends StatelessWidget {
  const GrowthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final game = AppScope.of(context).game;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.myProgress)),
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const LevelCard(),
            const SizedBox(height: 12),
            _ChallengeCard(
              key: const Key('dailyChallenge'),
              icon: Icons.today_rounded,
              title: l.dailyChallenge,
              desc: l.dailyChallengeDesc,
              progress:
                  ((game.todayLessons >= 1 ? 1 : 0) +
                      (game.todayQuizzes >= 1 ? 1 : 0)) /
                  2,
              reward:
                  '${l.rewardXp(Rewards.dailyChallengeXp)} · '
                  '${l.rewardCoins(Rewards.dailyChallengeCoins)}',
              done: game.dailyDone,
              claimed: game.dailyClaimed,
              onClaim: game.claimDaily,
            ),
            const SizedBox(height: 12),
            _ChallengeCard(
              key: const Key('weeklyChallenge'),
              icon: Icons.date_range_rounded,
              title: l.weeklyChallenge,
              desc:
                  '${l.weeklyChallengeDesc}  '
                  '${l.progressCount(game.weekLessons.clamp(0, Rewards.weeklyLessonGoal), Rewards.weeklyLessonGoal)}',
              progress: (game.weekLessons / Rewards.weeklyLessonGoal).clamp(
                0,
                1,
              ),
              reward: l.rewardDiamonds(Rewards.weeklyChallengeDiamonds),
              done: game.weeklyDone,
              claimed: game.weeklyClaimed,
              onClaim: game.claimWeekly,
            ),
            const SizedBox(height: 20),
            Text(
              '${l.achievements}  ${game.achievements.length}/${Achievement.values.length}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 140,
                mainAxisExtent: 150,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              children: [
                for (final a in Achievement.values)
                  _AchievementTile(
                    achievement: a,
                    unlocked: game.achievements.contains(a),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.desc,
    required this.progress,
    required this.reward,
    required this.done,
    required this.claimed,
    required this.onClaim,
  });

  final IconData icon;
  final String title, desc, reward;
  final double progress;
  final bool done, claimed;
  final Future<bool> Function() onClaim;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                FilledButton.tonal(
                  key: const Key('claimButton'),
                  onPressed: done && !claimed ? onClaim : null,
                  child: Text(claimed ? l.claimed : l.claim),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(desc),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 6),
            Text(reward, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.achievement, required this.unlocked});

  final Achievement achievement;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = unlocked
        ? theme.colorScheme.primary
        : theme.colorScheme.outlineVariant;
    return Card(
      key: Key('ach-${achievement.name}'),
      color: unlocked ? theme.colorScheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              unlocked ? achievement.icon : Icons.lock_rounded,
              size: 36,
              color: color,
            ),
            const SizedBox(height: 6),
            Text(
              l.achievementName(achievement),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 2),
            Text(
              l.achievementDesc(achievement),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 2),
            Text(
              unlocked ? '✓' : l.rewardDiamonds(achievement.diamonds),
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
