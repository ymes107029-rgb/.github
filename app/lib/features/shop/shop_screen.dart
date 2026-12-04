import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../game/game_controller.dart';
import '../game/game_l10n.dart';
import '../game/game_models.dart';
import '../game/game_widgets.dart';
import '../game/room_screen.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: ItemCategory.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.shopTitle),
          actions: [
            IconButton(
              key: const Key('openRoom'),
              tooltip: l.myRoom,
              icon: const Icon(Icons.cottage_rounded),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const RoomScreen()),
              ),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              for (final c in ItemCategory.values) Tab(text: l.categoryName(c)),
            ],
          ),
        ),
        body: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: BalanceBar(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                l.shopNotice,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final c in ItemCategory.values)
                    _ItemGrid(
                      items: shopCatalog.where((i) => i.category == c).toList(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemGrid extends StatelessWidget {
  const _ItemGrid({required this.items});

  final List<ShopItem> items;

  @override
  Widget build(BuildContext context) {
    final game = AppScope.of(context).game;
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => GridView(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisExtent: 190,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        children: [for (final i in items) _ItemCard(item: i, game: game)],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.game});

  final ShopItem item;
  final GameController game;

  Future<void> _buy(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l.buyConfirm(l.itemName(item), l.price(item))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            key: const Key('confirmBuy'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.buy),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final result = await game.buy(item);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result == BuyResult.bought
                ? l.purchased(l.itemName(item))
                : l.notEnough,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final owned = game.owns(item);
    final inUse = game.isEquipped(item);
    return Card(
      key: Key('item-${item.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Expanded(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: item.color.withValues(alpha: 0.25),
                child: Icon(item.icon, size: 40, color: item.color),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l.itemName(item),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!owned) ...[
                  Icon(
                    item.currency == Currency.coins
                        ? Icons.monetization_on_rounded
                        : Icons.diamond_rounded,
                    size: 16,
                    color: item.currency == Currency.coins
                        ? coinColor
                        : diamondColor,
                  ),
                  const SizedBox(width: 4),
                  Text('${item.price}'),
                ] else
                  Text(l.owned, style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: !owned
                  ? FilledButton(
                      key: Key('buy-${item.id}'),
                      onPressed: () => _buy(context),
                      child: Text(l.buy),
                    )
                  : OutlinedButton(
                      key: Key('equip-${item.id}'),
                      onPressed:
                          inUse && item.category != ItemCategory.roomDecor
                          ? null
                          : () => game.equip(item),
                      child: Text(
                        item.category == ItemCategory.roomDecor
                            ? (inUse ? l.removeDecor : l.place)
                            : (inUse ? l.equipped : l.equip),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
