import '../courses/learning_domain.dart';

enum CourseLevel { elementary, junior, senior, adult }

enum QuestionType {
  /// Multiple choice with one correct option.
  single,

  /// Short typed answer checked against accepted answers.
  fill,

  /// Open answer; the learner compares with a reference (AI grading in Phase 4).
  short,
}

class Lesson {
  const Lesson({required this.id, required this.title, required this.body});

  final String id;
  final String title;

  /// Paragraphs separated by blank lines; lines starting with "## " are headings.
  final String body;

  Map<String, Object?> toJson() => {'id': id, 'title': title, 'body': body};

  factory Lesson.fromJson(Map<String, Object?> j) => Lesson(
    id: j['id']! as String,
    title: j['title']! as String,
    body: j['body']! as String,
  );
}

class Question {
  const Question({
    required this.id,
    required this.type,
    required this.prompt,
    this.options = const [],
    this.answerIndex,
    this.answers = const [],
    this.reference,
    this.explanation,
  });

  final String id;
  final QuestionType type;
  final String prompt;
  final List<String> options;
  final int? answerIndex;
  final List<String> answers;
  final String? reference;
  final String? explanation;

  /// Human-readable correct answer, for review screens.
  String get displayAnswer => switch (type) {
    QuestionType.single => options[answerIndex!],
    QuestionType.fill => answers.first,
    QuestionType.short => reference ?? '',
  };

  bool checkChoice(int index) =>
      type == QuestionType.single && index == answerIndex;

  bool checkFill(String response) {
    if (type != QuestionType.fill) return false;
    final r = normalizeAnswer(response);
    return r.isNotEmpty && answers.any((a) => normalizeAnswer(a) == r);
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    'prompt': prompt,
    if (options.isNotEmpty) 'options': options,
    'answer': ?answerIndex,
    if (answers.isNotEmpty) 'answers': answers,
    'reference': ?reference,
    'explanation': ?explanation,
  };

  factory Question.fromJson(Map<String, Object?> j) => Question(
    id: j['id']! as String,
    type: QuestionType.values.byName(j['type']! as String),
    prompt: j['prompt']! as String,
    options: [...?(j['options'] as List?)?.cast<String>()],
    answerIndex: j['answer'] as int?,
    answers: [...?(j['answers'] as List?)?.cast<String>()],
    reference: j['reference'] as String?,
    explanation: j['explanation'] as String?,
  );
}

/// Makes typed answers comparable: full-width → half-width, no spaces,
/// lower case, and a trailing full stop dropped.
String normalizeAnswer(String s) {
  final buf = StringBuffer();
  for (final c in s.runes) {
    if (c == 0x3000) continue; // ideographic space
    var r = c;
    if (r >= 0xFF01 && r <= 0xFF5E) r -= 0xFEE0;
    buf.writeCharCode(r);
  }
  return buf
      .toString()
      .replaceAll(RegExp(r'\s+'), '')
      .toLowerCase()
      .replaceAll(RegExp(r'[.。]$'), '');
}

class Course {
  const Course({
    required this.id,
    required this.domain,
    required this.level,
    required this.title,
    required this.summary,
    required this.minutes,
    required this.lessons,
    required this.quiz,
    this.authorName,
  });

  final String id;

  /// Set for courses written by teachers in the app; null for starter content.
  final String? authorName;
  final LearningDomain domain;
  final CourseLevel level;
  final String title;
  final String summary;
  final int minutes;
  final List<Lesson> lessons;
  final List<Question> quiz;

  Map<String, Object?> toJson() => {
    'id': id,
    'domain': domain.name,
    'level': level.name,
    'title': title,
    'summary': summary,
    'minutes': minutes,
    'authorName': ?authorName,
    'lessons': [for (final l in lessons) l.toJson()],
    'quiz': [for (final q in quiz) q.toJson()],
  };

  factory Course.fromJson(Map<String, Object?> j) => Course(
    id: j['id']! as String,
    authorName: j['authorName'] as String?,
    domain: LearningDomain.values.byName(j['domain']! as String),
    level: CourseLevel.values.byName(j['level']! as String),
    title: j['title']! as String,
    summary: j['summary']! as String,
    minutes: j['minutes']! as int,
    lessons: [
      for (final l in j['lessons']! as List)
        Lesson.fromJson(l as Map<String, Object?>),
    ],
    quiz: [
      for (final q in j['quiz']! as List)
        Question.fromJson(q as Map<String, Object?>),
    ],
  );
}

class QuizAttempt {
  const QuizAttempt({
    required this.courseId,
    required this.at,
    required this.correct,
    required this.total,
  });

  final String courseId;
  final DateTime at;
  final int correct;
  final int total;

  Map<String, Object?> toJson() => {
    'courseId': courseId,
    'at': at.toIso8601String(),
    'correct': correct,
    'total': total,
  };

  factory QuizAttempt.fromJson(Map<String, Object?> j) => QuizAttempt(
    courseId: j['courseId']! as String,
    at: DateTime.parse(j['at']! as String),
    correct: j['correct']! as int,
    total: j['total']! as int,
  );
}

/// One learner's progress. Keys are "courseId/lessonId" and
/// "courseId/questionId" so they stay unique across courses.
class LearningRecord {
  LearningRecord({
    Set<String>? completedLessons,
    List<QuizAttempt>? attempts,
    Set<String>? mistakes,
  }) : completedLessons = completedLessons ?? {},
       attempts = attempts ?? [],
       mistakes = mistakes ?? {};

  final Set<String> completedLessons;
  final List<QuizAttempt> attempts;
  final Set<String> mistakes;

  Map<String, Object?> toJson() => {
    'completedLessons': completedLessons.toList(),
    'attempts': [for (final a in attempts) a.toJson()],
    'mistakes': mistakes.toList(),
  };

  factory LearningRecord.fromJson(Map<String, Object?> j) => LearningRecord(
    completedLessons: {
      ...(j['completedLessons'] as List? ?? []).cast<String>(),
    },
    attempts: [
      for (final a in j['attempts'] as List? ?? [])
        QuizAttempt.fromJson(a as Map<String, Object?>),
    ],
    mistakes: {...(j['mistakes'] as List? ?? []).cast<String>()},
  );
}
