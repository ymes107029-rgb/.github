import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../courses/learning_domain.dart';
import 'community_models.dart';
import 'community_widgets.dart';

class ComposePostScreen extends StatefulWidget {
  const ComposePostScreen({super.key, this.groupId});

  /// Posts into a study group instead of the public forum.
  final String? groupId;

  @override
  State<ComposePostScreen> createState() => _ComposePostScreenState();
}

class _ComposePostScreenState extends State<ComposePostScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  PostKind _kind = PostKind.discussion;
  LearningDomain? _domain;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final r = await AppScope.of(context).community.createPost(
      title: _title.text,
      body: _body.text,
      kind: _kind,
      domain: _domain,
      groupId: widget.groupId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (r == null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      Navigator.pop(context);
    } else {
      showOutcome(context, r);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.newPost)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<PostKind>(
            segments: [
              ButtonSegment(
                value: PostKind.discussion,
                icon: const Icon(Icons.forum_rounded),
                label: Text(l.kindDiscussion),
              ),
              ButtonSegment(
                value: PostKind.note,
                icon: const Icon(Icons.sticky_note_2_rounded),
                label: Text(l.kindNote),
              ),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<LearningDomain?>(
            initialValue: _domain,
            isExpanded: true,
            decoration: InputDecoration(labelText: l.subject),
            items: [
              DropdownMenuItem(child: Text(l.noSubject)),
              for (final d in LearningDomain.values)
                DropdownMenuItem(value: d, child: Text(d.label(l))),
            ],
            onChanged: (d) => setState(() => _domain = d),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('postTitle'),
            controller: _title,
            maxLength: 80,
            decoration: InputDecoration(labelText: l.postTitle),
          ),
          TextField(
            key: const Key('postBody'),
            controller: _body,
            minLines: 5,
            maxLines: 12,
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: l.postBody,
              alignLabelWithHint: true,
            ),
          ),
          Text(l.safetyReminder, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('postSubmit'),
            onPressed: _busy ? null : _submit,
            child: Text(l.publish),
          ),
        ],
      ),
    );
  }
}
