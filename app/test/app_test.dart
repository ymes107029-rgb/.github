import 'package:ai_learning_app/app.dart';
import 'package:ai_learning_app/core/settings/settings_controller.dart';
import 'package:ai_learning_app/features/auth/auth_controller.dart';
import 'package:ai_learning_app/features/auth/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(SettingsController, AuthController)> _pump(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  Locale locale = const Locale('en'),
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final settings = SettingsController(p);
  if (settings.locale == null) await settings.setLocale(locale);
  final auth = AuthController(DevAuthRepository(p));
  await tester.pumpWidget(LearningApp(settings: settings, auth: auth));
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

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(settings.themeMode, ThemeMode.dark);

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
      await tester.tap(find.byKey(const Key('signOut')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('submitButton')), findsOneWidget);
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
