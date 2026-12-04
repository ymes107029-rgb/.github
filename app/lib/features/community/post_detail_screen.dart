import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import 'community_models.dart';
import 'community_widgets.dart';

enum _PostAction { report, block, delete }

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key, required this.postId});
  final String postId;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _reply = TextEditingController();

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _send(Post post) async {
    final r = await AppScope.of(context).community.reply(post, _reply.text);
    if (!mounted) return;
    if (r == null) {
      _reply.clear();
    } else {
      showOutcome(context, r);
    }
  }

  Future<void> _act(Post post, _PostAction a) async {
    final l = AppLocalizations.of(context);
    final community = AppScope.of(context).community;
    switch (a) {
      case _PostAction.report:
        await showReportDialog(
          context,
          targetUid: post.authorUid,
          excerpt: '${post.title}\n${post.body}',
          post: post,
        );
      case _PostAction.block:
        await community.block(post.authorUid);
        if (mounted) {
          showOutcome(context, null, ok: l.blockedNotice);
          Navigator.pop(context);
        }
      case _PostAction.delete:
        await community.deletePost(post);
        if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final community = AppScope.of(context).community;
    return ListenableBuilder(
      listenable: community,
      builder: (context, _) {
        final post = community.post(widget.postId);
        if (post == null ||
            post.hidden ||
            community.isBlocked(post.authorUid)) {
          return Scaffold(appBar: AppBar(), body: EmptyNote(l.postUnavailable));
        }
        final me = community.me!;
        final mine = post.authorUid == me.uid;
        final replies = community.visibleReplies(post);
        return Scaffold(
          appBar: AppBar(
            actions: [
              PopupMenuButton<_PostAction>(
                key: const Key('postMenu'),
                onSelected: (a) => _act(post, a),
                itemBuilder: (_) => [
                  if (!mine) ...[
                    PopupMenuItem(
                      key: const Key('reportPost'),
                      value: _PostAction.report,
                      child: Text(l.report),
                    ),
                    PopupMenuItem(
                      key: const Key('blockAuthor'),
                      value: _PostAction.block,
                      child: Text(l.blockMember(post.authorName)),
                    ),
                  ],
                  if (mine || me.isAdmin)
                    PopupMenuItem(
                      key: const Key('deletePost'),
                      value: _PostAction.delete,
                      child: Text(l.delete),
                    ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(post.title, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(
                      '${post.authorName} · ${formatWhen(context, post.at)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    SelectableText(post.body, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilterChip(
                        key: const Key('likeButton'),
                        avatar: const Icon(Icons.favorite_rounded, size: 18),
                        label: Text('${post.likes.length}'),
                        showCheckmark: false,
                        selected: post.likes.contains(me.uid),
                        onSelected: (_) => community.toggleLike(post),
                      ),
                    ),
                    const Divider(height: 32),
                    Text(
                      l.repliesCount(replies.length),
                      style: theme.textTheme.titleSmall,
                    ),
                    for (final r in replies)
                      ListTile(
                        key: Key('reply-${r.id}'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(r.body),
                        subtitle: Text(
                          '${r.authorName} · ${formatWhen(context, r.at)}',
                        ),
                        trailing: r.authorUid == me.uid
                            ? null
                            : IconButton(
                                tooltip: l.report,
                                icon: const Icon(Icons.flag_outlined),
                                onPressed: () => showReportDialog(
                                  context,
                                  targetUid: r.authorUid,
                                  excerpt: r.body,
                                  post: post,
                                  reply: r,
                                ),
                              ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('replyField'),
                          controller: _reply,
                          minLines: 1,
                          maxLines: 4,
                          decoration: InputDecoration(hintText: l.writeReply),
                        ),
                      ),
                      IconButton.filled(
                        key: const Key('replySend'),
                        tooltip: l.send,
                        icon: const Icon(Icons.send_rounded),
                        onPressed: () => _send(post),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
