import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Balances come from a backend-validated wallet in Phase 5.
    return Scaffold(
      appBar: AppBar(title: Text(l.shopTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _Balance(
                  icon: Icons.monetization_on_rounded,
                  label: l.coins,
                  color: const Color(0xFFE8B84A),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Balance(
                  icon: Icons.diamond_rounded,
                  label: l.diamonds,
                  color: const Color(0xFF6FB7E9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l.shopNotice, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 24),
          Center(child: Text(l.comingSoon, style: theme.textTheme.titleMedium)),
        ],
      ),
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: color, size: 32),
        title: Text(label),
        subtitle: const Text('0'),
      ),
    );
  }
}
