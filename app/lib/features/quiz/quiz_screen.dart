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

  Question get _q => widget.course.quiz[_index];
  bool get _isLast => _index + 1 == widget.course.quiz.length;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _check() {
    setState(() {
      switch (_q.type) {
        case QuestionType.single:
          _correct = _q.checkChoice(_choice!);
        case QuestionType.fill:
          _correct = _q.checkFill(_input.text);
        case QuestionType.short:
          _revealed = true;
      }
      if (_correct != null) _results[_q.id] = _correct!;
    });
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
            _Feedback(question: _q, correct: _correct!),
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
                  : (_canCheck && !_revealed ? _check : null),
              child: Text(answered ? (_isLast ? l.finish : l.next) : l.submit),
            ),
        ],
      ),
    );
  }

  List<Widget> _answerArea(AppLocalizations l, ThemeData theme) {
    final locked = _correct != null || _revealed;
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
  const _Feedback({required this.question, required this.correct});

  final Question question;
  final bool correct;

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
            if (!correct && question.type != QuestionType.short) ...[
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
