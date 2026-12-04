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

  @override
  String get lessons => 'Lessons';

  @override
  String get quiz => 'Quiz';

  @override
  String get startQuiz => 'Start quiz';

  @override
  String lessonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons',
      one: '1 lesson',
    );
    return '$_temp0';
  }

  @override
  String minutes(int count) {
    return '$count min';
  }

  @override
  String get markComplete => 'Mark as complete';

  @override
  String get completed => 'Completed';

  @override
  String get nextLesson => 'Next lesson';

  @override
  String questionProgress(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String get submit => 'Check';

  @override
  String get next => 'Next';

  @override
  String get finish => 'See results';

  @override
  String get correct => 'Correct!';

  @override
  String get incorrect => 'Not quite';

  @override
  String get correctAnswer => 'Answer';

  @override
  String get explanation => 'Explanation';

  @override
  String get referenceAnswer => 'Reference answer';

  @override
  String get selfCheckPrompt =>
      'Compare with the reference answer. Did you get it?';

  @override
  String get iGotIt => 'Yes, I got it';

  @override
  String get notYet => 'Not yet';

  @override
  String get answerHint => 'Type your answer';

  @override
  String get quizResult => 'Quiz results';

  @override
  String scoreLabel(int correct, int total) {
    return '$correct / $total correct';
  }

  @override
  String get retry => 'Try again';

  @override
  String get backToCourse => 'Back to course';

  @override
  String get mistakeBook => 'Mistake book';

  @override
  String get mistakeBookEmpty => 'No mistakes to review. Great job!';

  @override
  String get mastered => 'I\'ve got it now';

  @override
  String get noCoursesYet => 'Courses for this subject are coming soon.';

  @override
  String get statsLessons => 'Lessons done';

  @override
  String get statsQuizzes => 'Quizzes taken';

  @override
  String get statsAverage => 'Average score';

  @override
  String get quizHistory => 'Quiz history';

  @override
  String get quizHistoryEmpty => 'No quizzes yet.';

  @override
  String get levelElementary => 'Elementary';

  @override
  String get levelJunior => 'Junior high';

  @override
  String get levelSenior => 'Senior high';

  @override
  String get levelAdult => 'Adult';

  @override
  String courseProgress(int done, int total) {
    return 'Lessons $done/$total';
  }

  @override
  String progressSummary(int done, int total) {
    return '$done of $total lessons completed';
  }

  @override
  String get contentLanguageNote =>
      'Starter lessons are in Traditional Chinese for now.';

  @override
  String levelLabel(int level) {
    return 'Lv $level';
  }

  @override
  String xpProgress(int current, int needed) {
    return '$current / $needed XP';
  }

  @override
  String streakDays(int count) {
    return '$count-day streak';
  }

  @override
  String rewardXp(int amount) {
    return '+$amount XP';
  }

  @override
  String rewardCoins(int amount) {
    return '+$amount coins';
  }

  @override
  String rewardDiamonds(int amount) {
    return '+$amount diamonds';
  }

  @override
  String levelUp(int level) {
    return 'Level up! You\'re now Lv $level';
  }

  @override
  String achievementUnlocked(String name) {
    return 'Achievement unlocked: $name';
  }

  @override
  String get achievements => 'Achievements';

  @override
  String get myProgress => 'My growth';

  @override
  String get dailyChallenge => 'Daily challenge';

  @override
  String get dailyChallengeDesc => 'Finish 1 lesson and 1 quiz today';

  @override
  String get weeklyChallenge => 'Weekly challenge';

  @override
  String get weeklyChallengeDesc => 'Finish 5 lessons this week';

  @override
  String get claim => 'Claim';

  @override
  String get claimed => 'Claimed';

  @override
  String progressCount(int done, int total) {
    return '$done/$total';
  }

  @override
  String get locked => 'Locked';

  @override
  String get buy => 'Buy';

  @override
  String get owned => 'Owned';

  @override
  String get equip => 'Use';

  @override
  String get equipped => 'In use';

  @override
  String buyConfirm(String item, String price) {
    return 'Buy $item for $price?';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get notEnough =>
      'Not enough to buy this yet. Keep learning to earn more!';

  @override
  String purchased(String item) {
    return 'Purchased $item!';
  }

  @override
  String get catTeacherOutfit => 'Teacher outfits';

  @override
  String get catTeacherLook => 'Teacher looks';

  @override
  String get catPet => 'Pets';

  @override
  String get catPetOutfit => 'Pet outfits';

  @override
  String get catRoomDecor => 'Room decor';

  @override
  String get catAvatarBg => 'Avatar backgrounds';

  @override
  String get myRoom => 'My room';

  @override
  String petMoodHappy(String name) {
    return '$name is happy you studied today!';
  }

  @override
  String petMoodOk(String name) {
    return '$name is waiting for today\'s lesson.';
  }

  @override
  String petMoodSleepy(String name) {
    return '$name misses you. Study a little to wake it up!';
  }

  @override
  String feedPet(int price) {
    return 'Give a snack ($price coins)';
  }

  @override
  String get fedToday => 'Already fed today';

  @override
  String affection(int count) {
    return 'Affection $count';
  }

  @override
  String get petStageEgg => 'Egg';

  @override
  String get petStageBaby => 'Baby';

  @override
  String get petStageTeen => 'Growing';

  @override
  String get petStageAdult => 'Grown-up';

  @override
  String get petGrowthHint => 'Your pet grows as your level rises.';

  @override
  String get noDecor => 'Buy decorations in the shop to fill your room.';

  @override
  String get place => 'Place';

  @override
  String get removeDecor => 'Remove';

  @override
  String get leaderboardOffline =>
      'The leaderboard opens once online accounts are connected.';

  @override
  String checkInReward(int count) {
    return 'Checked in! Day $count in a row';
  }

  @override
  String get achFirstLesson => 'First step';

  @override
  String get achFirstLessonDesc => 'Finish your first lesson';

  @override
  String get achLessons10 => 'Bookworm';

  @override
  String get achLessons10Desc => 'Finish 10 lessons';

  @override
  String get achFirstQuiz => 'Test taker';

  @override
  String get achFirstQuizDesc => 'Finish your first quiz';

  @override
  String get achPerfect => 'Full marks';

  @override
  String get achPerfectDesc => 'Get every question right in a quiz';

  @override
  String get achCourseDone => 'Course complete';

  @override
  String get achCourseDoneDesc => 'Finish every lesson in a course';

  @override
  String get achStreak3 => 'Warming up';

  @override
  String get achStreak3Desc => 'Study 3 days in a row';

  @override
  String get achStreak7 => 'Habit builder';

  @override
  String get achStreak7Desc => 'Study 7 days in a row';

  @override
  String get achMastered5 => 'Comeback';

  @override
  String get achMastered5Desc => 'Clear 5 questions from your mistake book';

  @override
  String get achLevel5 => 'Rising star';

  @override
  String get achLevel5Desc => 'Reach level 5';

  @override
  String get itemOutfitCardigan => 'Cozy cardigan';

  @override
  String get itemOutfitLabcoat => 'Lab coat';

  @override
  String get itemOutfitGraduation => 'Graduation gown';

  @override
  String get itemLookGlasses => 'Round glasses';

  @override
  String get itemLookStarClip => 'Star hair clip';

  @override
  String get itemPetCat => 'Cat';

  @override
  String get itemPetDog => 'Puppy';

  @override
  String get itemPetBunny => 'Bunny';

  @override
  String get itemPetDragon => 'Little dragon';

  @override
  String get itemPetScarf => 'Scarf';

  @override
  String get itemPetCrown => 'Crown';

  @override
  String get itemDecorPlant => 'Potted plant';

  @override
  String get itemDecorLamp => 'Desk lamp';

  @override
  String get itemDecorBookshelf => 'Bookshelf';

  @override
  String get itemDecorTelescope => 'Telescope';

  @override
  String get itemBgMint => 'Mint';

  @override
  String get itemBgPeach => 'Peach';

  @override
  String get itemBgLavender => 'Lavender';

  @override
  String get itemBgSky => 'Sky';

  @override
  String get learnerStage => 'Learning stage';

  @override
  String get tutorOfflineIntro =>
      'The AI tutor is offline right now. These lessons look related:';

  @override
  String get tutorOfflineNoMatch =>
      'The AI tutor is offline right now, and no lesson matched your question. Try different keywords, or browse the Courses tab.';

  @override
  String get tutorDeclined =>
      'I can\'t help with that one. Let\'s get back to learning — ask me about any subject!';

  @override
  String get tutorQuota =>
      'You\'ve used today\'s AI questions. They reset tomorrow — meanwhile, try the lessons and quizzes!';

  @override
  String get tutorNetworkError =>
      'Couldn\'t reach the AI tutor. Check your connection and try again.';

  @override
  String get tutorBusy => 'The AI tutor is busy. Please try again in a moment.';

  @override
  String tutorRemaining(int count) {
    return '$count AI questions left today';
  }

  @override
  String get aiDisclaimer =>
      'AI can make mistakes. Double-check important answers with your textbook or teacher.';

  @override
  String get askAiAboutThis => 'Ask the AI tutor';

  @override
  String askAiPrompt(String question, String answer) {
    return 'Please help me understand this question: \"$question\" The answer is \"$answer\". Why?';
  }

  @override
  String get attachPhoto => 'Add a photo';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get photoQuestionDefault =>
      'Please look at the question in this photo and help me solve it.';

  @override
  String get photoAttached => '[Photo]';

  @override
  String get aiGrading => 'The AI tutor is checking your answer…';

  @override
  String get aiFeedback => 'AI tutor feedback';

  @override
  String get tutorThinking => 'Thinking…';

  @override
  String get voiceComingSoon => 'Voice chat is coming soon';
}
