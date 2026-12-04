import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../community/community_widgets.dart' show EmptyNote, showOutcome;
import '../courses/course_widgets.dart';
import '../courses/learning_domain.dart';
import '../learning/models.dart';
import 'studio_controller.dart';
import 'studio_screen.dart' show statusLabel;

String problemText(AppLocalizations l, DraftProblem p) => switch (p) {
  DraftProblem.noTitle => l.problemNoTitle,
  DraftProblem.noSummary => l.problemNoSummary,
  DraftProblem.noLessons => l.problemNoLessons,
  DraftProblem.noQuiz => l.problemNoQuiz,
  DraftProblem.content => l.problemContent,
};

/// Edits one course. Read-only while it waits for review or is live.
class CourseEditorScreen extends StatefulWidget {
  const CourseEditorScreen({super.key, required this.id});
  final String id;

  @override
  State<CourseEditorScreen> createState() => _CourseEditorScreenState();
}

class _CourseEditorScreenState extends State<CourseEditorScreen> {
  late final StudioController _studio = AppScope.of(context).studio;
  late final CourseDraft _d = _studio.byId(widget.id)!;
  late final _title = TextEditingController(text: _d.title);
  late final _summary = TextEditingController(text: _d.summary);
  late final _minutes = TextEditingController(text: '${_d.minutes}');

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    _d
      ..title = _title.text.trim()
      ..summary = _summary.text.trim()
      ..minutes = int.tryParse(_minutes.text) ?? _d.minutes;
    await _studio.save(_d);
    if (mounted) setState(() {});
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    await _save();
    final problems = await _studio.submit(_d);
    if (!mounted) return;
    if (problems.isEmpty) {
      showOutcome(context, null, ok: l.submittedForReview);
      setState(() {});
    } else {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.cannotSubmit),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final p in problems) Text('• ${problemText(l, p)}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.confirm),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _editLesson([int? index]) async {
    final old = index == null ? null : _d.lessons[index];
    final lesson = await showDialog<Lesson>(
      context: context,
      builder: (_) =>
          _LessonDialog(id: old?.id ?? _studio.newId('l'), old: old),
    );
    if (lesson == null) return;
    if (index == null) {
      _d.lessons.add(lesson);
    } else {
      _d.lessons[index] = lesson;
    }
    await _save();
  }

  Future<void> _addQuestion() async {
    final q = await showDialog<Question>(
      context: context,
      builder: (_) => _QuestionDialog(id: _studio.newId('q')),
    );
    if (q != null) {
      _d.quiz.add(q);
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final editable = _d.editable;
    return Scaffold(
      appBar: AppBar(
        title: Text(statusLabel(l, _d.status)),
        actions: [
          IconButton(
            key: const Key('previewCourse'),
            tooltip: l.preview,
            icon: const Icon(Icons.visibility_rounded),
            onPressed: () async {
              await _save();
              if (context.mounted) openCourse(context, _d.toCourse());
            },
          ),
          if (editable)
            IconButton(
              tooltip: l.delete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                await _studio.delete(_d);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_d.reviewNote case final note?)
            Card(
              color: theme.colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.feedback_rounded),
                title: Text(l.reviewerNote),
                subtitle: Text(note, key: const Key('reviewNote')),
              ),
            ),
          if (!editable)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _d.status == DraftStatus.pending
                    ? l.pendingLocked
                    : l.publishedLocked,
              ),
            ),
          TextField(
            key: const Key('courseTitle'),
            controller: _title,
            enabled: editable,
            decoration: InputDecoration(labelText: l.courseTitle),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('courseSummary'),
            controller: _summary,
            enabled: editable,
            maxLines: 3,
            decoration: InputDecoration(labelText: l.courseSummary),
          ),
          const SizedBox(height: 8),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: DropdownButtonFormField<LearningDomain>(
                  initialValue: _d.domain,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.subject),
                  items: [
                    for (final d in LearningDomain.values)
                      DropdownMenuItem(value: d, child: Text(d.label(l))),
                  ],
                  onChanged: editable
                      ? (v) => setState(() => _d.domain = v!)
                      : null,
                ),
              ),
              Expanded(
                child: DropdownButtonFormField<CourseLevel>(
                  initialValue: _d.level,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.learnerStage),
                  items: [
                    for (final s in CourseLevel.values)
                      DropdownMenuItem(value: s, child: Text(levelLabel(s, l))),
                  ],
                  onChanged: editable
                      ? (v) => setState(() => _d.level = v!)
                      : null,
                ),
              ),
              SizedBox(
                width: 72,
                child: TextField(
                  controller: _minutes,
                  enabled: editable,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l.minutesShort),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(l.lessons, style: theme.textTheme.titleMedium),
              ),
              if (editable)
                TextButton.icon(
                  key: const Key('addLesson'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l.addLesson),
                  onPressed: () => _editLesson(),
                ),
            ],
          ),
          if (_d.lessons.isEmpty) EmptyNote(l.noLessonsYet),
          for (final (i, lesson) in _d.lessons.indexed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
              title: Text(lesson.title),
              subtitle: Text(
                lesson.body,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: editable ? () => _editLesson(i) : null,
              trailing: editable
                  ? IconButton(
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      onPressed: () {
                        _d.lessons.removeAt(i);
                        _save();
                      },
                    )
                  : null,
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Text(l.quiz, style: theme.textTheme.titleMedium)),
              if (editable)
                TextButton.icon(
                  key: const Key('addQuestion'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l.addQuestion),
                  onPressed: _addQuestion,
                ),
            ],
          ),
          if (_d.quiz.isEmpty) EmptyNote(l.noQuestionsYet),
          for (final (i, q) in _d.quiz.indexed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                q.type == QuestionType.single
                    ? Icons.radio_button_checked_rounded
                    : Icons.short_text_rounded,
              ),
              title: Text(q.prompt),
              subtitle: Text('${l.correctAnswer}：${q.displayAnswer}'),
              trailing: editable
                  ? IconButton(
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      onPressed: () {
                        _d.quiz.removeAt(i);
                        _save();
                      },
                    )
                  : null,
            ),
          const SizedBox(height: 24),
          if (editable) ...[
            OutlinedButton(
              key: const Key('saveDraft'),
              onPressed: () async {
                await _save();
                if (context.mounted) showOutcome(context, null, ok: l.saved);
              },
              child: Text(l.saveDraft),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('submitCourse'),
              onPressed: _submit,
              child: Text(l.submitForReview),
            ),
            const SizedBox(height: 8),
            Text(l.reviewPolicy, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _LessonDialog extends StatefulWidget {
  const _LessonDialog({required this.id, this.old});
  final String id;
  final Lesson? old;

  @override
  State<_LessonDialog> createState() => _LessonDialogState();
}

class _LessonDialogState extends State<_LessonDialog> {
  late final _title = TextEditingController(text: widget.old?.title);
  late final _body = TextEditingController(text: widget.old?.body);

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.old == null ? l.addLesson : l.editLesson),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('lessonTitle'),
                controller: _title,
                decoration: InputDecoration(labelText: l.lessonTitle),
              ),
              TextField(
                key: const Key('lessonBody'),
                controller: _body,
                minLines: 6,
                maxLines: 12,
                decoration: InputDecoration(
                  labelText: l.lessonBody,
                  helperText: l.lessonBodyHint,
                  helperMaxLines: 3,
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('lessonSave'),
          onPressed: () {
            if (_title.text.trim().isEmpty) {
              Navigator.pop(context);
              return;
            }
            Navigator.pop(
              context,
              Lesson(
                id: widget.id,
                title: _title.text.trim(),
                body: _body.text.trim(),
              ),
            );
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// Builds a multiple-choice or fill-in question.
class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog({required this.id});
  final String id;

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  QuestionType _type = QuestionType.single;
  final _prompt = TextEditingController();
  final _options = [for (var i = 0; i < 4; i++) TextEditingController()];
  final _answer = TextEditingController();
  final _explanation = TextEditingController();
  int _correct = 0;

  @override
  void dispose() {
    for (final c in [_prompt, ..._options, _answer, _explanation]) {
      c.dispose();
    }
    super.dispose();
  }

  Question? _build() {
    final prompt = _prompt.text.trim();
    if (prompt.isEmpty) return null;
    final explanation = _explanation.text.trim();
    if (_type == QuestionType.single) {
      final opts = [
        for (final c in _options)
          if (c.text.trim().isNotEmpty) c.text.trim(),
      ];
      if (opts.length < 2 || _options[_correct].text.trim().isEmpty) {
        return null;
      }
      return Question(
        id: widget.id,
        type: _type,
        prompt: prompt,
        options: opts,
        answerIndex: opts.indexOf(_options[_correct].text.trim()),
        explanation: explanation.isEmpty ? null : explanation,
      );
    }
    final answers = [
      for (final a in _answer.text.split(RegExp('[,，、]')))
        if (a.trim().isNotEmpty) a.trim(),
    ];
    if (answers.isEmpty) return null;
    return Question(
      id: widget.id,
      type: _type,
      prompt: prompt,
      answers: answers,
      explanation: explanation.isEmpty ? null : explanation,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.addQuestion),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<QuestionType>(
                segments: [
                  ButtonSegment(
                    value: QuestionType.single,
                    label: Text(l.typeSingle),
                  ),
                  ButtonSegment(
                    value: QuestionType.fill,
                    label: Text(l.typeFill),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              TextField(
                key: const Key('qPrompt'),
                controller: _prompt,
                maxLines: null,
                decoration: InputDecoration(labelText: l.questionPrompt),
              ),
              if (_type == QuestionType.single)
                RadioGroup<int>(
                  groupValue: _correct,
                  onChanged: (v) => setState(() => _correct = v!),
                  child: Column(
                    children: [
                      for (var i = 0; i < _options.length; i++)
                        Row(
                          children: [
                            Radio<int>(value: i),
                            Expanded(
                              child: TextField(
                                key: Key('qOption$i'),
                                controller: _options[i],
                                decoration: InputDecoration(
                                  labelText: l.optionN(i + 1),
                                ),
                              ),
                            ),
                          ],
                        ),
                      Text(
                        l.markCorrectHint,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                )
              else
                TextField(
                  key: const Key('qAnswers'),
                  controller: _answer,
                  decoration: InputDecoration(
                    labelText: l.acceptedAnswers,
                    helperText: l.acceptedAnswersHint,
                  ),
                ),
              TextField(
                controller: _explanation,
                maxLines: null,
                decoration: InputDecoration(labelText: l.explanationOptional),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('qSave'),
          onPressed: () {
            final q = _build();
            if (q == null) {
              showOutcome(context, null, ok: l.questionIncomplete);
            } else {
              Navigator.pop(context, q);
            }
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}
