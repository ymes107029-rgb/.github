import 'package:ai_learning_app/app.dart';
import 'package:ai_learning_app/core/settings/settings_controller.dart';
import 'package:ai_learning_app/features/auth/auth_controller.dart';
import 'package:ai_learning_app/features/auth/auth_repository.dart';
import 'package:ai_learning_app/features/community/community_controller.dart';
import 'package:ai_learning_app/features/studio/studio_controller.dart';
import 'package:ai_learning_app/features/learning/learning_controller.dart';
import 'package:ai_learning_app/features/learning/learning_record_repository.dart';
import 'package:ai_learning_app/features/profile/profile_screen.dart';
import 'package:ai_learning_app/features/game/game_controller.dart';
import 'package:ai_learning_app/features/game/game_repository.dart';
import 'package:ai_learning_app/features/learning/models.dart';
import 'package:ai_learning_app/features/tutor/tutor_service.dart';
import 'package:ai_learning_app/main.dart' show bindToAuth;

import 'helpers.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(SettingsController, AuthController)> _pump(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  Locale locale = const Locale('en'),
  TutorService? tutor,
}) async {
  // A phone-sized portrait screen.
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final settings = SettingsController(p);
  if (settings.locale == null) await settings.setLocale(locale);
  final auth = AuthController(DevAuthRepository(p));
  final records = LocalLearningRecordRepository(p);
  final courses = starterCourses();
  final learning = LearningController(records, courses);
  final game = GameController(LocalGameRepository(p));
  final community = CommunityController(
    LocalCommunityStore(p),
    loadRecord: records.load,
  );
  final studio = StudioController(LocalStudioStore(p), courses);
  await bindToAuth(auth, learning, game, community, studio);
  await tester.pumpWidget(
    LearningApp(
      settings: settings,
      auth: auth,
      learning: learning,
      game: game,
      tutor: tutor ?? OfflineTutorService(courses),
      community: community,
      studio: studio,
    ),
  );
  await tester.pumpAndSettle();
  return (settings, auth);
}

/// Scrolls [finder] to the middle of its list, clear of bars. Lazily
/// built lists (the profile page) are scrolled until it exists.
Future<void> _center(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
}

class FakeTutor implements TutorService {
  FakeTutor({this.fail, this.verdict});

  final TutorProblem? fail;
  final AiGrade? verdict;
  int calls = 0;
  List<TutorTurn> lastTurns = [];
  CourseLevel? lastStage;

  @override
  bool get isOnline => true;

  @override
  Future<TutorOutcome> ask({
    required List<TutorTurn> turns,
    required CourseLevel stage,
    required Locale locale,
    TutorImage? image,
  }) async {
    calls++;
    lastTurns = turns;
    lastStage = stage;
    if (fail case final f?) return TutorFailed(f);
    return TutorReply('Reply $calls', remaining: 30 - calls);
  }

  @override
  Future<AiGrade?> grade({
    required Question question,
    required String answer,
    required CourseLevel stage,
    required Locale locale,
  }) async => verdict;
}

const _signedIn = {
  'devAuth.user':
      '{"uid":"dev-1","email":"amy@example.com","displayName":"Amy"}',
};

void main() {
  group('login', () {
    testWidgets('rejects invalid input', (tester) async {
      await _pump(tester);
      await tester.enterText(find.byKey(const Key('emailField')), 'nope');
      await tester.enterText(find.byKey(const Key('passwordField')), '123');
      await tester.tap(find.byKey(const Key('submitButton')));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a valid email'), findsOneWidget);
      expect(
        find.text('Password must be at least 8 characters'),
        findsOneWidget,
      );
    });

    testWidgets('register then shows greeting and 5 tabs', (tester) async {
      await _pump(tester);
      await tester.tap(find.text('No account yet? Create one'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('nameField')), 'Amy');
      await tester.enterText(
        find.byKey(const Key('emailField')),
        'amy@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('passwordField')),
        'password123',
      );
      await tester.tap(find.byKey(const Key('submitButton')));
      await tester.pumpAndSettle();

      expect(find.text('Hi, Amy!'), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(5));
    });

    testWidgets('never stores the password', (tester) async {
      await _pump(tester);
      await tester.enterText(
        find.byKey(const Key('emailField')),
        'amy@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('passwordField')),
        'secret-pass-99',
      );
      await tester.tap(find.byKey(const Key('submitButton')));
      await tester.pumpAndSettle();
      final p = await SharedPreferences.getInstance();
      for (final k in p.getKeys()) {
        expect('${p.get(k)}', isNot(contains('secret-pass-99')));
      }
    });
  });

  group('signed in', () {
    testWidgets('offline tutor suggests related lessons', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.byKey(const Key('tutorEntry')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('tutorInput')), '異分母分數怎麼相加？');
      await tester.tap(find.byKey(const Key('tutorSend')));
      await tester.pumpAndSettle();
      expect(find.textContaining('offline'), findsOneWidget);
      final chip = find.byKey(const Key('suggest-math-fractions-2'));
      expect(chip, findsOneWidget);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.text('Mark as complete'), findsOneWidget);
    });

    testWidgets('offline tutor with no match says so', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.byKey(const Key('tutorEntry')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('tutorInput')), 'zzz qqq');
      await tester.tap(find.byKey(const Key('tutorSend')));
      await tester.pumpAndSettle();
      expect(find.textContaining('no lesson matched'), findsOneWidget);
    });

    testWidgets('courses tab lists the seven domains', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.text('Courses').last);
      await tester.pumpAndSettle();
      for (final name in [
        'Math',
        'Languages',
        'Science',
        'Social Studies',
        'Information Technology',
        'Arts & Life',
        'Professional Skills',
      ]) {
        expect(find.text(name), findsWidgets, reason: name);
      }
    });

    testWidgets('theme and language can be switched and persist', (
      tester,
    ) async {
      final (settings, _) = await _pump(tester, prefs: _signedIn);
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();

      await _center(tester, find.text('Dark'));
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(settings.themeMode, ThemeMode.dark);

      await _center(tester, find.byKey(const Key('languageTile')));
      await tester.tap(find.byKey(const Key('languageTile')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('繁體中文'));
      await tester.pumpAndSettle();
      expect(find.text('個人資料'), findsWidgets);
      expect(find.text('首頁'), findsOneWidget);

      final p = await SharedPreferences.getInstance();
      expect(p.getString('settings.themeMode'), 'dark');
      expect(p.getString('settings.locale'), 'zh-Hant-TW');
    });

    testWidgets('sign out returns to login', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('signOut')),
        100,
        scrollable: find.descendant(
          of: find.byType(ProfileScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await _center(tester, find.byKey(const Key('signOut')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('signOut')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('submitButton')), findsOneWidget);
    });
  });

  group('learning flow', () {
    testWidgets('study lessons, take quiz, review mistakes', (tester) async {
      await _pump(tester, prefs: _signedIn);

      await tester.tap(find.text('Courses').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('domain-math')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('course-math-fractions')));
      await tester.pumpAndSettle();
      expect(find.text('Lessons · Lessons 0/3'), findsOneWidget);

      // Read all three lessons in a row.
      await tester.tap(find.byKey(const Key('lesson-what-is-fraction')));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await _center(tester, find.byKey(const Key('completeLesson')));
        await tester.tap(find.byKey(const Key('completeLesson')));
        await tester.pumpAndSettle();
      }
      expect(find.text('Lessons · Lessons 3/3'), findsOneWidget);

      // Quiz: q1 right, q2 wrong, q3 right, q4 wrong, q5 self-checked right.
      await tester.tap(find.byKey(const Key('startQuiz')));
      await tester.pumpAndSettle();
      Future<void> action() async {
        await _center(tester, find.byKey(const Key('quizAction')));
        await tester.tap(find.byKey(const Key('quizAction')));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(const Key('option-1')));
      await tester.pumpAndSettle();
      await action(); // check
      expect(find.text('Correct!'), findsOneWidget);
      await action(); // next

      await tester.enterText(find.byKey(const Key('answerField')), '2/5');
      await tester.pumpAndSettle();
      await action();
      expect(find.text('Not quite'), findsOneWidget);
      expect(find.textContaining('5/6'), findsWidgets);
      await action();

      await tester.enterText(find.byKey(const Key('answerField')), '２／５');
      await tester.pumpAndSettle();
      await action();
      expect(find.text('Correct!'), findsOneWidget);
      await action();

      await tester.tap(find.byKey(const Key('option-0')));
      await tester.pumpAndSettle();
      await action();
      await action();

      await tester.enterText(find.byKey(const Key('answerField')), '每份大小不同');
      await tester.pumpAndSettle();
      await action(); // reveal reference
      expect(find.text('Reference answer'), findsOneWidget);
      await _center(tester, find.byKey(const Key('selfGotIt')));
      await tester.tap(find.byKey(const Key('selfGotIt')));
      await tester.pumpAndSettle();
      await action(); // finish

      expect(find.text('3 / 5 correct'), findsOneWidget);
      await _center(tester, find.byKey(const Key('backToCourse')));
      await tester.tap(find.byKey(const Key('backToCourse')));
      await tester.pumpAndSettle();

      // Profile shows stats and the two mistakes.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      expect(find.text('60%'), findsOneWidget);
      await tester.tap(find.byKey(const Key('mistakeBookTile')));
      await tester.pumpAndSettle();
      expect(find.textContaining('1/2 + 1/3'), findsOneWidget);
      await tester.tap(find.byKey(const Key('mastered-math-fractions-q2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('mastered-math-fractions-q4')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mistakesEmpty')), findsOneWidget);
    });

    testWidgets('home shows real progress', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.scrollUntilVisible(
        find.byKey(const Key('progressSummary')),
        100,
      );
      expect(find.text('0 of 11 lessons completed'), findsOneWidget);
    });

    testWidgets('empty domain shows coming soon', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.text('Courses').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('domain-arts')));
      await tester.pumpAndSettle();
      expect(
        find.text('Courses for this subject are coming soon.'),
        findsOneWidget,
      );
    });
  });

  group('game', () {
    testWidgets('check-in rewards and shows a message', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.scrollUntilVisible(
        find.byKey(const Key('checkInButton')),
        100,
      );
      await tester.tap(find.byKey(const Key('checkInButton')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('rewardSnack')), findsOneWidget);
      expect(find.textContaining('+10 coins'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('checkInButton')),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Checked in today'), findsOneWidget);
    });

    testWidgets('earn coins in a lesson, then buy and use an item', (
      tester,
    ) async {
      await _pump(tester, prefs: {..._signedIn, 'game.dev-1': '{"coins": 45}'});
      await tester.tap(find.text('Shop').last);
      await tester.pumpAndSettle();
      await _center(tester, find.text('Room decor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Room decor'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('buy-decor-plant')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmBuy')));
      await tester.pumpAndSettle();
      expect(find.text('Purchased Potted plant!'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('coinBalance')),
          matching: find.text('5'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('equip-decor-plant')));
      await tester.pumpAndSettle();

      // Too expensive: no purchase.
      await tester.tap(find.byKey(const Key('buy-decor-bookshelf')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmBuy')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Not enough'), findsOneWidget);

      await tester.tap(find.byKey(const Key('openRoom')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('place-decor-plant')), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
    });

    testWidgets('growth screen shows level and achievements', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.byKey(const Key('levelCard')));
      await tester.pumpAndSettle();
      expect(find.text('Lv 1'), findsWidgets);
      expect(find.text('Daily challenge'), findsOneWidget);
      expect(find.text('Achievements  0/9'), findsOneWidget);
    });
  });

  group('online tutor', () {
    testWidgets('replies, keeps history, shows disclaimer and quota', (
      tester,
    ) async {
      final fake = FakeTutor();
      await _pump(tester, prefs: _signedIn, tutor: fake);
      await tester.tap(find.byKey(const Key('tutorEntry')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('tutorInput')),
        'What is 1/2 + 1/3?',
      );
      await tester.tap(find.byKey(const Key('tutorSend')));
      await tester.pumpAndSettle();
      expect(find.text('Reply 1'), findsOneWidget);
      expect(find.textContaining('AI can make mistakes'), findsOneWidget);
      expect(find.textContaining('29 AI questions left today'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('tutorInput')), 'Why?');
      await tester.tap(find.byKey(const Key('tutorSend')));
      await tester.pumpAndSettle();
      expect(fake.lastTurns.map((t) => t.text), [
        'What is 1/2 + 1/3?',
        'Reply 1',
        'Why?',
      ]);
      expect(fake.lastStage, CourseLevel.elementary);
    });

    testWidgets('quota exhausted shows a friendly message', (tester) async {
      await _pump(
        tester,
        prefs: _signedIn,
        tutor: FakeTutor(fail: TutorProblem.quota),
      );
      await tester.tap(find.byKey(const Key('tutorEntry')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('tutorInput')), 'hi');
      await tester.tap(find.byKey(const Key('tutorSend')));
      await tester.pumpAndSettle();
      expect(find.textContaining("used today's AI questions"), findsOneWidget);
    });

    testWidgets('learner stage setting reaches the tutor', (tester) async {
      final fake = FakeTutor();
      await _pump(tester, prefs: _signedIn, tutor: fake);
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      await _center(tester, find.byKey(const Key('stageDropdown')));
      await tester.tap(find.byKey(const Key('stageDropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Senior high').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('AI Tutor').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('tutorInput')), 'hi');
      await tester.tap(find.byKey(const Key('tutorSend')));
      await tester.pumpAndSettle();
      expect(fake.lastStage, CourseLevel.senior);
    });

    Future<void> openLastQuestion(WidgetTester tester) async {
      // Science quiz: q1-q3 auto-graded, q4 is an open question.
      await tester.tap(find.text('Courses').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('domain-science')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('course-science-water-states')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('startQuiz')));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        if (i == 1) {
          await tester.enterText(find.byKey(const Key('answerField')), '100');
        } else {
          await tester.tap(find.byKey(const Key('option-0')));
        }
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('quizAction')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('quizAction')));
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byKey(const Key('answerField')), '水吸熱蒸發了');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quizAction')));
      await tester.pumpAndSettle();
    }

    testWidgets('open answers are graded by the AI', (tester) async {
      await _pump(
        tester,
        prefs: _signedIn,
        tutor: FakeTutor(
          verdict: const AiGrade(correct: true, feedback: 'Nice!'),
        ),
      );
      await openLastQuestion(tester);
      expect(find.byKey(const Key('aiFeedback')), findsOneWidget);
      expect(find.text('Correct!'), findsOneWidget);
      expect(find.byKey(const Key('selfGotIt')), findsNothing);
    });

    testWidgets('AI grading unavailable falls back to self-check', (
      tester,
    ) async {
      await _pump(tester, prefs: _signedIn, tutor: FakeTutor());
      await openLastQuestion(tester);
      expect(find.text('Reference answer'), findsOneWidget);
      expect(find.byKey(const Key('selfGotIt')), findsOneWidget);
    });

    testWidgets('mistake book can ask the AI about a question', (tester) async {
      final fake = FakeTutor();
      await _pump(
        tester,
        prefs: {
          ..._signedIn,
          'learning.dev-1': '{"mistakes":["math-fractions/q2"]}',
        },
        tutor: fake,
      );
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('mistakeBookTile')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('askAi-math-fractions-q2')));
      await tester.pumpAndSettle();
      expect(fake.lastTurns.single.text, contains('1/2 + 1/3'));
      expect(fake.lastTurns.single.text, contains('5/6'));
      expect(find.text('Reply 1'), findsOneWidget);
    });
  });

  group('community and roles', () {
    /// Opens the Profile tab scrolled to the top.
    Future<void> openProfile(WidgetTester tester) async {
      // Earlier notices would cover the bottom of the page.
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
          .clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      final list = find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(list).position.jumpTo(0);
      await tester.pumpAndSettle();
    }

    Future<void> openProfileItem(WidgetTester tester, String key) async {
      await openProfile(tester);
      await _center(tester, find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    Future<void> setRole(WidgetTester tester, String label) async {
      await openProfile(tester);
      await _center(tester, find.byKey(const Key('roleDropdown')));
      await tester.tap(find.byKey(const Key('roleDropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).hitTestable().last);
      await tester.pumpAndSettle();
    }

    Future<void> register(WidgetTester tester, String name) async {
      await tester.tap(find.text('No account yet? Create one'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('nameField')), name);
      await tester.enterText(
        find.byKey(const Key('emailField')),
        '${name.toLowerCase()}@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('passwordField')),
        'password123',
      );
      await tester.tap(find.byKey(const Key('submitButton')));
      await tester.pumpAndSettle();
    }

    Future<void> signInAs(WidgetTester tester, String name) async {
      await openProfile(tester);
      await _center(tester, find.byKey(const Key('signOut')));
      await tester.tap(find.byKey(const Key('signOut')));
      await tester.pumpAndSettle();
      await register(tester, name);
    }

    testWidgets('post, reply and like in the forum', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.byKey(const Key('communityEntry')));
      await tester.pumpAndSettle();
      expect(find.text('No posts yet. Start the conversation!'), findsOne);

      await tester.tap(find.byKey(const Key('newPost')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('postTitle')), 'Fractions');
      await tester.enterText(
        find.byKey(const Key('postBody')),
        'Call me 0912345678',
      );
      await tester.tap(find.byKey(const Key('postSubmit')));
      await tester.pumpAndSettle();
      expect(find.textContaining('For your safety'), findsOne);

      await tester.enterText(
        find.byKey(const Key('postBody')),
        'How do I add 1/2 and 1/3?',
      );
      await tester.tap(find.byKey(const Key('postSubmit')));
      await tester.pumpAndSettle();
      expect(find.text('Fractions'), findsOne);

      await tester.tap(find.text('Fractions'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('replyField')), 'Use 6!');
      await tester.tap(find.byKey(const Key('replySend')));
      await tester.pumpAndSettle();
      expect(find.text('Use 6!'), findsOne);
      expect(find.text('1 reply'), findsOne);
      await tester.tap(find.byKey(const Key('likeButton')));
      await tester.pumpAndSettle();
      final chip = tester.widget<FilterChip>(
        find.byKey(const Key('likeButton')),
      );
      expect(chip.selected, isTrue);
    });

    testWidgets('teacher course goes live after admin approval', (
      tester,
    ) async {
      await _pump(tester, prefs: _signedIn);
      expect(find.byKey(const Key('studioTile')), findsNothing);
      await setRole(tester, 'Teacher');
      await openProfileItem(tester, 'studioTile');

      await tester.tap(find.byKey(const Key('newCourse')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('courseTitle')),
        'Solar terms',
      );
      await tester.enterText(
        find.byKey(const Key('courseSummary')),
        'The 24 solar terms',
      );
      await tester.tap(find.byKey(const Key('addLesson')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('lessonTitle')), 'Spring');
      await tester.enterText(
        find.byKey(const Key('lessonBody')),
        'Spring begins the year.',
      );
      await tester.tap(find.byKey(const Key('lessonSave')));
      await tester.pumpAndSettle();
      await _center(tester, find.byKey(const Key('addQuestion')));
      await tester.tap(find.byKey(const Key('addQuestion')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fill in'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('qPrompt')), '1 + 1 = ?');
      await tester.enterText(find.byKey(const Key('qAnswers')), '2, two');
      await tester.tap(find.byKey(const Key('qSave')));
      await tester.pumpAndSettle();
      await _center(tester, find.byKey(const Key('submitCourse')));
      await tester.tap(find.byKey(const Key('submitCourse')));
      await tester.pumpAndSettle();
      expect(find.text('Waiting for review'), findsOne);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await setRole(tester, 'Administrator');
      await openProfileItem(tester, 'adminTile');
      await tester.tap(find.byKey(const Key('tabReview')));
      await tester.pumpAndSettle();
      expect(find.text('Solar terms'), findsOne);
      await tester.tap(find.widgetWithText(FilledButton, 'Approve'));
      await tester.pumpAndSettle();

      expect(find.text('No courses waiting for review.'), findsOne);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Courses').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('domain-math')));
      await tester.pumpAndSettle();
      expect(find.text('Solar terms'), findsOne);
    });

    testWidgets('friends can chat after accepting a request', (tester) async {
      await _pump(tester);
      await register(tester, 'Amy');
      await openProfileItem(tester, 'communityTile');
      await tester.tap(find.byKey(const Key('tabFriends')));
      await tester.pumpAndSettle();
      final amyCode = tester
          .widget<SelectableText>(find.byKey(const Key('myCode')))
          .data!;
      await tester.pageBack();
      await tester.pumpAndSettle();

      await signInAs(tester, 'Ben');
      await openProfileItem(tester, 'communityTile');
      await tester.tap(find.byKey(const Key('tabFriends')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('addFriend')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('codeField')), amyCode);
      await tester.tap(find.byKey(const Key('codeConfirm')));
      await tester.pumpAndSettle();
      expect(find.text('Friend request sent.'), findsOne);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Back to Amy, who accepts and writes.
      await signInAs(tester, 'Amy');
      await openProfileItem(tester, 'communityTile');
      await tester.tap(find.byKey(const Key('tabFriends')));
      await tester.pumpAndSettle();
      expect(find.text('Ben'), findsOne);
      await tester.tap(find.byIcon(Icons.check_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ben'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('chatField')), 'Study?');
      await tester.tap(find.byKey(const Key('chatSend')));
      await tester.pumpAndSettle();
      expect(find.text('Study?'), findsOne);
    });

    testWidgets('parent sees a linked child after approval', (tester) async {
      await _pump(tester);
      await register(tester, 'Amy');
      await openProfileItem(tester, 'familyTile');
      final code = tester
          .widget<SelectableText>(find.byKey(const Key('myCode')))
          .data!;
      await tester.pageBack();
      await tester.pumpAndSettle();

      await signInAs(tester, 'Mom');
      await setRole(tester, 'Parent');
      await openProfileItem(tester, 'familyTile');
      await tester.tap(find.byKey(const Key('linkChild')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('codeField')), code);
      await tester.tap(find.byKey(const Key('codeConfirm')));
      await tester.pumpAndSettle();
      expect(find.text('Waiting for your child to approve.'), findsOne);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await signInAs(tester, 'Amy');
      await openProfileItem(tester, 'familyTile');
      await tester.tap(find.byKey(const Key('approveParent')));
      await tester.pumpAndSettle();
      expect(find.text('Linked parent'), findsOne);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await signInAs(tester, 'Mom');
      await openProfileItem(tester, 'familyTile');
      expect(find.byKey(const Key('childSummary')), findsOne);
      expect(find.byKey(const Key('childChat')), findsOne);
    });
  });

  group('notifications, about and account', () {
    testWidgets('inbox shows reminders and respects settings', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.byKey(const Key('inboxButton')));
      await tester.pumpAndSettle();
      expect(find.text("You haven't finished today's learning yet."), findsOne);
      await tester.tap(find.byKey(const Key('notifySettings')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reminderTime')), findsOne);
      await tester.tap(find.byKey(const Key('notify-daily')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reminderTime')), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('All caught up!'), findsOne);
    });

    testWidgets('policies open and feedback reaches the admin', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      await _center(tester, find.byKey(const Key('aboutTile')));
      await tester.tap(find.byKey(const Key('aboutTile')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('privacyTile')));
      await tester.pumpAndSettle();
      expect(find.text('Privacy policy'), findsWidgets);
      expect(find.textContaining('Children and parents'), findsOne);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('feedbackTile')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('feedbackBody')),
        'The quiz button is hard to find',
      );
      await tester.tap(find.byKey(const Key('feedbackSend')));
      await tester.pumpAndSettle();
      final p = await SharedPreferences.getInstance();
      expect(
        p.getString(LocalCommunityStore.key),
        contains('The quiz button is hard to find'),
      );
    });

    testWidgets('deleting the account erases data and signs out', (
      tester,
    ) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.byKey(const Key('checkInButton')));
      await tester.pumpAndSettle();
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
          .clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      await _center(tester, find.byKey(const Key('deleteAccount')));
      await tester.tap(find.byKey(const Key('deleteAccount')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmDelete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('submitButton')), findsOne);
      final p = await SharedPreferences.getInstance();
      expect(p.getKeys().where((k) => k.contains('dev-1')), isEmpty);
      expect(p.getString(LocalCommunityStore.key), isNot(contains('dev-1')));
    });
  });

  group('resolveAppLocale', () {
    test('maps Chinese variants to the right script', () {
      String tag(Locale l) => resolveAppLocale(l).toLanguageTag();
      expect(tag(const Locale('zh', 'TW')), 'zh-Hant-TW');
      expect(tag(const Locale('zh', 'HK')), 'zh-Hant-TW');
      expect(tag(const Locale('zh', 'CN')), 'zh-Hans-CN');
      expect(
        tag(const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans')),
        'zh-Hans-CN',
      );
      expect(tag(const Locale('ja', 'JP')), 'ja');
      expect(tag(const Locale('ko')), 'ko');
      expect(tag(const Locale('fr')), 'zh-Hant-TW');
    });
  });
}
