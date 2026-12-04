import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import 'game_controller.dart';
import 'game_l10n.dart';
import 'game_models.dart';
import 'game_widgets.dart';

/// Personal room and pet home (plan section 5.4).
class RoomScreen extends StatelessWidget {
  const RoomScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final game = AppScope.of(context).game;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.myRoom)),
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          final pet = game.equipped(ItemCategory.pet);
          final name = pet == null ? '' : l.itemName(pet);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                height: 260,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      theme.colorScheme.secondaryContainer.withValues(
                        alpha: 0.6,
                      ),
                      theme.colorScheme.tertiaryContainer.withValues(
                        alpha: 0.8,
                      ),
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    for (final (i, d) in game.placedDecor.indexed)
                      Positioned(
                        left: 16 + (i % 2) * 220.0,
                        top: 16 + (i ~/ 2) * 100.0,
                        child: Icon(d.icon, size: 56, color: d.color),
                      ),
                    Align(
                      alignment: const Alignment(0, 0.6),
                      child: PetAvatar(game: game, size: 120),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$name · ${l.petStageName(game.petStage)} · ${l.affection(game.petAffection)}',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(switch (game.petMood) {
                        PetMood.happy => l.petMoodHappy(name),
                        PetMood.ok => l.petMoodOk(name),
                        PetMood.sleepy => l.petMoodSleepy(name),
                      }),
                      const SizedBox(height: 4),
                      Text(l.petGrowthHint, style: theme.textTheme.bodySmall),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        key: const Key('feedPet'),
                        icon: const Icon(Icons.cookie_rounded),
                        onPressed:
                            game.fedToday || game.coins < Rewards.petSnackPrice
                            ? null
                            : game.feedPet,
                        label: Text(
                          game.fedToday
                              ? l.fedToday
                              : l.feedPet(Rewards.petSnackPrice),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(l.catRoomDecor, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (game.ownedDecor.isEmpty)
                Text(l.noDecor)
              else
                for (final d in game.ownedDecor)
                  ListTile(
                    leading: Icon(d.icon, color: d.color),
                    title: Text(l.itemName(d)),
                    trailing: TextButton(
                      key: Key('place-${d.id}'),
                      onPressed: () => game.equip(d),
                      child: Text(game.isEquipped(d) ? l.removeDecor : l.place),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
