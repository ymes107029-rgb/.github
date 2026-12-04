import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import 'game_controller.dart';
import 'game_models.dart';

const coinColor = Color(0xFFE8B84A);
const diamondColor = Color(0xFF6FB7E9);

/// Coins and diamonds, always live.
class BalanceBar extends StatelessWidget {
  const BalanceBar({super.key});

  @override
  Widget build(BuildContext context) {
    final game = AppScope.of(context).game;
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Row(
        children: [
          Expanded(
            child: _Balance(
              key: const Key('coinBalance'),
              icon: Icons.monetization_on_rounded,
              color: coinColor,
              label: l.coins,
              value: game.coins,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Balance(
              key: const Key('diamondBalance'),
              icon: Icons.diamond_rounded,
              color: diamondColor,
              label: l.diamonds,
              value: game.diamonds,
            ),
          ),
        ],
      ),
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon, color: color, size: 32),
      title: Text(label),
      subtitle: Text('$value', style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

/// Level badge with an XP bar.
class LevelCard extends StatelessWidget {
  const LevelCard({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final game = AppScope.of(context).game;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('levelCard'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    l.levelLabel(game.level),
                    key: const Key('levelText'),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.myProgress, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: game.xpIntoLevel / game.xpLevelSpan,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.xpProgress(game.xpIntoLevel, game.xpLevelSpan),
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          const Icon(
                            Icons.local_fire_department_rounded,
                            size: 16,
                            color: Color(0xFFF08A5D),
                          ),
                          Flexible(
                            child: Text(
                              l.streakDays(game.learningStreak),
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (onTap != null) const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The learner's pet, drawn from icons so it works without image assets.
class PetAvatar extends StatelessWidget {
  const PetAvatar({super.key, required this.game, this.size = 96});

  final GameController game;
  final double size;

  @override
  Widget build(BuildContext context) {
    final pet =
        game.equipped(ItemCategory.pet) ??
        shopCatalog.firstWhere((i) => i.id == 'pet-cat');
    final outfit = game.equipped(ItemCategory.petOutfit);
    final stage = game.petStage;
    final scale = switch (stage) {
      PetStage.egg => 0.7,
      PetStage.baby => 0.75,
      PetStage.teen => 0.88,
      PetStage.adult => 1.0,
    };
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircleAvatar(
            radius: size / 2,
            backgroundColor: pet.color.withValues(alpha: 0.25),
          ),
          Icon(
            stage == PetStage.egg ? Icons.egg_rounded : pet.icon,
            size: size * 0.6 * scale,
            color: stage == PetStage.egg ? const Color(0xFFD4A15E) : pet.color,
          ),
          if (outfit != null && stage != PetStage.egg)
            Positioned(
              top: size * 0.04,
              right: size * 0.08,
              child: Icon(outfit.icon, size: size * 0.28, color: outfit.color),
            ),
          if (game.petMood == PetMood.sleepy)
            Positioned(
              bottom: size * 0.08,
              right: size * 0.1,
              child: Icon(
                Icons.bedtime_rounded,
                size: size * 0.22,
                color: Colors.blueGrey,
              ),
            ),
        ],
      ),
    );
  }
}
