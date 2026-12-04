import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../courses/lesson_screen.dart';
import '../game/game_controller.dart';
import '../game/game_models.dart';
import 'tutor_service.dart';

/// AI tutor chat: text and photo questions (plan section 2.2).
class TutorScreen extends StatefulWidget {
  const TutorScreen({super.key, this.initialQuestion});

  /// Sent automatically when the screen opens, e.g. from the mistake book.
  final String? initialQuestion;

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _ChatItem {
  _ChatItem.user(this.text, {this.image}) : fromUser = true, outcome = null;
  _ChatItem.tutor(TutorOutcome this.outcome)
    : fromUser = false,
      text = null,
      image = null;

  final bool fromUser;
  final String? text;
  final TutorImage? image;
  final TutorOutcome? outcome;
}

class _TutorScreenState extends State<TutorScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _items = <_ChatItem>[];
  TutorImage? _pending;
  bool _busy = false;
  int? _remaining;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuestion case final q?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(q));
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The conversation as the tutor should see it: replies only.
  List<TutorTurn> _history(AppLocalizations l) => [
    for (final i in _items)
      if (i.fromUser)
        TutorTurn(fromUser: true, text: i.text!)
      else if (i.outcome case TutorReply(:final text))
        TutorTurn(fromUser: false, text: text),
  ];

  Future<void> _send([String? preset]) async {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final locale = Localizations.localeOf(context);
    var text = (preset ?? _input.text).trim();
    final image = _pending;
    if (text.isEmpty && image != null) text = l.photoQuestionDefault;
    if (text.isEmpty || _busy) return;
    setState(() {
      _items.add(_ChatItem.user(text, image: image));
      _input.clear();
      _pending = null;
      _busy = true;
    });
    _scrollToEnd();
    final outcome = await scope.tutor.ask(
      turns: _history(l),
      stage: scope.settings.learnerStage,
      locale: locale,
      image: image,
    );
    if (!mounted) return;
    setState(() {
      _items.add(_ChatItem.tutor(outcome));
      _busy = false;
      if (outcome case TutorReply(:final remaining?)) _remaining = remaining;
    });
    _scrollToEnd();
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  });

  Future<void> _pickPhoto(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final name = file.name.toLowerCase();
    final type =
        file.mimeType ??
        (name.endsWith('.png')
            ? 'image/png'
            : name.endsWith('.webp')
            ? 'image/webp'
            : name.endsWith('.gif')
            ? 'image/gif'
            : 'image/jpeg');
    if (!mounted) return;
    setState(() => _pending = TutorImage(bytes: bytes, mediaType: type));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final online = scope.tutor.isOnline;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            _TeacherAvatar(game: scope.game),
            const SizedBox(width: 12),
            Text(l.navTutor),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                _Bubble(fromUser: false, child: Text(l.tutorWelcome)),
                for (final item in _items) _buildItem(context, l, item),
                if (_busy)
                  _Bubble(
                    fromUser: false,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 8),
                        Text(l.tutorThinking),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (online)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                [
                  l.aiDisclaimer,
                  if (_remaining case final r?) l.tutorRemaining(r),
                ].join('  '),
                key: const Key('aiDisclaimer'),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.outline),
              ),
            ),
          if (_pending case final p?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      p.bytes,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    icon: const Icon(Icons.close_rounded),
                    label: Text(l.removePhoto),
                    onPressed: () => setState(() => _pending = null),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 12, 12),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('tutorCamera'),
                    tooltip: l.attachPhoto,
                    onPressed: online
                        ? () => _pickPhoto(ImageSource.camera)
                        : null,
                    icon: const Icon(Icons.photo_camera_rounded),
                  ),
                  IconButton(
                    tooltip: l.attachPhoto,
                    onPressed: online
                        ? () => _pickPhoto(ImageSource.gallery)
                        : null,
                    icon: const Icon(Icons.image_rounded),
                  ),
                  IconButton(
                    tooltip: l.voiceComingSoon,
                    onPressed: null,
                    icon: const Icon(Icons.mic_rounded),
                  ),
                  Expanded(
                    child: TextField(
                      key: const Key('tutorInput'),
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 4000,
                      buildCounter: (
                        _, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) => null,
                      decoration: InputDecoration(hintText: l.tutorInputHint),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('tutorSend'),
                    tooltip: l.send,
                    onPressed: _busy ? null : _send,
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

  Widget _buildItem(BuildContext context, AppLocalizations l, _ChatItem item) {
    if (item.fromUser) {
      return _Bubble(
        fromUser: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (item.image case final img?) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(img.bytes, width: 180, fit: BoxFit.cover),
              ),
              const SizedBox(height: 6),
            ],
            SelectableText(item.text!),
          ],
        ),
      );
    }
    return _Bubble(
      fromUser: false,
      child: switch (item.outcome!) {
        TutorReply(:final text) => SelectableText(text),
        TutorDeclined() => Text(l.tutorDeclined),
        TutorFailed(:final problem) => Text(switch (problem) {
          TutorProblem.quota => l.tutorQuota,
          TutorProblem.busy => l.tutorBusy,
          TutorProblem.network => l.tutorNetworkError,
        }),
        TutorOffline(:final suggestions) when suggestions.isEmpty => Text(
          l.tutorOfflineNoMatch,
        ),
        TutorOffline(:final suggestions) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.tutorOfflineIntro),
            for (final s in suggestions)
              ActionChip(
                key: Key('suggest-${s.course.id}-${s.lessonIndex}'),
                avatar: Icon(s.course.domain.icon, size: 18),
                label: Text(
                  '${s.course.title} · ${s.course.lessons[s.lessonIndex].title}',
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        LessonScreen(course: s.course, index: s.lessonIndex),
                  ),
                ),
              ),
          ],
        ),
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.fromUser, required this.child});

  final bool fromUser;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 340),
        decoration: BoxDecoration(
          color: fromUser
              ? scheme.primaryContainer
              : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      ),
    );
  }
}

/// The AI teacher, dressed in whatever the learner picked in the shop.
class _TeacherAvatar extends StatelessWidget {
  const _TeacherAvatar({required this.game});

  final GameController game;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final outfit = game.equipped(ItemCategory.teacherOutfit);
        final look = game.equipped(ItemCategory.teacherLook);
        return SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor:
                    (outfit?.color ?? Theme.of(context).colorScheme.primary)
                        .withValues(alpha: 0.3),
                child: Icon(outfit?.icon ?? Icons.psychology_rounded, size: 22),
              ),
              if (look != null)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Icon(look.icon, size: 14, color: look.color),
                ),
            ],
          ),
        );
      },
    );
  }
}
