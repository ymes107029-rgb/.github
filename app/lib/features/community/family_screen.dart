import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import 'community_controller.dart';
import 'community_models.dart';
import 'community_widgets.dart';

/// Parent and child accounts (plan 6.2).
///
/// A parent links a child with the child's member code; the child must
/// approve. Parents then see progress and can turn private chat off.
class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final community = AppScope.of(context).community;
    return Scaffold(
      appBar: AppBar(title: Text(l.family)),
      body: ListenableBuilder(
        listenable: community,
        builder: (context, _) {
          final me = community.me!;
          final parents = community.myParents;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (me.isParent) ...[
                Text(l.familyParentHint, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  key: const Key('linkChild'),
                  icon: const Icon(Icons.family_restroom_rounded),
                  label: Text(l.linkChild),
                  onPressed: () async {
                    final code = await askForCode(context, l.linkChild);
                    if (code == null || !context.mounted) return;
                    final r = await community.requestChildLink(code);
                    if (context.mounted) {
                      showOutcome(context, r, ok: l.linkRequested);
                    }
                  },
                ),
                const SizedBox(height: 8),
                if (community.myChildren.isEmpty) EmptyNote(l.noChildren),
                for (final link in community.myChildren)
                  _ChildCard(community: community, link: link),
              ] else ...[
                CodeCard(
                  title: l.myMemberCode,
                  code: community.myCode,
                  hint: l.familyChildHint,
                ),
                const SizedBox(height: 16),
                if (parents.isEmpty) EmptyNote(l.noParents),
                for (final link in parents)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.family_restroom_rounded),
                      title: Text(community.nameOf(link.parentUid)),
                      subtitle: Text(
                        link.approved ? l.linkedParent : l.parentWantsLink,
                      ),
                      trailing: link.approved
                          ? TextButton(
                              onPressed: () => community.unlinkFamily(link),
                              child: Text(l.unlink),
                            )
                          : Wrap(
                              children: [
                                IconButton(
                                  key: const Key('declineParent'),
                                  tooltip: l.decline,
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () => community.answerParent(
                                    link,
                                    approve: false,
                                  ),
                                ),
                                IconButton.filledTonal(
                                  key: const Key('approveParent'),
                                  tooltip: l.accept,
                                  icon: const Icon(Icons.check_rounded),
                                  onPressed: () => community.answerParent(
                                    link,
                                    approve: true,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.community, required this.link});
  final CommunityController community;
  final FamilyLink link;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = community.nameOf(link.childUid);
    return Card(
      key: Key('child-${link.childUid}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(child: Text(name.characters.first)),
                const SizedBox(width: 12),
                Expanded(child: Text(name, style: theme.textTheme.titleMedium)),
                TextButton(
                  onPressed: () => community.unlinkFamily(link),
                  child: Text(link.approved ? l.unlink : l.cancel),
                ),
              ],
            ),
            if (!link.approved)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l.waitingForChild),
              )
            else ...[
              FutureBuilder(
                // Re-read whenever the community state changes.
                key: ValueKey(Object.hash(link, community.state.posts.length)),
                future: community.childSummary(link),
                builder: (context, snap) {
                  final s = snap.data;
                  if (s == null) return const LinearProgressIndicator();
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      l.childSummary(
                        s.lessonsDone,
                        s.quizzes,
                        s.average == null ? '–' : '${s.average}%',
                        s.mistakes,
                      ),
                      key: const Key('childSummary'),
                    ),
                  );
                },
              ),
              SwitchListTile(
                key: const Key('childChat'),
                contentPadding: EdgeInsets.zero,
                title: Text(l.allowChat),
                subtitle: Text(l.allowChatHint),
                value: link.chatAllowed,
                onChanged: (v) => community.setChildChat(link, v),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
