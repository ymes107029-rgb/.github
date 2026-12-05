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

  /// No description provided for @levelLabel.
  ///
  /// In en, this message translates to:
  /// **'Lv {level}'**
  String levelLabel(int level);

  /// No description provided for @xpProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} / {needed} XP'**
  String xpProgress(int current, int needed);

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count}-day streak'**
  String streakDays(int count);

  /// No description provided for @rewardXp.
  ///
  /// In en, this message translates to:
  /// **'+{amount} XP'**
  String rewardXp(int amount);

  /// No description provided for @rewardCoins.
  ///
  /// In en, this message translates to:
  /// **'+{amount} coins'**
  String rewardCoins(int amount);

  /// No description provided for @rewardDiamonds.
  ///
  /// In en, this message translates to:
  /// **'+{amount} diamonds'**
  String rewardDiamonds(int amount);

  /// No description provided for @levelUp.
  ///
  /// In en, this message translates to:
  /// **'Level up! You\'re now Lv {level}'**
  String levelUp(int level);

  /// No description provided for @achievementUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Achievement unlocked: {name}'**
  String achievementUnlocked(String name);

  /// No description provided for @achievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get achievements;

  /// No description provided for @myProgress.
  ///
  /// In en, this message translates to:
  /// **'My growth'**
  String get myProgress;

  /// No description provided for @dailyChallenge.
  ///
  /// In en, this message translates to:
  /// **'Daily challenge'**
  String get dailyChallenge;

  /// No description provided for @dailyChallengeDesc.
  ///
  /// In en, this message translates to:
  /// **'Finish 1 lesson and 1 quiz today'**
  String get dailyChallengeDesc;

  /// No description provided for @weeklyChallenge.
  ///
  /// In en, this message translates to:
  /// **'Weekly challenge'**
  String get weeklyChallenge;

  /// No description provided for @weeklyChallengeDesc.
  ///
  /// In en, this message translates to:
  /// **'Finish 5 lessons this week'**
  String get weeklyChallengeDesc;

  /// No description provided for @claim.
  ///
  /// In en, this message translates to:
  /// **'Claim'**
  String get claim;

  /// No description provided for @claimed.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get claimed;

  /// No description provided for @progressCount.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total}'**
  String progressCount(int done, int total);

  /// No description provided for @locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// No description provided for @buy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get buy;

  /// No description provided for @owned.
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get owned;

  /// No description provided for @equip.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get equip;

  /// No description provided for @equipped.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get equipped;

  /// No description provided for @buyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Buy {item} for {price}?'**
  String buyConfirm(String item, String price);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @notEnough.
  ///
  /// In en, this message translates to:
  /// **'Not enough to buy this yet. Keep learning to earn more!'**
  String get notEnough;

  /// No description provided for @purchased.
  ///
  /// In en, this message translates to:
  /// **'Purchased {item}!'**
  String purchased(String item);

  /// No description provided for @catTeacherOutfit.
  ///
  /// In en, this message translates to:
  /// **'Teacher outfits'**
  String get catTeacherOutfit;

  /// No description provided for @catTeacherLook.
  ///
  /// In en, this message translates to:
  /// **'Teacher looks'**
  String get catTeacherLook;

  /// No description provided for @catPet.
  ///
  /// In en, this message translates to:
  /// **'Pets'**
  String get catPet;

  /// No description provided for @catPetOutfit.
  ///
  /// In en, this message translates to:
  /// **'Pet outfits'**
  String get catPetOutfit;

  /// No description provided for @catRoomDecor.
  ///
  /// In en, this message translates to:
  /// **'Room decor'**
  String get catRoomDecor;

  /// No description provided for @catAvatarBg.
  ///
  /// In en, this message translates to:
  /// **'Avatar backgrounds'**
  String get catAvatarBg;

  /// No description provided for @myRoom.
  ///
  /// In en, this message translates to:
  /// **'My room'**
  String get myRoom;

  /// No description provided for @petMoodHappy.
  ///
  /// In en, this message translates to:
  /// **'{name} is happy you studied today!'**
  String petMoodHappy(String name);

  /// No description provided for @petMoodOk.
  ///
  /// In en, this message translates to:
  /// **'{name} is waiting for today\'s lesson.'**
  String petMoodOk(String name);

  /// No description provided for @petMoodSleepy.
  ///
  /// In en, this message translates to:
  /// **'{name} misses you. Study a little to wake it up!'**
  String petMoodSleepy(String name);

  /// No description provided for @feedPet.
  ///
  /// In en, this message translates to:
  /// **'Give a snack ({price} coins)'**
  String feedPet(int price);

  /// No description provided for @fedToday.
  ///
  /// In en, this message translates to:
  /// **'Already fed today'**
  String get fedToday;

  /// No description provided for @affection.
  ///
  /// In en, this message translates to:
  /// **'Affection {count}'**
  String affection(int count);

  /// No description provided for @petStageEgg.
  ///
  /// In en, this message translates to:
  /// **'Egg'**
  String get petStageEgg;

  /// No description provided for @petStageBaby.
  ///
  /// In en, this message translates to:
  /// **'Baby'**
  String get petStageBaby;

  /// No description provided for @petStageTeen.
  ///
  /// In en, this message translates to:
  /// **'Growing'**
  String get petStageTeen;

  /// No description provided for @petStageAdult.
  ///
  /// In en, this message translates to:
  /// **'Grown-up'**
  String get petStageAdult;

  /// No description provided for @petGrowthHint.
  ///
  /// In en, this message translates to:
  /// **'Your pet grows as your level rises.'**
  String get petGrowthHint;

  /// No description provided for @noDecor.
  ///
  /// In en, this message translates to:
  /// **'Buy decorations in the shop to fill your room.'**
  String get noDecor;

  /// No description provided for @place.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get place;

  /// No description provided for @removeDecor.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeDecor;

  /// No description provided for @leaderboardOffline.
  ///
  /// In en, this message translates to:
  /// **'The leaderboard opens once online accounts are connected.'**
  String get leaderboardOffline;

  /// No description provided for @checkInReward.
  ///
  /// In en, this message translates to:
  /// **'Checked in! Day {count} in a row'**
  String checkInReward(int count);

  /// No description provided for @achFirstLesson.
  ///
  /// In en, this message translates to:
  /// **'First step'**
  String get achFirstLesson;

  /// No description provided for @achFirstLessonDesc.
  ///
  /// In en, this message translates to:
  /// **'Finish your first lesson'**
  String get achFirstLessonDesc;

  /// No description provided for @achLessons10.
  ///
  /// In en, this message translates to:
  /// **'Bookworm'**
  String get achLessons10;

  /// No description provided for @achLessons10Desc.
  ///
  /// In en, this message translates to:
  /// **'Finish 10 lessons'**
  String get achLessons10Desc;

  /// No description provided for @achFirstQuiz.
  ///
  /// In en, this message translates to:
  /// **'Test taker'**
  String get achFirstQuiz;

  /// No description provided for @achFirstQuizDesc.
  ///
  /// In en, this message translates to:
  /// **'Finish your first quiz'**
  String get achFirstQuizDesc;

  /// No description provided for @achPerfect.
  ///
  /// In en, this message translates to:
  /// **'Full marks'**
  String get achPerfect;

  /// No description provided for @achPerfectDesc.
  ///
  /// In en, this message translates to:
  /// **'Get every question right in a quiz'**
  String get achPerfectDesc;

  /// No description provided for @achCourseDone.
  ///
  /// In en, this message translates to:
  /// **'Course complete'**
  String get achCourseDone;

  /// No description provided for @achCourseDoneDesc.
  ///
  /// In en, this message translates to:
  /// **'Finish every lesson in a course'**
  String get achCourseDoneDesc;

  /// No description provided for @achStreak3.
  ///
  /// In en, this message translates to:
  /// **'Warming up'**
  String get achStreak3;

  /// No description provided for @achStreak3Desc.
  ///
  /// In en, this message translates to:
  /// **'Study 3 days in a row'**
  String get achStreak3Desc;

  /// No description provided for @achStreak7.
  ///
  /// In en, this message translates to:
  /// **'Habit builder'**
  String get achStreak7;

  /// No description provided for @achStreak7Desc.
  ///
  /// In en, this message translates to:
  /// **'Study 7 days in a row'**
  String get achStreak7Desc;

  /// No description provided for @achMastered5.
  ///
  /// In en, this message translates to:
  /// **'Comeback'**
  String get achMastered5;

  /// No description provided for @achMastered5Desc.
  ///
  /// In en, this message translates to:
  /// **'Clear 5 questions from your mistake book'**
  String get achMastered5Desc;

  /// No description provided for @achLevel5.
  ///
  /// In en, this message translates to:
  /// **'Rising star'**
  String get achLevel5;

  /// No description provided for @achLevel5Desc.
  ///
  /// In en, this message translates to:
  /// **'Reach level 5'**
  String get achLevel5Desc;

  /// No description provided for @itemOutfitCardigan.
  ///
  /// In en, this message translates to:
  /// **'Cozy cardigan'**
  String get itemOutfitCardigan;

  /// No description provided for @itemOutfitLabcoat.
  ///
  /// In en, this message translates to:
  /// **'Lab coat'**
  String get itemOutfitLabcoat;

  /// No description provided for @itemOutfitGraduation.
  ///
  /// In en, this message translates to:
  /// **'Graduation gown'**
  String get itemOutfitGraduation;

  /// No description provided for @itemLookGlasses.
  ///
  /// In en, this message translates to:
  /// **'Round glasses'**
  String get itemLookGlasses;

  /// No description provided for @itemLookStarClip.
  ///
  /// In en, this message translates to:
  /// **'Star hair clip'**
  String get itemLookStarClip;

  /// No description provided for @itemPetCat.
  ///
  /// In en, this message translates to:
  /// **'Cat'**
  String get itemPetCat;

  /// No description provided for @itemPetDog.
  ///
  /// In en, this message translates to:
  /// **'Puppy'**
  String get itemPetDog;

  /// No description provided for @itemPetBunny.
  ///
  /// In en, this message translates to:
  /// **'Bunny'**
  String get itemPetBunny;

  /// No description provided for @itemPetDragon.
  ///
  /// In en, this message translates to:
  /// **'Little dragon'**
  String get itemPetDragon;

  /// No description provided for @itemPetScarf.
  ///
  /// In en, this message translates to:
  /// **'Scarf'**
  String get itemPetScarf;

  /// No description provided for @itemPetCrown.
  ///
  /// In en, this message translates to:
  /// **'Crown'**
  String get itemPetCrown;

  /// No description provided for @itemDecorPlant.
  ///
  /// In en, this message translates to:
  /// **'Potted plant'**
  String get itemDecorPlant;

  /// No description provided for @itemDecorLamp.
  ///
  /// In en, this message translates to:
  /// **'Desk lamp'**
  String get itemDecorLamp;

  /// No description provided for @itemDecorBookshelf.
  ///
  /// In en, this message translates to:
  /// **'Bookshelf'**
  String get itemDecorBookshelf;

  /// No description provided for @itemDecorTelescope.
  ///
  /// In en, this message translates to:
  /// **'Telescope'**
  String get itemDecorTelescope;

  /// No description provided for @itemBgMint.
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get itemBgMint;

  /// No description provided for @itemBgPeach.
  ///
  /// In en, this message translates to:
  /// **'Peach'**
  String get itemBgPeach;

  /// No description provided for @itemBgLavender.
  ///
  /// In en, this message translates to:
  /// **'Lavender'**
  String get itemBgLavender;

  /// No description provided for @itemBgSky.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get itemBgSky;

  /// No description provided for @learnerStage.
  ///
  /// In en, this message translates to:
  /// **'Learning stage'**
  String get learnerStage;

  /// No description provided for @tutorOfflineIntro.
  ///
  /// In en, this message translates to:
  /// **'The AI tutor is offline right now. These lessons look related:'**
  String get tutorOfflineIntro;

  /// No description provided for @tutorOfflineNoMatch.
  ///
  /// In en, this message translates to:
  /// **'The AI tutor is offline right now, and no lesson matched your question. Try different keywords, or browse the Courses tab.'**
  String get tutorOfflineNoMatch;

  /// No description provided for @tutorDeclined.
  ///
  /// In en, this message translates to:
  /// **'I can\'t help with that one. Let\'s get back to learning — ask me about any subject!'**
  String get tutorDeclined;

  /// No description provided for @tutorQuota.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used today\'s AI questions. They reset tomorrow — meanwhile, try the lessons and quizzes!'**
  String get tutorQuota;

  /// No description provided for @tutorNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the AI tutor. Check your connection and try again.'**
  String get tutorNetworkError;

  /// No description provided for @tutorBusy.
  ///
  /// In en, this message translates to:
  /// **'The AI tutor is busy. Please try again in a moment.'**
  String get tutorBusy;

  /// No description provided for @tutorRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count} AI questions left today'**
  String tutorRemaining(int count);

  /// No description provided for @aiDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI can make mistakes. Double-check important answers with your textbook or teacher.'**
  String get aiDisclaimer;

  /// No description provided for @askAiAboutThis.
  ///
  /// In en, this message translates to:
  /// **'Ask the AI tutor'**
  String get askAiAboutThis;

  /// No description provided for @askAiPrompt.
  ///
  /// In en, this message translates to:
  /// **'Please help me understand this question: \"{question}\" The answer is \"{answer}\". Why?'**
  String askAiPrompt(String question, String answer);

  /// No description provided for @attachPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get attachPhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @photoQuestionDefault.
  ///
  /// In en, this message translates to:
  /// **'Please look at the question in this photo and help me solve it.'**
  String get photoQuestionDefault;

  /// No description provided for @photoAttached.
  ///
  /// In en, this message translates to:
  /// **'[Photo]'**
  String get photoAttached;

  /// No description provided for @aiGrading.
  ///
  /// In en, this message translates to:
  /// **'The AI tutor is checking your answer…'**
  String get aiGrading;

  /// No description provided for @aiFeedback.
  ///
  /// In en, this message translates to:
  /// **'AI tutor feedback'**
  String get aiFeedback;

  /// No description provided for @tutorThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get tutorThinking;

  /// No description provided for @voiceComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Voice chat is coming soon'**
  String get voiceComingSoon;

  /// No description provided for @community.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get community;

  /// No description provided for @communityEntryDesc.
  ///
  /// In en, this message translates to:
  /// **'Discuss, share notes and study with friends'**
  String get communityEntryDesc;

  /// No description provided for @communityRules.
  ///
  /// In en, this message translates to:
  /// **'Be kind. Never share your phone number, address, school or passwords. Report anything that makes you uncomfortable.'**
  String get communityRules;

  /// No description provided for @forum.
  ///
  /// In en, this message translates to:
  /// **'Forum'**
  String get forum;

  /// No description provided for @friends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get friends;

  /// No description provided for @groups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get groups;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @friendsFeed.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get friendsFeed;

  /// No description provided for @newPost.
  ///
  /// In en, this message translates to:
  /// **'New post'**
  String get newPost;

  /// No description provided for @noPosts.
  ///
  /// In en, this message translates to:
  /// **'No posts yet. Start the conversation!'**
  String get noPosts;

  /// No description provided for @kindDiscussion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get kindDiscussion;

  /// No description provided for @kindNote.
  ///
  /// In en, this message translates to:
  /// **'Study note'**
  String get kindNote;

  /// No description provided for @subject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get subject;

  /// No description provided for @noSubject.
  ///
  /// In en, this message translates to:
  /// **'No subject'**
  String get noSubject;

  /// No description provided for @postTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get postTitle;

  /// No description provided for @postBody.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get postBody;

  /// No description provided for @safetyReminder.
  ///
  /// In en, this message translates to:
  /// **'Posts with phone numbers, emails, links or rude words are blocked automatically.'**
  String get safetyReminder;

  /// No description provided for @publish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publish;

  /// No description provided for @postUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This post is no longer available.'**
  String get postUnavailable;

  /// No description provided for @report.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get report;

  /// No description provided for @blockMember.
  ///
  /// In en, this message translates to:
  /// **'Block {name}'**
  String blockMember(String name);

  /// No description provided for @blockedNotice.
  ///
  /// In en, this message translates to:
  /// **'Blocked. You will no longer see their posts or messages.'**
  String get blockedNotice;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @repliesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No replies} =1{1 reply} other{{count} replies}}'**
  String repliesCount(int count);

  /// No description provided for @writeReply.
  ///
  /// In en, this message translates to:
  /// **'Write a reply…'**
  String get writeReply;

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Why are you reporting this?'**
  String get reportTitle;

  /// No description provided for @reportHint.
  ///
  /// In en, this message translates to:
  /// **'A moderator will review it. The person will not know who reported.'**
  String get reportHint;

  /// No description provided for @reasonSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam or advertising'**
  String get reasonSpam;

  /// No description provided for @reasonBullying.
  ///
  /// In en, this message translates to:
  /// **'Bullying or harassment'**
  String get reasonBullying;

  /// No description provided for @reasonInappropriate.
  ///
  /// In en, this message translates to:
  /// **'Inappropriate content'**
  String get reasonInappropriate;

  /// No description provided for @reasonPersonalInfo.
  ///
  /// In en, this message translates to:
  /// **'Shares personal information'**
  String get reasonPersonalInfo;

  /// No description provided for @reasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reasonOther;

  /// No description provided for @reportThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks for reporting. We will take a look.'**
  String get reportThanks;

  /// No description provided for @refuseEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please write something first.'**
  String get refuseEmpty;

  /// No description provided for @refuseTooLong.
  ///
  /// In en, this message translates to:
  /// **'That is too long. Please shorten it.'**
  String get refuseTooLong;

  /// No description provided for @refusePersonalInfo.
  ///
  /// In en, this message translates to:
  /// **'For your safety, phone numbers, emails, addresses and contact IDs cannot be shared.'**
  String get refusePersonalInfo;

  /// No description provided for @refuseLink.
  ///
  /// In en, this message translates to:
  /// **'Links cannot be posted.'**
  String get refuseLink;

  /// No description provided for @refuseInappropriate.
  ///
  /// In en, this message translates to:
  /// **'Please use kind words.'**
  String get refuseInappropriate;

  /// No description provided for @refuseSuspended.
  ///
  /// In en, this message translates to:
  /// **'Your community access is paused by a moderator.'**
  String get refuseSuspended;

  /// No description provided for @refuseNotFound.
  ///
  /// In en, this message translates to:
  /// **'No match for that code.'**
  String get refuseNotFound;

  /// No description provided for @refuseSelf.
  ///
  /// In en, this message translates to:
  /// **'That is your own code.'**
  String get refuseSelf;

  /// No description provided for @refuseAlready.
  ///
  /// In en, this message translates to:
  /// **'Already done.'**
  String get refuseAlready;

  /// No description provided for @refuseNotFriends.
  ///
  /// In en, this message translates to:
  /// **'You can chat only with friends.'**
  String get refuseNotFriends;

  /// No description provided for @refuseChatOff.
  ///
  /// In en, this message translates to:
  /// **'Private chat is turned off by a parent.'**
  String get refuseChatOff;

  /// No description provided for @refuseBlocked.
  ///
  /// In en, this message translates to:
  /// **'Not available because of a block.'**
  String get refuseBlocked;

  /// No description provided for @refuseNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission for this.'**
  String get refuseNotAllowed;

  /// No description provided for @myMemberCode.
  ///
  /// In en, this message translates to:
  /// **'My member code'**
  String get myMemberCode;

  /// No description provided for @memberCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Share it only with people you know in real life.'**
  String get memberCodeHint;

  /// No description provided for @memberCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get memberCodeLabel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get confirm;

  /// No description provided for @addFriend.
  ///
  /// In en, this message translates to:
  /// **'Add friend'**
  String get addFriend;

  /// No description provided for @friendRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent.'**
  String get friendRequestSent;

  /// No description provided for @friendRequests.
  ///
  /// In en, this message translates to:
  /// **'Friend requests'**
  String get friendRequests;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @noFriends.
  ///
  /// In en, this message translates to:
  /// **'No friends yet. Add one with their member code.'**
  String get noFriends;

  /// No description provided for @requestPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for reply'**
  String get requestPending;

  /// No description provided for @blockedMembers.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get blockedMembers;

  /// No description provided for @unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// No description provided for @removeFriend.
  ///
  /// In en, this message translates to:
  /// **'Remove friend'**
  String get removeFriend;

  /// No description provided for @chatSafety.
  ///
  /// In en, this message translates to:
  /// **'Never share passwords or meet strangers. Long-press a message to report it.'**
  String get chatSafety;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get typeMessage;

  /// No description provided for @createGroup.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get createGroup;

  /// No description provided for @joinGroup.
  ///
  /// In en, this message translates to:
  /// **'Join with code'**
  String get joinGroup;

  /// No description provided for @joinedGroup.
  ///
  /// In en, this message translates to:
  /// **'Joined the group.'**
  String get joinedGroup;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupName;

  /// No description provided for @groupsHint.
  ///
  /// In en, this message translates to:
  /// **'Study together: share questions and notes with your group.'**
  String get groupsHint;

  /// No description provided for @groupsTeacherHint.
  ///
  /// In en, this message translates to:
  /// **'Create a class, share its code with students, then assign courses as homework.'**
  String get groupsTeacherHint;

  /// No description provided for @noGroups.
  ///
  /// In en, this message translates to:
  /// **'You are not in any group yet.'**
  String get noGroups;

  /// No description provided for @memberCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String memberCount(int count);

  /// No description provided for @homeworkCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 assignment} other{{count} assignments}}'**
  String homeworkCount(int count);

  /// No description provided for @groupCode.
  ///
  /// In en, this message translates to:
  /// **'Group code'**
  String get groupCode;

  /// No description provided for @groupCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Members join with this code.'**
  String get groupCodeHint;

  /// No description provided for @homework.
  ///
  /// In en, this message translates to:
  /// **'Homework'**
  String get homework;

  /// No description provided for @assignHomework.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get assignHomework;

  /// No description provided for @noHomework.
  ///
  /// In en, this message translates to:
  /// **'No homework assigned.'**
  String get noHomework;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @groupDiscussion.
  ///
  /// In en, this message translates to:
  /// **'Group discussion'**
  String get groupDiscussion;

  /// No description provided for @leaveGroup.
  ///
  /// In en, this message translates to:
  /// **'Leave group'**
  String get leaveGroup;

  /// No description provided for @deleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get deleteGroup;

  /// No description provided for @tapForProgress.
  ///
  /// In en, this message translates to:
  /// **'Tap to see each student'**
  String get tapForProgress;

  /// No description provided for @noStudentsYet.
  ///
  /// In en, this message translates to:
  /// **'No students have joined yet.'**
  String get noStudentsYet;

  /// No description provided for @classCompletion.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} students finished'**
  String classCompletion(int done, int total);

  /// No description provided for @family.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get family;

  /// No description provided for @familyParentHint.
  ///
  /// In en, this message translates to:
  /// **'Ask your child for their member code (Profile › Family). They must approve the link.'**
  String get familyParentHint;

  /// No description provided for @familyChildHint.
  ///
  /// In en, this message translates to:
  /// **'Give this code to your parent so they can follow your learning.'**
  String get familyChildHint;

  /// No description provided for @linkChild.
  ///
  /// In en, this message translates to:
  /// **'Link a child'**
  String get linkChild;

  /// No description provided for @linkRequested.
  ///
  /// In en, this message translates to:
  /// **'Request sent. Waiting for your child to approve.'**
  String get linkRequested;

  /// No description provided for @noChildren.
  ///
  /// In en, this message translates to:
  /// **'No linked children yet.'**
  String get noChildren;

  /// No description provided for @noParents.
  ///
  /// In en, this message translates to:
  /// **'No parent linked.'**
  String get noParents;

  /// No description provided for @linkedParent.
  ///
  /// In en, this message translates to:
  /// **'Linked parent'**
  String get linkedParent;

  /// No description provided for @parentWantsLink.
  ///
  /// In en, this message translates to:
  /// **'Wants to link as your parent'**
  String get parentWantsLink;

  /// No description provided for @unlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get unlink;

  /// No description provided for @waitingForChild.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your child to approve.'**
  String get waitingForChild;

  /// No description provided for @childSummary.
  ///
  /// In en, this message translates to:
  /// **'{lessons} lessons · {quizzes} quizzes · average {average} · {mistakes} to review'**
  String childSummary(int lessons, int quizzes, String average, int mistakes);

  /// No description provided for @allowChat.
  ///
  /// In en, this message translates to:
  /// **'Allow private chat'**
  String get allowChat;

  /// No description provided for @allowChatHint.
  ///
  /// In en, this message translates to:
  /// **'Forum and groups stay available.'**
  String get allowChatHint;

  /// No description provided for @teacherStudio.
  ///
  /// In en, this message translates to:
  /// **'Teacher studio'**
  String get teacherStudio;

  /// No description provided for @studioHint.
  ///
  /// In en, this message translates to:
  /// **'Write courses and send them for review. Approved courses appear for every learner.'**
  String get studioHint;

  /// No description provided for @newCourse.
  ///
  /// In en, this message translates to:
  /// **'New course'**
  String get newCourse;

  /// No description provided for @noCourses.
  ///
  /// In en, this message translates to:
  /// **'No courses yet.'**
  String get noCourses;

  /// No description provided for @untitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitled;

  /// No description provided for @questionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 question} other{{count} questions}}'**
  String questionCount(int count);

  /// No description provided for @statusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get statusDraft;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for review'**
  String get statusPending;

  /// No description provided for @statusPublished.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get statusPublished;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Needs changes'**
  String get statusRejected;

  /// No description provided for @reviewerNote.
  ///
  /// In en, this message translates to:
  /// **'Reviewer note'**
  String get reviewerNote;

  /// No description provided for @pendingLocked.
  ///
  /// In en, this message translates to:
  /// **'This course is waiting for review and cannot be edited.'**
  String get pendingLocked;

  /// No description provided for @publishedLocked.
  ///
  /// In en, this message translates to:
  /// **'This course is published. Ask an administrator to take it down before editing.'**
  String get publishedLocked;

  /// No description provided for @courseTitle.
  ///
  /// In en, this message translates to:
  /// **'Course title'**
  String get courseTitle;

  /// No description provided for @courseSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get courseSummary;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'Min.'**
  String get minutesShort;

  /// No description provided for @addLesson.
  ///
  /// In en, this message translates to:
  /// **'Add lesson'**
  String get addLesson;

  /// No description provided for @editLesson.
  ///
  /// In en, this message translates to:
  /// **'Edit lesson'**
  String get editLesson;

  /// No description provided for @lessonTitle.
  ///
  /// In en, this message translates to:
  /// **'Lesson title'**
  String get lessonTitle;

  /// No description provided for @lessonBody.
  ///
  /// In en, this message translates to:
  /// **'Lesson text'**
  String get lessonBody;

  /// No description provided for @lessonBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Separate paragraphs with a blank line. Start a line with \"## \" for a heading.'**
  String get lessonBodyHint;

  /// No description provided for @noLessonsYet.
  ///
  /// In en, this message translates to:
  /// **'No lessons yet.'**
  String get noLessonsYet;

  /// No description provided for @addQuestion.
  ///
  /// In en, this message translates to:
  /// **'Add question'**
  String get addQuestion;

  /// No description provided for @noQuestionsYet.
  ///
  /// In en, this message translates to:
  /// **'No questions yet.'**
  String get noQuestionsYet;

  /// No description provided for @typeSingle.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice'**
  String get typeSingle;

  /// No description provided for @typeFill.
  ///
  /// In en, this message translates to:
  /// **'Fill in'**
  String get typeFill;

  /// No description provided for @questionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get questionPrompt;

  /// No description provided for @optionN.
  ///
  /// In en, this message translates to:
  /// **'Option {n}'**
  String optionN(int n);

  /// No description provided for @markCorrectHint.
  ///
  /// In en, this message translates to:
  /// **'Select the circle next to the correct option.'**
  String get markCorrectHint;

  /// No description provided for @acceptedAnswers.
  ///
  /// In en, this message translates to:
  /// **'Accepted answers'**
  String get acceptedAnswers;

  /// No description provided for @acceptedAnswersHint.
  ///
  /// In en, this message translates to:
  /// **'Separate several accepted answers with commas.'**
  String get acceptedAnswersHint;

  /// No description provided for @explanationOptional.
  ///
  /// In en, this message translates to:
  /// **'Explanation (optional)'**
  String get explanationOptional;

  /// No description provided for @questionIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Please fill in the question and its answer.'**
  String get questionIncomplete;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get saved;

  /// No description provided for @saveDraft.
  ///
  /// In en, this message translates to:
  /// **'Save draft'**
  String get saveDraft;

  /// No description provided for @submitForReview.
  ///
  /// In en, this message translates to:
  /// **'Submit for review'**
  String get submitForReview;

  /// No description provided for @submittedForReview.
  ///
  /// In en, this message translates to:
  /// **'Sent for review.'**
  String get submittedForReview;

  /// No description provided for @cannotSubmit.
  ///
  /// In en, this message translates to:
  /// **'Not ready yet'**
  String get cannotSubmit;

  /// No description provided for @problemNoTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a course title.'**
  String get problemNoTitle;

  /// No description provided for @problemNoSummary.
  ///
  /// In en, this message translates to:
  /// **'Add a summary.'**
  String get problemNoSummary;

  /// No description provided for @problemNoLessons.
  ///
  /// In en, this message translates to:
  /// **'Add at least one lesson.'**
  String get problemNoLessons;

  /// No description provided for @problemNoQuiz.
  ///
  /// In en, this message translates to:
  /// **'Add at least one question.'**
  String get problemNoQuiz;

  /// No description provided for @problemContent.
  ///
  /// In en, this message translates to:
  /// **'Some text contains links, contact details or inappropriate words.'**
  String get problemContent;

  /// No description provided for @reviewPolicy.
  ///
  /// In en, this message translates to:
  /// **'A person reviews every course before it is published, including AI-assisted material.'**
  String get reviewPolicy;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @adminConsole.
  ///
  /// In en, this message translates to:
  /// **'Admin console'**
  String get adminConsole;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @courseReview.
  ///
  /// In en, this message translates to:
  /// **'Course review'**
  String get courseReview;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @forumPosts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get forumPosts;

  /// No description provided for @openReports.
  ///
  /// In en, this message translates to:
  /// **'Open reports'**
  String get openReports;

  /// No description provided for @pendingCourses.
  ///
  /// In en, this message translates to:
  /// **'Courses to review'**
  String get pendingCourses;

  /// No description provided for @teacherCourses.
  ///
  /// In en, this message translates to:
  /// **'Teacher courses'**
  String get teacherCourses;

  /// No description provided for @noReports.
  ///
  /// In en, this message translates to:
  /// **'No open reports.'**
  String get noReports;

  /// No description provided for @reportedBy.
  ///
  /// In en, this message translates to:
  /// **'{reporter} reported {author}'**
  String reportedBy(String reporter, String author);

  /// No description provided for @dismissReport.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get dismissReport;

  /// No description provided for @removeContent.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeContent;

  /// No description provided for @suspendAuthor.
  ///
  /// In en, this message translates to:
  /// **'Suspend author'**
  String get suspendAuthor;

  /// No description provided for @reviewChecklist.
  ///
  /// In en, this message translates to:
  /// **'Check accuracy, age fit, sources and safety before approving.'**
  String get reviewChecklist;

  /// No description provided for @noPendingCourses.
  ///
  /// In en, this message translates to:
  /// **'No courses waiting for review.'**
  String get noPendingCourses;

  /// No description provided for @approveCourse.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approveCourse;

  /// No description provided for @rejectCourse.
  ///
  /// In en, this message translates to:
  /// **'Send back'**
  String get rejectCourse;

  /// No description provided for @rejectReason.
  ///
  /// In en, this message translates to:
  /// **'What should the teacher change?'**
  String get rejectReason;

  /// No description provided for @rejectReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please give a reason.'**
  String get rejectReasonRequired;

  /// No description provided for @suspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get suspended;

  /// No description provided for @roleLearner.
  ///
  /// In en, this message translates to:
  /// **'Learner'**
  String get roleLearner;

  /// No description provided for @roleParent.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get roleParent;

  /// No description provided for @roleTeacher.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get roleTeacher;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get roleAdmin;

  /// No description provided for @devRole.
  ///
  /// In en, this message translates to:
  /// **'Account type (testing)'**
  String get devRole;

  /// No description provided for @devRoleHint.
  ///
  /// In en, this message translates to:
  /// **'Only in the development build. Real roles are set by administrators.'**
  String get devRoleHint;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notificationSettings;

  /// No description provided for @inboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'All caught up!'**
  String get inboxEmpty;

  /// No description provided for @inboxDaily.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t finished today\'s learning yet.'**
  String get inboxDaily;

  /// No description provided for @inboxMistakes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 question} other{{count} questions}} in your mistake book to review.'**
  String inboxMistakes(int count);

  /// No description provided for @inboxHomework.
  ///
  /// In en, this message translates to:
  /// **'Homework to finish: {course}'**
  String inboxHomework(String course);

  /// No description provided for @inboxApproved.
  ///
  /// In en, this message translates to:
  /// **'Your course \"{course}\" is now published.'**
  String inboxApproved(String course);

  /// No description provided for @inboxRejected.
  ///
  /// In en, this message translates to:
  /// **'Your course \"{course}\" needs changes.'**
  String inboxRejected(String course);

  /// No description provided for @inboxFriend.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to be your friend.'**
  String inboxFriend(String name);

  /// No description provided for @inboxFamily.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to link as your parent.'**
  String inboxFamily(String name);

  /// No description provided for @inboxReply.
  ///
  /// In en, this message translates to:
  /// **'{name} replied to \"{post}\".'**
  String inboxReply(String name, String post);

  /// No description provided for @notifyDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily learning reminder'**
  String get notifyDaily;

  /// No description provided for @notifyDailyDesc.
  ///
  /// In en, this message translates to:
  /// **'When today\'s learning is not done yet'**
  String get notifyDailyDesc;

  /// No description provided for @notifyExam.
  ///
  /// In en, this message translates to:
  /// **'Quiz and review reminders'**
  String get notifyExam;

  /// No description provided for @notifyExamDesc.
  ///
  /// In en, this message translates to:
  /// **'Questions waiting in your mistake book'**
  String get notifyExamDesc;

  /// No description provided for @notifyCourse.
  ///
  /// In en, this message translates to:
  /// **'Course reminders'**
  String get notifyCourse;

  /// No description provided for @notifyCourseDesc.
  ///
  /// In en, this message translates to:
  /// **'Homework from classes and course review results'**
  String get notifyCourseDesc;

  /// No description provided for @notifyCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get notifyCommunity;

  /// No description provided for @notifyCommunityDesc.
  ///
  /// In en, this message translates to:
  /// **'Friend and family requests, replies to your posts'**
  String get notifyCommunityDesc;

  /// No description provided for @notifyRewards.
  ///
  /// In en, this message translates to:
  /// **'Game rewards'**
  String get notifyRewards;

  /// No description provided for @notifyRewardsDesc.
  ///
  /// In en, this message translates to:
  /// **'XP and coin messages after learning'**
  String get notifyRewardsDesc;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderTime;

  /// No description provided for @pushNotice.
  ///
  /// In en, this message translates to:
  /// **'Reminders appear in the app now. Phone notifications start once the app is connected to the cloud service.'**
  String get pushNotice;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About and help'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'How to use'**
  String get help;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get termsOfService;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get licenses;

  /// No description provided for @sendFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get sendFeedback;

  /// No description provided for @sendFeedbackDesc.
  ///
  /// In en, this message translates to:
  /// **'Report a problem or suggest an idea'**
  String get sendFeedbackDesc;

  /// No description provided for @feedbackBug.
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get feedbackBug;

  /// No description provided for @feedbackSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Idea'**
  String get feedbackSuggestion;

  /// No description provided for @feedbackContent.
  ///
  /// In en, this message translates to:
  /// **'Course content'**
  String get feedbackContent;

  /// No description provided for @feedbackBody.
  ///
  /// In en, this message translates to:
  /// **'What happened, or what would help?'**
  String get feedbackBody;

  /// No description provided for @feedbackThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you! The team will read it.'**
  String get feedbackThanks;

  /// No description provided for @feedbackInbox.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedbackInbox;

  /// No description provided for @noFeedback.
  ///
  /// In en, this message translates to:
  /// **'No feedback yet.'**
  String get noFeedback;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Your learning records, coins, items, posts, chats, friends and family links will be erased. This cannot be undone.'**
  String get deleteAccountBody;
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
