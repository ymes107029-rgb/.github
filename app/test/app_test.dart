import 'package:ai_learning_app/app.dart';
import 'package:ai_learning_app/core/settings/settings_controller.dart';
import 'package:ai_learning_app/features/auth/auth_controller.dart';
import 'package:ai_learning_app/features/auth/auth_repository.dart';
import 'package:ai_learning_app/features/learning/learning_controller.dart';
import 'package:ai_learning_app/features/learning/learning_record_repository.dart';
import 'package:ai_learning_app/features/profile/profile_screen.dart';
import 'package:ai_learning_app/features/game/game_controller.dart';
import 'package:ai_learning_app/features/game/game_repository.dart';
import 'package:ai_learning_app/main.dart' show bindToAuth;

import 'helpers.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(SettingsController, AuthController)> _pump(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  Locale locale = const Locale('en'),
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
  final learning = LearningController(
    LocalLearningRecordRepository(p),
    starterCourses(),
  );
  final game = GameController(LocalGameRepository(p));
  await bindToAuth(auth, learning, game);
  await tester.pumpWidget(
    LearningApp(settings: settings, auth: auth, learning: learning, game: game),
  );
  await tester.pumpAndSettle();
  return (settings, auth);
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
    testWidgets('home AI tutor card opens the tutor tab', (tester) async {
      await _pump(tester, prefs: _signedIn);
      await tester.tap(find.byKey(const Key('tutorEntry')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('tutorInput')), '1+1?');
      await tester.tap(find.byKey(const Key('tutorSend')));
      await tester.pumpAndSettle();
      expect(find.text('1+1?'), findsOneWidget);
      expect(find.textContaining('not connected yet'), findsOneWidget);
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

      await tester.ensureVisible(find.text('Dark'));
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(settings.themeMode, ThemeMode.dark);

      await tester.ensureVisible(find.byKey(const Key('languageTile')));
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
      await tester.ensureVisible(find.byKey(const Key('signOut')));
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
        await tester.ensureVisible(find.byKey(const Key('completeLesson')));
        await tester.tap(find.byKey(const Key('completeLesson')));
        await tester.pumpAndSettle();
      }
      expect(find.text('Lessons · Lessons 3/3'), findsOneWidget);

      // Quiz: q1 right, q2 wrong, q3 right, q4 wrong, q5 self-checked right.
      await tester.tap(find.byKey(const Key('startQuiz')));
      await tester.pumpAndSettle();
      Future<void> action() async {
        await tester.ensureVisible(find.byKey(const Key('quizAction')));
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
      await tester.ensureVisible(find.byKey(const Key('selfGotIt')));
      await tester.tap(find.byKey(const Key('selfGotIt')));
      await tester.pumpAndSettle();
      await action(); // finish

      expect(find.text('3 / 5 correct'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('backToCourse')));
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
      await tester.ensureVisible(find.text('Room decor'));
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
