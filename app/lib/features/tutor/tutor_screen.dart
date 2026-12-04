import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';

/// AI tutor chat shell. Real answers arrive in Phase 4, through a
/// Cloud Functions proxy so that no AI API key ever ships in the app.
class TutorScreen extends StatefulWidget {
  const TutorScreen({super.key});

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _ChatMessage {
  const _ChatMessage(this.text, {required this.fromUser});
  final String text;
  final bool fromUser;
}

class _TutorScreenState extends State<TutorScreen> {
  final _input = TextEditingController();
  final _messages = <_ChatMessage>[];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _messages
        ..add(_ChatMessage(text, fromUser: true))
        ..add(_ChatMessage(l.tutorNotConnected, fromUser: false));
      _input.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final all = [_ChatMessage(l.tutorWelcome, fromUser: false), ..._messages];
    return Scaffold(
      appBar: AppBar(title: Text(l.navTutor)),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: all.length,
              itemBuilder: (context, i) {
                final m = all[i];
                return Align(
                  alignment: m.fromUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(maxWidth: 320),
                    decoration: BoxDecoration(
                      color: m.fromUser
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(m.text),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l.comingSoon,
                    onPressed: null,
                    icon: const Icon(Icons.photo_camera_rounded),
                  ),
                  IconButton(
                    tooltip: l.comingSoon,
                    onPressed: null,
                    icon: const Icon(Icons.mic_rounded),
                  ),
                  Expanded(
                    child: TextField(
                      key: const Key('tutorInput'),
                      controller: _input,
                      decoration: InputDecoration(hintText: l.tutorInputHint),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('tutorSend'),
                    tooltip: l.send,
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
