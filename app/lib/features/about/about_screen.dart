import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../community/community_models.dart';
import '../community/community_widgets.dart' show showOutcome;
import '../courses/course_widgets.dart' show LessonBody;

/// Shown on the About page; keep in step with pubspec.yaml.
const appVersion = '1.0.0 (beta)';

/// Help, policies, feedback and licences (plan 15.4).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  void _push(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.about)),
      body: ListView(
        children: [
          const SizedBox(height: 16),
          Icon(
            Icons.auto_stories_rounded,
            size: 56,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 8),
          Text(
            l.appTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          Text(
            '${l.version} $appVersion',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          ListTile(
            key: const Key('helpTile'),
            leading: const Icon(Icons.help_rounded),
            title: Text(l.help),
            onTap: () =>
                _push(context, DocumentScreen(title: l.help, name: 'help')),
          ),
          ListTile(
            key: const Key('privacyTile'),
            leading: const Icon(Icons.privacy_tip_rounded),
            title: Text(l.privacyPolicy),
            onTap: () => _push(
              context,
              DocumentScreen(title: l.privacyPolicy, name: 'privacy'),
            ),
          ),
          ListTile(
            key: const Key('termsTile'),
            leading: const Icon(Icons.gavel_rounded),
            title: Text(l.termsOfService),
            onTap: () => _push(
              context,
              DocumentScreen(title: l.termsOfService, name: 'terms'),
            ),
          ),
          ListTile(
            key: const Key('feedbackTile'),
            leading: const Icon(Icons.support_agent_rounded),
            title: Text(l.sendFeedback),
            subtitle: Text(l.sendFeedbackDesc),
            onTap: () => _push(context, const FeedbackScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.description_rounded),
            title: Text(l.licenses),
            onTap: () => showLicensePage(
              context: context,
              applicationName: l.appTitle,
              applicationVersion: appVersion,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows one of the bundled documents in assets/legal/. Traditional and
/// Simplified Chinese readers get the Chinese text; others get English.
class DocumentScreen extends StatelessWidget {
  const DocumentScreen({super.key, required this.title, required this.name});

  final String title;

  /// help, privacy or terms.
  final String name;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode == 'zh'
        ? 'zh'
        : 'en';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: FutureBuilder(
        future: DefaultAssetBundle.of(context)
            .loadString('assets/legal/${name}_$lang.md'),
        builder: (context, snap) => snap.hasData
            ? SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: LessonBody(snap.data!, key: const Key('document')),
              )
            : const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _body = TextEditingController();
  FeedbackKind _kind = FeedbackKind.bug;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final r = await AppScope.of(context).community
        .sendFeedback(_kind, _body.text);
    if (!mounted) return;
    showOutcome(context, r, ok: l.feedbackThanks);
    if (r == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.sendFeedback)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final k in FeedbackKind.values)
                ChoiceChip(
                  label: Text(feedbackKindLabel(l, k)),
                  selected: _kind == k,
                  onSelected: (_) => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('feedbackBody'),
            controller: _body,
            minLines: 5,
            maxLines: 10,
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: l.feedbackBody,
              alignLabelWithHint: true,
            ),
          ),
          FilledButton(
            key: const Key('feedbackSend'),
            onPressed: _send,
            child: Text(l.send),
          ),
        ],
      ),
    );
  }
}

String feedbackKindLabel(AppLocalizations l, FeedbackKind k) => switch (k) {
  FeedbackKind.bug => l.feedbackBug,
  FeedbackKind.suggestion => l.feedbackSuggestion,
  FeedbackKind.content => l.feedbackContent,
  FeedbackKind.other => l.reasonOther,
};
