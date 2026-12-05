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

  @override
  String get community => 'Community';

  @override
  String get communityEntryDesc =>
      'Discuss, share notes and study with friends';

  @override
  String get communityRules =>
      'Be kind. Never share your phone number, address, school or passwords. Report anything that makes you uncomfortable.';

  @override
  String get forum => 'Forum';

  @override
  String get friends => 'Friends';

  @override
  String get groups => 'Groups';

  @override
  String get all => 'All';

  @override
  String get friendsFeed => 'Friends';

  @override
  String get newPost => 'New post';

  @override
  String get noPosts => 'No posts yet. Start the conversation!';

  @override
  String get kindDiscussion => 'Question';

  @override
  String get kindNote => 'Study note';

  @override
  String get subject => 'Subject';

  @override
  String get noSubject => 'No subject';

  @override
  String get postTitle => 'Title';

  @override
  String get postBody => 'Content';

  @override
  String get safetyReminder =>
      'Posts with phone numbers, emails, links or rude words are blocked automatically.';

  @override
  String get publish => 'Publish';

  @override
  String get postUnavailable => 'This post is no longer available.';

  @override
  String get report => 'Report';

  @override
  String blockMember(String name) {
    return 'Block $name';
  }

  @override
  String get blockedNotice =>
      'Blocked. You will no longer see their posts or messages.';

  @override
  String get delete => 'Delete';

  @override
  String repliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count replies',
      one: '1 reply',
      zero: 'No replies',
    );
    return '$_temp0';
  }

  @override
  String get writeReply => 'Write a reply…';

  @override
  String get reportTitle => 'Why are you reporting this?';

  @override
  String get reportHint =>
      'A moderator will review it. The person will not know who reported.';

  @override
  String get reasonSpam => 'Spam or advertising';

  @override
  String get reasonBullying => 'Bullying or harassment';

  @override
  String get reasonInappropriate => 'Inappropriate content';

  @override
  String get reasonPersonalInfo => 'Shares personal information';

  @override
  String get reasonOther => 'Something else';

  @override
  String get reportThanks => 'Thanks for reporting. We will take a look.';

  @override
  String get refuseEmpty => 'Please write something first.';

  @override
  String get refuseTooLong => 'That is too long. Please shorten it.';

  @override
  String get refusePersonalInfo =>
      'For your safety, phone numbers, emails, addresses and contact IDs cannot be shared.';

  @override
  String get refuseLink => 'Links cannot be posted.';

  @override
  String get refuseInappropriate => 'Please use kind words.';

  @override
  String get refuseSuspended =>
      'Your community access is paused by a moderator.';

  @override
  String get refuseNotFound => 'No match for that code.';

  @override
  String get refuseSelf => 'That is your own code.';

  @override
  String get refuseAlready => 'Already done.';

  @override
  String get refuseNotFriends => 'You can chat only with friends.';

  @override
  String get refuseChatOff => 'Private chat is turned off by a parent.';

  @override
  String get refuseBlocked => 'Not available because of a block.';

  @override
  String get refuseNotAllowed => 'You do not have permission for this.';

  @override
  String get myMemberCode => 'My member code';

  @override
  String get memberCodeHint =>
      'Share it only with people you know in real life.';

  @override
  String get memberCodeLabel => 'Code';

  @override
  String get confirm => 'OK';

  @override
  String get addFriend => 'Add friend';

  @override
  String get friendRequestSent => 'Friend request sent.';

  @override
  String get friendRequests => 'Friend requests';

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String get noFriends => 'No friends yet. Add one with their member code.';

  @override
  String get requestPending => 'Waiting for reply';

  @override
  String get blockedMembers => 'Blocked';

  @override
  String get unblock => 'Unblock';

  @override
  String get removeFriend => 'Remove friend';

  @override
  String get chatSafety =>
      'Never share passwords or meet strangers. Long-press a message to report it.';

  @override
  String get typeMessage => 'Message';

  @override
  String get createGroup => 'Create group';

  @override
  String get joinGroup => 'Join with code';

  @override
  String get joinedGroup => 'Joined the group.';

  @override
  String get groupName => 'Group name';

  @override
  String get groupsHint =>
      'Study together: share questions and notes with your group.';

  @override
  String get groupsTeacherHint =>
      'Create a class, share its code with students, then assign courses as homework.';

  @override
  String get noGroups => 'You are not in any group yet.';

  @override
  String memberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
    );
    return '$_temp0';
  }

  @override
  String homeworkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count assignments',
      one: '1 assignment',
    );
    return '$_temp0';
  }

  @override
  String get groupCode => 'Group code';

  @override
  String get groupCodeHint => 'Members join with this code.';

  @override
  String get homework => 'Homework';

  @override
  String get assignHomework => 'Assign';

  @override
  String get noHomework => 'No homework assigned.';

  @override
  String get done => 'Done';

  @override
  String get groupDiscussion => 'Group discussion';

  @override
  String get leaveGroup => 'Leave group';

  @override
  String get deleteGroup => 'Delete group';

  @override
  String get tapForProgress => 'Tap to see each student';

  @override
  String get noStudentsYet => 'No students have joined yet.';

  @override
  String classCompletion(int done, int total) {
    return '$done of $total students finished';
  }

  @override
  String get family => 'Family';

  @override
  String get familyParentHint =>
      'Ask your child for their member code (Profile › Family). They must approve the link.';

  @override
  String get familyChildHint =>
      'Give this code to your parent so they can follow your learning.';

  @override
  String get linkChild => 'Link a child';

  @override
  String get linkRequested =>
      'Request sent. Waiting for your child to approve.';

  @override
  String get noChildren => 'No linked children yet.';

  @override
  String get noParents => 'No parent linked.';

  @override
  String get linkedParent => 'Linked parent';

  @override
  String get parentWantsLink => 'Wants to link as your parent';

  @override
  String get unlink => 'Unlink';

  @override
  String get waitingForChild => 'Waiting for your child to approve.';

  @override
  String childSummary(int lessons, int quizzes, String average, int mistakes) {
    return '$lessons lessons · $quizzes quizzes · average $average · $mistakes to review';
  }

  @override
  String get allowChat => 'Allow private chat';

  @override
  String get allowChatHint => 'Forum and groups stay available.';

  @override
  String get teacherStudio => 'Teacher studio';

  @override
  String get studioHint =>
      'Write courses and send them for review. Approved courses appear for every learner.';

  @override
  String get newCourse => 'New course';

  @override
  String get noCourses => 'No courses yet.';

  @override
  String get untitled => 'Untitled';

  @override
  String questionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
    );
    return '$_temp0';
  }

  @override
  String get statusDraft => 'Draft';

  @override
  String get statusPending => 'Waiting for review';

  @override
  String get statusPublished => 'Published';

  @override
  String get statusRejected => 'Needs changes';

  @override
  String get reviewerNote => 'Reviewer note';

  @override
  String get pendingLocked =>
      'This course is waiting for review and cannot be edited.';

  @override
  String get publishedLocked =>
      'This course is published. Ask an administrator to take it down before editing.';

  @override
  String get courseTitle => 'Course title';

  @override
  String get courseSummary => 'Summary';

  @override
  String get minutesShort => 'Min.';

  @override
  String get addLesson => 'Add lesson';

  @override
  String get editLesson => 'Edit lesson';

  @override
  String get lessonTitle => 'Lesson title';

  @override
  String get lessonBody => 'Lesson text';

  @override
  String get lessonBodyHint =>
      'Separate paragraphs with a blank line. Start a line with \"## \" for a heading.';

  @override
  String get noLessonsYet => 'No lessons yet.';

  @override
  String get addQuestion => 'Add question';

  @override
  String get noQuestionsYet => 'No questions yet.';

  @override
  String get typeSingle => 'Multiple choice';

  @override
  String get typeFill => 'Fill in';

  @override
  String get questionPrompt => 'Question';

  @override
  String optionN(int n) {
    return 'Option $n';
  }

  @override
  String get markCorrectHint => 'Select the circle next to the correct option.';

  @override
  String get acceptedAnswers => 'Accepted answers';

  @override
  String get acceptedAnswersHint =>
      'Separate several accepted answers with commas.';

  @override
  String get explanationOptional => 'Explanation (optional)';

  @override
  String get questionIncomplete =>
      'Please fill in the question and its answer.';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved.';

  @override
  String get saveDraft => 'Save draft';

  @override
  String get submitForReview => 'Submit for review';

  @override
  String get submittedForReview => 'Sent for review.';

  @override
  String get cannotSubmit => 'Not ready yet';

  @override
  String get problemNoTitle => 'Add a course title.';

  @override
  String get problemNoSummary => 'Add a summary.';

  @override
  String get problemNoLessons => 'Add at least one lesson.';

  @override
  String get problemNoQuiz => 'Add at least one question.';

  @override
  String get problemContent =>
      'Some text contains links, contact details or inappropriate words.';

  @override
  String get reviewPolicy =>
      'A person reviews every course before it is published, including AI-assisted material.';

  @override
  String get preview => 'Preview';

  @override
  String get adminConsole => 'Admin console';

  @override
  String get overview => 'Overview';

  @override
  String get reports => 'Reports';

  @override
  String get courseReview => 'Course review';

  @override
  String get members => 'Members';

  @override
  String get forumPosts => 'Posts';

  @override
  String get openReports => 'Open reports';

  @override
  String get pendingCourses => 'Courses to review';

  @override
  String get teacherCourses => 'Teacher courses';

  @override
  String get noReports => 'No open reports.';

  @override
  String reportedBy(String reporter, String author) {
    return '$reporter reported $author';
  }

  @override
  String get dismissReport => 'Keep';

  @override
  String get removeContent => 'Remove';

  @override
  String get suspendAuthor => 'Suspend author';

  @override
  String get reviewChecklist =>
      'Check accuracy, age fit, sources and safety before approving.';

  @override
  String get noPendingCourses => 'No courses waiting for review.';

  @override
  String get approveCourse => 'Approve';

  @override
  String get rejectCourse => 'Send back';

  @override
  String get rejectReason => 'What should the teacher change?';

  @override
  String get rejectReasonRequired => 'Please give a reason.';

  @override
  String get suspended => 'Suspended';

  @override
  String get roleLearner => 'Learner';

  @override
  String get roleParent => 'Parent';

  @override
  String get roleTeacher => 'Teacher';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get devRole => 'Account type (testing)';

  @override
  String get devRoleHint =>
      'Only in the development build. Real roles are set by administrators.';

  @override
  String get notifications => 'Notifications';

  @override
  String get notificationSettings => 'Notification settings';

  @override
  String get inboxEmpty => 'All caught up!';

  @override
  String get inboxDaily => 'You haven\'t finished today\'s learning yet.';

  @override
  String inboxMistakes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
    );
    return '$_temp0 in your mistake book to review.';
  }

  @override
  String inboxHomework(String course) {
    return 'Homework to finish: $course';
  }

  @override
  String inboxApproved(String course) {
    return 'Your course \"$course\" is now published.';
  }

  @override
  String inboxRejected(String course) {
    return 'Your course \"$course\" needs changes.';
  }

  @override
  String inboxFriend(String name) {
    return '$name wants to be your friend.';
  }

  @override
  String inboxFamily(String name) {
    return '$name wants to link as your parent.';
  }

  @override
  String inboxReply(String name, String post) {
    return '$name replied to \"$post\".';
  }

  @override
  String get notifyDaily => 'Daily learning reminder';

  @override
  String get notifyDailyDesc => 'When today\'s learning is not done yet';

  @override
  String get notifyExam => 'Quiz and review reminders';

  @override
  String get notifyExamDesc => 'Questions waiting in your mistake book';

  @override
  String get notifyCourse => 'Course reminders';

  @override
  String get notifyCourseDesc =>
      'Homework from classes and course review results';

  @override
  String get notifyCommunity => 'Community';

  @override
  String get notifyCommunityDesc =>
      'Friend and family requests, replies to your posts';

  @override
  String get notifyRewards => 'Game rewards';

  @override
  String get notifyRewardsDesc => 'XP and coin messages after learning';

  @override
  String get reminderTime => 'Reminder time';

  @override
  String get pushNotice =>
      'Reminders appear in the app now. Phone notifications start once the app is connected to the cloud service.';

  @override
  String get about => 'About and help';

  @override
  String get version => 'Version';

  @override
  String get help => 'How to use';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get termsOfService => 'Terms of service';

  @override
  String get licenses => 'Open-source licences';

  @override
  String get sendFeedback => 'Send feedback';

  @override
  String get sendFeedbackDesc => 'Report a problem or suggest an idea';

  @override
  String get feedbackBug => 'Problem';

  @override
  String get feedbackSuggestion => 'Idea';

  @override
  String get feedbackContent => 'Course content';

  @override
  String get feedbackBody => 'What happened, or what would help?';

  @override
  String get feedbackThanks => 'Thank you! The team will read it.';

  @override
  String get feedbackInbox => 'Feedback';

  @override
  String get noFeedback => 'No feedback yet.';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'Your learning records, coins, items, posts, chats, friends and family links will be erased. This cannot be undone.';
}
