import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../courses/learning_domain.dart';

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
    return Scaffold(
      body: SafeArea(
        child: ListView(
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
              child: const LinearProgressIndicator(value: 0),
            ),
            const SizedBox(height: 12),
            _SectionCard(
              icon: Icons.recommend_rounded,
              title: l.recommendedCourses,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in LearningDomain.values.take(4))
                    Chip(
                      avatar: Icon(d.icon, size: 18),
                      label: Text(d.label(l)),
                      backgroundColor: d.color.withValues(alpha: 0.28),
                      side: BorderSide.none,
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
