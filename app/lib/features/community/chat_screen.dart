import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import 'community_widgets.dart';

/// Private chat between friends. Long-press a message to report it.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.uid});
  final String uid;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final r = await AppScope.of(context).community
        .sendMessage(widget.uid, _text.text);
    if (!mounted) return;
    if (r == null) {
      _text.clear();
    } else {
      showOutcome(context, r);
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
        final me = community.me!.uid;
        final messages = community.conversation(widget.uid);
        final refusal = community.canChatWith(widget.uid);
        return Scaffold(
          appBar: AppBar(
            title: Text(community.nameOf(widget.uid)),
            actions: [
              PopupMenuButton<int>(
                onSelected: (v) async {
                  if (v == 0) {
                    await community.removeFriend(widget.uid);
                  } else {
                    await community.block(widget.uid);
                  }
                  if (context.mounted) Navigator.pop(context);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 0, child: Text(l.removeFriend)),
                  PopupMenuItem(
                    key: const Key('blockFriend'),
                    value: 1,
                    child: Text(l.blockMember(community.nameOf(widget.uid))),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(l.chatSafety, style: theme.textTheme.bodySmall),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final m in messages)
                      Align(
                        alignment: m.from == me
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: m.from == me
                              ? null
                              : () => showReportDialog(
                                  context,
                                  targetUid: m.from,
                                  excerpt: m.body,
                                  message: m,
                                ),
                          child: Container(
                            key: Key('msg-${m.id}'),
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            constraints: const BoxConstraints(maxWidth: 300),
                            decoration: BoxDecoration(
                              color: m.from == me
                                  ? theme.colorScheme.primaryContainer
                                  : theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(m.body),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (refusal != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    refusalText(l, refusal),
                    key: const Key('chatUnavailable'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                )
              else
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('chatField'),
                            controller: _text,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 500,
                            decoration: InputDecoration(
                              hintText: l.typeMessage,
                              counterText: '',
                            ),
                          ),
                        ),
                        IconButton.filled(
                          key: const Key('chatSend'),
                          tooltip: l.send,
                          icon: const Icon(Icons.send_rounded),
                          onPressed: _send,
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
