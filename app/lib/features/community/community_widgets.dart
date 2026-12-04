import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import 'community_controller.dart';
import 'community_models.dart';

String refusalText(AppLocalizations l, Refusal r) => switch (r) {
  Refusal.empty => l.refuseEmpty,
  Refusal.tooLong => l.refuseTooLong,
  Refusal.personalInfo => l.refusePersonalInfo,
  Refusal.link => l.refuseLink,
  Refusal.inappropriate => l.refuseInappropriate,
  Refusal.suspended => l.refuseSuspended,
  Refusal.notFound => l.refuseNotFound,
  Refusal.self => l.refuseSelf,
  Refusal.already => l.refuseAlready,
  Refusal.notFriends => l.refuseNotFriends,
  Refusal.chatOff => l.refuseChatOff,
  Refusal.blocked => l.refuseBlocked,
  Refusal.notAllowed => l.refuseNotAllowed,
};

String reasonLabel(AppLocalizations l, ReportReason r) => switch (r) {
  ReportReason.spam => l.reasonSpam,
  ReportReason.bullying => l.reasonBullying,
  ReportReason.inappropriate => l.reasonInappropriate,
  ReportReason.personalInfo => l.reasonPersonalInfo,
  ReportReason.other => l.reasonOther,
};

String formatWhen(BuildContext context, DateTime at) {
  final m = MaterialLocalizations.of(context);
  return '${m.formatShortDate(at)} '
      '${m.formatTimeOfDay(TimeOfDay.fromDateTime(at))}';
}

/// Shows [r] as a snack bar, or [ok] when the action worked.
void showOutcome(BuildContext context, Refusal? r, {String? ok}) {
  final l = AppLocalizations.of(context);
  final text = r == null ? ok : refusalText(l, r);
  if (text == null) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Asks why, then files a report.
Future<void> showReportDialog(
  BuildContext context, {
  required String targetUid,
  required String excerpt,
  Post? post,
  Reply? reply,
  ChatMessage? message,
}) async {
  final l = AppLocalizations.of(context);
  final community = AppScope.of(context).community;
  final reason = await showDialog<ReportReason>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l.reportTitle),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(l.reportHint),
        ),
        for (final r in ReportReason.values)
          SimpleDialogOption(
            key: Key('reason-${r.name}'),
            onPressed: () => Navigator.pop(context, r),
            child: Text(reasonLabel(l, r)),
          ),
      ],
    ),
  );
  if (reason == null || !context.mounted) return;
  final result = await community.report(
    targetUid: targetUid,
    reason: reason,
    excerpt: excerpt,
    post: post,
    reply: reply,
    message: message,
  );
  if (context.mounted) showOutcome(context, result, ok: l.reportThanks);
}

/// Asks for a short code (friend, family or group).
Future<String?> askForCode(BuildContext context, String title) =>
    showDialog<String>(
      context: context,
      builder: (_) => _PromptDialog(
        title: title,
        label: AppLocalizations.of(context).memberCodeLabel,
        fieldKey: const Key('codeField'),
        confirmKey: const Key('codeConfirm'),
        code: true,
      ),
    );

/// Asks for one line of text, such as a group name.
Future<String?> askForText(
  BuildContext context,
  String title, {
  String? label,
}) => showDialog<String>(
  context: context,
  builder: (_) => _PromptDialog(
    title: title,
    label: label,
    fieldKey: const Key('textField'),
    confirmKey: const Key('textConfirm'),
  ),
);

/// Owns its text controller so it is disposed only after the dialog's
/// closing animation.
class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.fieldKey,
    required this.confirmKey,
    this.label,
    this.code = false,
  });

  final String title;
  final String? label;
  final Key fieldKey;
  final Key confirmKey;
  final bool code;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: widget.fieldKey,
        controller: _controller,
        autofocus: true,
        maxLines: widget.code ? 1 : null,
        textCapitalization: widget.code
            ? TextCapitalization.characters
            : TextCapitalization.sentences,
        decoration: InputDecoration(labelText: widget.label),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: widget.confirmKey,
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l.confirm),
        ),
      ],
    );
  }
}

class CodeCard extends StatelessWidget {
  const CodeCard({
    super.key,
    required this.title,
    required this.code,
    this.hint,
  });

  final String title;
  final String code;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.badge_rounded, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.labelLarge),
                  SelectableText(
                    code,
                    key: const Key('myCode'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      letterSpacing: 4,
                    ),
                  ),
                  if (hint != null)
                    Text(hint!, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: Theme.of(context).colorScheme.outline),
    ),
  );
}
