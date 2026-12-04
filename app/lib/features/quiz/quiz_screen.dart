import 'package:material_ui/material_ui.dart';

import '../../core/app_scope.dart';
import '../../l10n/gen/app_localizations.dart';
import '../learning/models.dart';
import 'quiz_result_screen.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.course});

  final Course course;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final _input = TextEditingController();
  final _results = <String, bool>{};
  int _index = 0;
  int? _choice;

  /// Null until the current question is checked.
  bool? _correct;

  /// For open questions: the reference answer is showing, awaiting self-check.
  bool _revealed = false;

  /// For open questions graded by the AI tutor.
  bool _grading = false;
  String? _aiFeedback;

  Question get _q => widget.course.quiz[_index];
  bool get _isLast => _index + 1 == widget.course.quiz.length;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_q.type == QuestionType.short) return _checkOpen();
    setState(() {
      _correct = _q.type == QuestionType.single
          ? _q.checkChoice(_choice!)
          : _q.checkFill(_input.text);
      _results[_q.id] = _correct!;
    });
  }

  /// Open answers: the AI tutor grades when online; otherwise the learner
  /// compares with the reference answer.
  Future<void> _checkOpen() async {
    final scope = AppScope.of(context);
    final locale = Localizations.localeOf(context);
    final q = _q;
    if (scope.tutor.isOnline) {
      setState(() => _grading = true);
      final grade = await scope.tutor.grade(
        question: q,
        answer: _input.text.trim(),
        stage: scope.settings.learnerStage,
        locale: locale,
      );
      if (!mounted || q != _q) return;
      if (grade != null) {
        setState(() {
          _grading = false;
          _correct = grade.correct;
          _aiFeedback = grade.feedback;
          _results[q.id] = grade.correct;
        });
        return;
      }
      setState(() => _grading = false);
    }
    setState(() => _revealed = true);
  }

  void _selfCheck(bool ok) => setState(() {
    _correct = ok;
    _results[_q.id] = ok;
  });

  Future<void> _next() async {
    if (!_isLast) {
      setState(() {
        _index++;
        _choice = null;
        _correct = null;
        _revealed = false;
        _aiFeedback = null;
        _input.clear();
      });
      return;
    }
    await AppScope.of(context).learning.recordQuiz(widget.course, _results);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            QuizResultScreen(course: widget.course, results: Map.of(_results)),
      ),
    );
  }

  bool get _canCheck => switch (_q.type) {
    QuestionType.single => _choice != null,
    QuestionType.fill || QuestionType.short => _input.text.trim().isNotEmpty,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final total = widget.course.quiz.length;
    final answered = _correct != null;
    return Scaffold(
      appBar: AppBar(title: Text(widget.course.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          LinearProgressIndicator(
            value: (_index + (answered ? 1 : 0)) / total,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 12),
          Text(
            l.questionProgress(_index + 1, total),
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Text(_q.prompt, style: theme.textTheme.titleLarge),
          const SizedBox(height: 20),
          ..._answerArea(l, theme),
          if (answered) ...[
            const SizedBox(height: 16),
            _Feedback(
              question: _q,
              correct: _correct!,
              aiFeedback: _aiFeedback,
            ),
          ],
          const SizedBox(height: 24),
          if (_q.type == QuestionType.short && _revealed && !answered) ...[
            Text(l.selfCheckPrompt, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('selfNotYet'),
                    onPressed: () => _selfCheck(false),
                    child: Text(l.notYet),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('selfGotIt'),
                    onPressed: () => _selfCheck(true),
                    child: Text(l.iGotIt),
                  ),
                ),
              ],
            ),
          ] else
            FilledButton(
              key: const Key('quizAction'),
              onPressed: answered
                  ? _next
                  : (_canCheck && !_revealed && !_grading ? _check : null),
              child: Text(
                answered
                    ? (_isLast ? l.finish : l.next)
                    : (_grading ? l.aiGrading : l.submit),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _answerArea(AppLocalizations l, ThemeData theme) {
    final locked = _correct != null || _revealed || _grading;
    switch (_q.type) {
      case QuestionType.single:
        return [
          RadioGroup<int>(
            groupValue: _choice,
            onChanged: (v) => locked ? null : setState(() => _choice = v),
            child: Column(
              children: [
                for (final (i, option) in _q.options.indexed)
                  RadioListTile<int>(
                    key: Key('option-$i'),
                    value: i,
                    enabled: !locked,
                    title: Text(option),
                  ),
              ],
            ),
          ),
        ];
      case QuestionType.fill:
      case QuestionType.short:
        return [
          TextField(
            key: const Key('answerField'),
            controller: _input,
            enabled: !locked,
            minLines: _q.type == QuestionType.short ? 3 : 1,
            maxLines: _q.type == QuestionType.short ? 6 : 1,
            decoration: InputDecoration(hintText: l.answerHint),
            onChanged: (_) => setState(() {}),
          ),
          if (_q.type == QuestionType.short && _revealed) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.referenceAnswer, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    Text(_q.reference ?? ''),
                  ],
                ),
              ),
            ),
          ],
        ];
    }
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({
    required this.question,
    required this.correct,
    this.aiFeedback,
  });

  final Question question;
  final bool correct;
  final String? aiFeedback;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: correct ? scheme.primaryContainer : scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(correct ? Icons.check_circle_rounded : Icons.info_rounded),
                const SizedBox(width: 8),
                Text(
                  correct ? l.correct : l.incorrect,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            if (aiFeedback case final f?) ...[
              const SizedBox(height: 8),
              Text('${l.aiFeedback}：$f', key: const Key('aiFeedback')),
              const SizedBox(height: 8),
              Text('${l.referenceAnswer}：${question.displayAnswer}'),
            ] else if (!correct && question.type != QuestionType.short) ...[
              const SizedBox(height: 8),
              Text('${l.correctAnswer}：${question.displayAnswer}'),
            ],
            if (question.explanation case final e?) ...[
              const SizedBox(height: 8),
              Text('${l.explanation}：$e'),
            ],
          ],
        ),
      ),
    );
  }
}
