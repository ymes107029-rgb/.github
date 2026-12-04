import 'package:ai_learning_app/features/learning/learning_controller.dart';
import 'package:ai_learning_app/features/learning/learning_record_repository.dart';
import 'package:ai_learning_app/features/learning/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  group('starter content', () {
    final courses = starterCourses().all;

    test('has courses with lessons and quizzes', () {
      expect(courses, isNotEmpty);
      for (final c in courses) {
        expect(c.lessons, isNotEmpty, reason: c.id);
        expect(c.quiz, isNotEmpty, reason: c.id);
      }
    });

    test('ids are unique', () {
      final ids = courses.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final c in courses) {
        final l = c.lessons.map((x) => x.id).toList();
        final q = c.quiz.map((x) => x.id).toList();
        expect(l.toSet().length, l.length, reason: c.id);
        expect(q.toSet().length, q.length, reason: c.id);
      }
    });

    test('every question is answerable', () {
      for (final c in courses) {
        for (final q in c.quiz) {
          final where = '${c.id}/${q.id}';
          expect(q.prompt.trim(), isNotEmpty, reason: where);
          switch (q.type) {
            case QuestionType.single:
              expect(q.options.length, greaterThanOrEqualTo(2), reason: where);
              expect(
                q.answerIndex,
                inInclusiveRange(0, q.options.length - 1),
                reason: where,
              );
              expect(q.options.toSet().length, q.options.length, reason: where);
            case QuestionType.fill:
              expect(q.answers, isNotEmpty, reason: where);
              expect(q.checkFill(q.answers.first), isTrue, reason: where);
            case QuestionType.short:
              expect(q.reference?.trim(), isNotEmpty, reason: where);
          }
        }
      }
    });
  });

  group('answer checking', () {
    const fill = Question(
      id: 'f',
      type: QuestionType.fill,
      prompt: '',
      answers: ['5/6'],
    );

    test('fill ignores spaces, case and full-width characters', () {
      expect(fill.checkFill('5/6'), isTrue);
      expect(fill.checkFill(' 5 / 6 '), isTrue);
      expect(fill.checkFill('５／６'), isTrue);
      expect(fill.checkFill('5/6。'), isTrue);
      expect(fill.checkFill('6/5'), isFalse);
      expect(fill.checkFill(''), isFalse);
    });

    test('normalizeAnswer lowercases English', () {
      expect(normalizeAnswer(' AM '), 'am');
    });

    test('single choice', () {
      const q = Question(
        id: 's',
        type: QuestionType.single,
        prompt: '',
        options: ['a', 'b'],
        answerIndex: 1,
      );
      expect(q.checkChoice(1), isTrue);
      expect(q.checkChoice(0), isFalse);
    });
  });

  group('LearningController', () {
    late LearningController learning;
    late LocalLearningRecordRepository repo;
    final courses = starterCourses();
    final math = courses.byId('math-fractions')!;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      repo = LocalLearningRecordRepository(
        await SharedPreferences.getInstance(),
      );
      learning = LearningController(repo, courses);
      await learning.bindUser('u1');
    });

    test('tracks completed lessons and persists them', () async {
      await learning.completeLesson(math, math.lessons.first);
      await learning.completeLesson(math, math.lessons.first);
      expect(learning.lessonsDone(math), 1);
      expect(learning.totalLessonsDone, 1);
      final reloaded = LearningController(repo, courses);
      await reloaded.bindUser('u1');
      expect(reloaded.lessonsDone(math), 1);
    });

    test('wrong answers enter the mistake book, right ones leave', () async {
      await learning.recordQuiz(math, {'q1': false, 'q2': false, 'q3': true});
      expect(
        learning.mistakes.map((m) => m.question.id),
        unorderedEquals(['q1', 'q2']),
      );
      expect(learning.averagePercent, 33);

      await learning.recordQuiz(math, {'q1': true, 'q2': false});
      expect(learning.mistakes.map((m) => m.question.id), ['q2']);
      expect(learning.attempts, hasLength(2));
      expect(learning.attempts.first.correct, 1); // newest first

      await learning.markMastered(learning.mistakes.single);
      expect(learning.mistakes, isEmpty);
    });

    test('each user has separate records', () async {
      await learning.completeLesson(math, math.lessons.first);
      await learning.bindUser('u2');
      expect(learning.totalLessonsDone, 0);
      await learning.bindUser(null);
      expect(learning.totalLessonsDone, 0);
      await learning.bindUser('u1');
      expect(learning.totalLessonsDone, 1);
    });

    test('recommends unfinished courses first', () async {
      for (final l in math.lessons) {
        await learning.completeLesson(math, l);
      }
      expect(learning.recommended.first.id, isNot('math-fractions'));
      expect(learning.recommended.last.id, 'math-fractions');
    });
  });
}
