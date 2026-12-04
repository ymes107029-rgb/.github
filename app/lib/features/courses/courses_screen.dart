import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import 'learning_domain.dart';

class CoursesScreen extends StatelessWidget {
  const CoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.coursesTitle)),
      body: GridView(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          mainAxisExtent: 128,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        children: [
          for (final d in LearningDomain.values)
            Card(
              color: d.color.withValues(alpha: 0.28),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${d.label(l)} · ${l.comingSoon}')),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(d.icon, size: 32),
                      Text(
                        d.label(l),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
