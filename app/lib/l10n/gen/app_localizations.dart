import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('ko'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Learning'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navCourses.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get navCourses;

  /// No description provided for @navTutor.
  ///
  /// In en, this message translates to:
  /// **'AI Tutor'**
  String get navTutor;

  /// No description provided for @navShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get navShop;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}!'**
  String greeting(String name);

  /// No description provided for @dailyLearning.
  ///
  /// In en, this message translates to:
  /// **'Today\'s learning'**
  String get dailyLearning;

  /// No description provided for @dailyLearningDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep your streak going with a short lesson.'**
  String get dailyLearningDesc;

  /// No description provided for @aiTutorEntry.
  ///
  /// In en, this message translates to:
  /// **'Ask your AI tutor'**
  String get aiTutorEntry;

  /// No description provided for @aiTutorEntryDesc.
  ///
  /// In en, this message translates to:
  /// **'Ask by text, photo or voice'**
  String get aiTutorEntryDesc;

  /// No description provided for @recommendedCourses.
  ///
  /// In en, this message translates to:
  /// **'Recommended courses'**
  String get recommendedCourses;

  /// No description provided for @learningProgress.
  ///
  /// In en, this message translates to:
  /// **'Learning progress'**
  String get learningProgress;

  /// No description provided for @dailyCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Daily check-in'**
  String get dailyCheckIn;

  /// No description provided for @checkInAction.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get checkInAction;

  /// No description provided for @checkInDone.
  ///
  /// In en, this message translates to:
  /// **'Checked in today'**
  String get checkInDone;

  /// No description provided for @popularQuizzes.
  ///
  /// In en, this message translates to:
  /// **'Popular quizzes'**
  String get popularQuizzes;

  /// No description provided for @leaderboard.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboard;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @coursesTitle.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get coursesTitle;

  /// No description provided for @domainMath.
  ///
  /// In en, this message translates to:
  /// **'Math'**
  String get domainMath;

  /// No description provided for @domainLanguage.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get domainLanguage;

  /// No description provided for @domainScience.
  ///
  /// In en, this message translates to:
  /// **'Science'**
  String get domainScience;

  /// No description provided for @domainSocial.
  ///
  /// In en, this message translates to:
  /// **'Social Studies'**
  String get domainSocial;

  /// No description provided for @domainIT.
  ///
  /// In en, this message translates to:
  /// **'Information Technology'**
  String get domainIT;

  /// No description provided for @domainArts.
  ///
  /// In en, this message translates to:
  /// **'Arts & Life'**
  String get domainArts;

  /// No description provided for @domainProfessional.
  ///
  /// In en, this message translates to:
  /// **'Professional Skills'**
  String get domainProfessional;

  /// No description provided for @tutorWelcome.
  ///
  /// In en, this message translates to:
  /// **'Hi! I\'m your AI tutor. What would you like to learn today?'**
  String get tutorWelcome;

  /// No description provided for @tutorInputHint.
  ///
  /// In en, this message translates to:
  /// **'Type your question…'**
  String get tutorInputHint;

  /// No description provided for @tutorNotConnected.
  ///
  /// In en, this message translates to:
  /// **'The AI service is not connected yet. It will be added in Phase 4 through a secure backend.'**
  String get tutorNotConnected;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @shopTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shopTitle;

  /// No description provided for @coins.
  ///
  /// In en, this message translates to:
  /// **'Coins'**
  String get coins;

  /// No description provided for @diamonds.
  ///
  /// In en, this message translates to:
  /// **'Diamonds'**
  String get diamonds;

  /// No description provided for @shopNotice.
  ///
  /// In en, this message translates to:
  /// **'Items are decorations and rewards only. They never give an advantage in tests.'**
  String get shopNotice;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get languageSystem;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get login;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get register;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'No account yet? Create one'**
  String get noAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get haveAccount;

  /// No description provided for @errEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get errEmailInvalid;

  /// No description provided for @errPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get errPasswordShort;

  /// No description provided for @errNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get errNameRequired;

  /// No description provided for @errAuthFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Please try again.'**
  String get errAuthFailed;

  /// No description provided for @devAuthNotice.
  ///
  /// In en, this message translates to:
  /// **'Development mode: accounts are kept on this device only until Firebase is connected.'**
  String get devAuthNotice;

  /// No description provided for @lessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get lessons;

  /// No description provided for @quiz.
  ///
  /// In en, this message translates to:
  /// **'Quiz'**
  String get quiz;

  /// No description provided for @startQuiz.
  ///
  /// In en, this message translates to:
  /// **'Start quiz'**
  String get startQuiz;

  /// No description provided for @lessonCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 lesson} other{{count} lessons}}'**
  String lessonCount(int count);

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutes(int count);

  /// No description provided for @markComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark as complete'**
  String get markComplete;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @nextLesson.
  ///
  /// In en, this message translates to:
  /// **'Next lesson'**
  String get nextLesson;

  /// No description provided for @questionProgress.
  ///
  /// In en, this message translates to:
  /// **'Question {current} of {total}'**
  String questionProgress(int current, int total);

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get submit;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'See results'**
  String get finish;

  /// No description provided for @correct.
  ///
  /// In en, this message translates to:
  /// **'Correct!'**
  String get correct;

  /// No description provided for @incorrect.
  ///
  /// In en, this message translates to:
  /// **'Not quite'**
  String get incorrect;

  /// No description provided for @correctAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get correctAnswer;

  /// No description provided for @explanation.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get explanation;

  /// No description provided for @referenceAnswer.
  ///
  /// In en, this message translates to:
  /// **'Reference answer'**
  String get referenceAnswer;

  /// No description provided for @selfCheckPrompt.
  ///
  /// In en, this message translates to:
  /// **'Compare with the reference answer. Did you get it?'**
  String get selfCheckPrompt;

  /// No description provided for @iGotIt.
  ///
  /// In en, this message translates to:
  /// **'Yes, I got it'**
  String get iGotIt;

  /// No description provided for @notYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get notYet;

  /// No description provided for @answerHint.
  ///
  /// In en, this message translates to:
  /// **'Type your answer'**
  String get answerHint;

  /// No description provided for @quizResult.
  ///
  /// In en, this message translates to:
  /// **'Quiz results'**
  String get quizResult;

  /// No description provided for @scoreLabel.
  ///
  /// In en, this message translates to:
  /// **'{correct} / {total} correct'**
  String scoreLabel(int correct, int total);

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @backToCourse.
  ///
  /// In en, this message translates to:
  /// **'Back to course'**
  String get backToCourse;

  /// No description provided for @mistakeBook.
  ///
  /// In en, this message translates to:
  /// **'Mistake book'**
  String get mistakeBook;

  /// No description provided for @mistakeBookEmpty.
  ///
  /// In en, this message translates to:
  /// **'No mistakes to review. Great job!'**
  String get mistakeBookEmpty;

  /// No description provided for @mastered.
  ///
  /// In en, this message translates to:
  /// **'I\'ve got it now'**
  String get mastered;

  /// No description provided for @noCoursesYet.
  ///
  /// In en, this message translates to:
  /// **'Courses for this subject are coming soon.'**
  String get noCoursesYet;

  /// No description provided for @statsLessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons done'**
  String get statsLessons;

  /// No description provided for @statsQuizzes.
  ///
  /// In en, this message translates to:
  /// **'Quizzes taken'**
  String get statsQuizzes;

  /// No description provided for @statsAverage.
  ///
  /// In en, this message translates to:
  /// **'Average score'**
  String get statsAverage;

  /// No description provided for @quizHistory.
  ///
  /// In en, this message translates to:
  /// **'Quiz history'**
  String get quizHistory;

  /// No description provided for @quizHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No quizzes yet.'**
  String get quizHistoryEmpty;

  /// No description provided for @levelElementary.
  ///
  /// In en, this message translates to:
  /// **'Elementary'**
  String get levelElementary;

  /// No description provided for @levelJunior.
  ///
  /// In en, this message translates to:
  /// **'Junior high'**
  String get levelJunior;

  /// No description provided for @levelSenior.
  ///
  /// In en, this message translates to:
  /// **'Senior high'**
  String get levelSenior;

  /// No description provided for @levelAdult.
  ///
  /// In en, this message translates to:
  /// **'Adult'**
  String get levelAdult;

  /// No description provided for @courseProgress.
  ///
  /// In en, this message translates to:
  /// **'Lessons {done}/{total}'**
  String courseProgress(int done, int total);

  /// No description provided for @progressSummary.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} lessons completed'**
  String progressSummary(int done, int total);

  /// No description provided for @contentLanguageNote.
  ///
  /// In en, this message translates to:
  /// **'Starter lessons are in Traditional Chinese for now.'**
  String get contentLanguageNote;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja', 'ko', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hans':
            return AppLocalizationsZhHans();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
