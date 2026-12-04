import 'package:material_ui/material_ui.dart';

import 'course_repository.dart';
import 'learning_record_repository.dart';
import 'models.dart';

typedef Mistake = ({Course course, Question question});

/// Progress of the signed-in learner: lessons, quiz history, mistake book.
class LearningController extends ChangeNotifier {
  LearningController(this._records, this.courses);

  final LearningRecordRepository _records;
  final CourseRepository courses;

  String? _uid;
  LearningRecord _record = LearningRecord();

  /// Switches to [uid]'s records (null when signed out).
  Future<void> bindUser(String? uid) async {
    if (uid == _uid) return;
    _uid = uid;
    final record = uid == null ? LearningRecord() : await _records.load(uid);
    if (uid != _uid) return; // a newer bind won
    _record = record;
    notifyListeners();
  }

  bool isLessonDone(Course c, Lesson l) =>
      _record.completedLessons.contains('${c.id}/${l.id}');

  int lessonsDone(Course c) =>
      c.lessons.where((l) => isLessonDone(c, l)).length;

  int get totalLessons => courses.all.fold(0, (n, c) => n + c.lessons.length);
  int get totalLessonsDone => courses.all.fold(0, (n, c) => n + lessonsDone(c));

  List<QuizAttempt> get attempts =>
      List.unmodifiable(_record.attempts.reversed);

  /// Average share of correct answers over all attempts, 0–100.
  int? get averagePercent {
    final a = _record.attempts;
    if (a.isEmpty) return null;
    final sum = a.fold<double>(0, (s, x) => s + x.correct / x.total);
    return (sum / a.length * 100).round();
  }

  List<Mistake> get mistakes => [
    for (final key in _record.mistakes) ?_resolve(key),
  ];

  Mistake? _resolve(String key) {
    final [courseId, questionId] = key.split('/');
    final course = courses.byId(courseId);
    final q = course?.quiz.where((q) => q.id == questionId).firstOrNull;
    return q == null ? null : (course: course!, question: q);
  }

  /// Courses to suggest: unfinished ones first, in catalogue order.
  List<Course> get recommended => [
    ...courses.all.where((c) => lessonsDone(c) < c.lessons.length),
    ...courses.all.where((c) => lessonsDone(c) == c.lessons.length),
  ];

  Future<void> completeLesson(Course c, Lesson l) async {
    if (_record.completedLessons.add('${c.id}/${l.id}')) await _save();
  }

  /// Records a finished quiz. Wrong answers go into the mistake book;
  /// questions answered correctly leave it.
  Future<void> recordQuiz(Course c, Map<String, bool> results) async {
    _record.attempts.add(
      QuizAttempt(
        courseId: c.id,
        at: DateTime.now(),
        correct: results.values.where((ok) => ok).length,
        total: results.length,
      ),
    );
    for (final MapEntry(key: id, value: ok) in results.entries) {
      final key = '${c.id}/$id';
      ok ? _record.mistakes.remove(key) : _record.mistakes.add(key);
    }
    await _save();
  }

  Future<void> markMastered(Mistake m) async {
    if (_record.mistakes.remove('${m.course.id}/${m.question.id}')) {
      await _save();
    }
  }

  Future<void> _save() async {
    notifyListeners();
    if (_uid case final uid?) await _records.save(uid, _record);
  }
}
