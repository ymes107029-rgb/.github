// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'AI Learning';

  @override
  String get navHome => 'Home';

  @override
  String get navCourses => 'Courses';

  @override
  String get navTutor => 'AI Tutor';

  @override
  String get navShop => 'Shop';

  @override
  String get navProfile => 'Profile';

  @override
  String greeting(String name) {
    return 'Hi, $name!';
  }

  @override
  String get dailyLearning => 'Today\'s learning';

  @override
  String get dailyLearningDesc => 'Keep your streak going with a short lesson.';

  @override
  String get aiTutorEntry => 'Ask your AI tutor';

  @override
  String get aiTutorEntryDesc => 'Ask by text, photo or voice';

  @override
  String get recommendedCourses => 'Recommended courses';

  @override
  String get learningProgress => 'Learning progress';

  @override
  String get dailyCheckIn => 'Daily check-in';

  @override
  String get checkInAction => 'Check in';

  @override
  String get checkInDone => 'Checked in today';

  @override
  String get popularQuizzes => 'Popular quizzes';

  @override
  String get leaderboard => 'Leaderboard';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get coursesTitle => 'Courses';

  @override
  String get domainMath => 'Math';

  @override
  String get domainLanguage => 'Languages';

  @override
  String get domainScience => 'Science';

  @override
  String get domainSocial => 'Social Studies';

  @override
  String get domainIT => 'Information Technology';

  @override
  String get domainArts => 'Arts & Life';

  @override
  String get domainProfessional => 'Professional Skills';

  @override
  String get tutorWelcome =>
      'Hi! I\'m your AI tutor. What would you like to learn today?';

  @override
  String get tutorInputHint => 'Type your question…';

  @override
  String get tutorNotConnected =>
      'The AI service is not connected yet. It will be added in Phase 4 through a secure backend.';

  @override
  String get send => 'Send';

  @override
  String get shopTitle => 'Shop';

  @override
  String get coins => 'Coins';

  @override
  String get diamonds => 'Diamonds';

  @override
  String get shopNotice =>
      'Items are decorations and rewards only. They never give an advantage in tests.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'Follow system';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Follow system';

  @override
  String get signOut => 'Sign out';

  @override
  String get login => 'Sign in';

  @override
  String get register => 'Create account';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get displayName => 'Display name';

  @override
  String get noAccount => 'No account yet? Create one';

  @override
  String get haveAccount => 'Already have an account? Sign in';

  @override
  String get errEmailInvalid => 'Please enter a valid email';

  @override
  String get errPasswordShort => 'Password must be at least 8 characters';

  @override
  String get errNameRequired => 'Please enter a name';

  @override
  String get errAuthFailed => 'Sign-in failed. Please try again.';

  @override
  String get devAuthNotice =>
      'Development mode: accounts are kept on this device only until Firebase is connected.';
}
