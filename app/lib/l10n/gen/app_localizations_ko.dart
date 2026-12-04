// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'AI 러닝';

  @override
  String get navHome => '홈';

  @override
  String get navCourses => '강좌';

  @override
  String get navTutor => 'AI 튜터';

  @override
  String get navShop => '상점';

  @override
  String get navProfile => '프로필';

  @override
  String greeting(String name) {
    return '안녕하세요, $name님!';
  }

  @override
  String get dailyLearning => '오늘의 학습';

  @override
  String get dailyLearningDesc => '짧은 수업으로 연속 학습 기록을 이어가세요.';

  @override
  String get aiTutorEntry => 'AI 튜터에게 질문';

  @override
  String get aiTutorEntryDesc => '텍스트, 사진, 음성으로 질문하세요';

  @override
  String get recommendedCourses => '추천 강좌';

  @override
  String get learningProgress => '학습 진도';

  @override
  String get dailyCheckIn => '매일 출석';

  @override
  String get checkInAction => '출석하기';

  @override
  String get checkInDone => '오늘 출석 완료';

  @override
  String get popularQuizzes => '인기 문제집';

  @override
  String get leaderboard => '랭킹';

  @override
  String get comingSoon => '곧 출시';

  @override
  String get coursesTitle => '강좌';

  @override
  String get domainMath => '수학';

  @override
  String get domainLanguage => '언어';

  @override
  String get domainScience => '자연과학';

  @override
  String get domainSocial => '사회과학';

  @override
  String get domainIT => '정보기술';

  @override
  String get domainArts => '예술과 생활';

  @override
  String get domainProfessional => '전문 지식';

  @override
  String get tutorWelcome => '안녕하세요! AI 선생님이에요. 오늘은 무엇을 배워 볼까요?';

  @override
  String get tutorInputHint => '질문을 입력하세요…';

  @override
  String get send => '보내기';

  @override
  String get shopTitle => '상점';

  @override
  String get coins => '코인';

  @override
  String get diamonds => '다이아몬드';

  @override
  String get shopNotice => '아이템은 꾸미기와 학습 보상 전용이며 시험에서 유리해지지 않습니다.';

  @override
  String get profileTitle => '프로필';

  @override
  String get settings => '설정';

  @override
  String get theme => '테마';

  @override
  String get themeSystem => '시스템 설정 따르기';

  @override
  String get themeLight => '라이트';

  @override
  String get themeDark => '다크';

  @override
  String get language => '언어';

  @override
  String get languageSystem => '시스템 설정 따르기';

  @override
  String get signOut => '로그아웃';

  @override
  String get login => '로그인';

  @override
  String get register => '계정 만들기';

  @override
  String get email => '이메일';

  @override
  String get password => '비밀번호';

  @override
  String get displayName => '닉네임';

  @override
  String get noAccount => '계정이 없으신가요? 가입하기';

  @override
  String get haveAccount => '이미 계정이 있으신가요? 로그인';

  @override
  String get errEmailInvalid => '올바른 이메일을 입력하세요';

  @override
  String get errPasswordShort => '비밀번호는 8자 이상이어야 합니다';

  @override
  String get errNameRequired => '이름을 입력하세요';

  @override
  String get errAuthFailed => '로그인에 실패했습니다. 다시 시도하세요.';

  @override
  String get devAuthNotice => '개발 모드: Firebase 연결 전까지 계정은 이 기기에만 저장됩니다.';

  @override
  String get lessons => '단원';

  @override
  String get quiz => '퀴즈';

  @override
  String get startQuiz => '퀴즈 시작';

  @override
  String lessonCount(int count) {
    return '$count개 단원';
  }

  @override
  String minutes(int count) {
    return '$count분';
  }

  @override
  String get markComplete => '단원 완료';

  @override
  String get completed => '완료';

  @override
  String get nextLesson => '다음 단원';

  @override
  String questionProgress(int current, int total) {
    return '$total문제 중 $current번';
  }

  @override
  String get submit => '정답 확인';

  @override
  String get next => '다음';

  @override
  String get finish => '결과 보기';

  @override
  String get correct => '정답!';

  @override
  String get incorrect => '오답';

  @override
  String get correctAnswer => '정답';

  @override
  String get explanation => '해설';

  @override
  String get referenceAnswer => '참고 답안';

  @override
  String get selfCheckPrompt => '참고 답안과 비교해 보세요. 맞혔나요?';

  @override
  String get iGotIt => '맞혔어요';

  @override
  String get notYet => '아직이요';

  @override
  String get answerHint => '답을 입력하세요';

  @override
  String get quizResult => '퀴즈 결과';

  @override
  String scoreLabel(int correct, int total) {
    return '$total문제 중 $correct문제 정답';
  }

  @override
  String get retry => '다시 풀기';

  @override
  String get backToCourse => '강좌로 돌아가기';

  @override
  String get mistakeBook => '오답 노트';

  @override
  String get mistakeBookEmpty => '복습할 오답이 없어요. 잘했어요!';

  @override
  String get mastered => '이제 알아요';

  @override
  String get noCoursesYet => '이 분야의 강좌는 곧 제공됩니다.';

  @override
  String get statsLessons => '완료한 단원';

  @override
  String get statsQuizzes => '응시한 퀴즈';

  @override
  String get statsAverage => '평균 정답률';

  @override
  String get quizHistory => '시험 기록';

  @override
  String get quizHistoryEmpty => '아직 시험 기록이 없어요.';

  @override
  String get levelElementary => '초등';

  @override
  String get levelJunior => '중등';

  @override
  String get levelSenior => '고등';

  @override
  String get levelAdult => '성인';

  @override
  String courseProgress(int done, int total) {
    return '단원 $done/$total';
  }

  @override
  String progressSummary(int done, int total) {
    return '$total개 단원 중 $done개 완료';
  }

  @override
  String get contentLanguageNote => '초기 교재는 현재 번체 중국어로만 제공됩니다.';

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
    return '$count일 연속';
  }

  @override
  String rewardXp(int amount) {
    return '+$amount XP';
  }

  @override
  String rewardCoins(int amount) {
    return '+$amount 코인';
  }

  @override
  String rewardDiamonds(int amount) {
    return '+$amount 다이아몬드';
  }

  @override
  String levelUp(int level) {
    return '레벨 업! 이제 Lv $level입니다';
  }

  @override
  String achievementUnlocked(String name) {
    return '업적 달성: $name';
  }

  @override
  String get achievements => '업적과 배지';

  @override
  String get myProgress => '나의 성장';

  @override
  String get dailyChallenge => '일일 도전';

  @override
  String get dailyChallengeDesc => '오늘 단원 1개와 퀴즈 1회 완료';

  @override
  String get weeklyChallenge => '주간 도전';

  @override
  String get weeklyChallengeDesc => '이번 주 단원 5개 완료';

  @override
  String get claim => '받기';

  @override
  String get claimed => '받음';

  @override
  String progressCount(int done, int total) {
    return '$done/$total';
  }

  @override
  String get locked => '잠김';

  @override
  String get buy => '구매';

  @override
  String get owned => '보유 중';

  @override
  String get equip => '사용';

  @override
  String get equipped => '사용 중';

  @override
  String buyConfirm(String item, String price) {
    return '$price(으)로 \'$item\'을(를) 구매할까요?';
  }

  @override
  String get cancel => '취소';

  @override
  String get notEnough => '아직 부족해요. 계속 공부해서 모아 보세요!';

  @override
  String purchased(String item) {
    return '\'$item\' 구매 완료!';
  }

  @override
  String get catTeacherOutfit => '선생님 옷';

  @override
  String get catTeacherLook => '선생님 외모';

  @override
  String get catPet => '펫';

  @override
  String get catPetOutfit => '펫 옷';

  @override
  String get catRoomDecor => '방 꾸미기';

  @override
  String get catAvatarBg => '프로필 배경';

  @override
  String get myRoom => '내 방';

  @override
  String petMoodHappy(String name) {
    return '오늘 공부해서 $name이(가) 기뻐해요!';
  }

  @override
  String petMoodOk(String name) {
    return '$name이(가) 오늘의 학습을 기다려요.';
  }

  @override
  String petMoodSleepy(String name) {
    return '$name이(가) 보고 싶어 해요. 조금 공부해서 깨워 주세요!';
  }

  @override
  String feedPet(int price) {
    return '간식 주기 ($price 코인)';
  }

  @override
  String get fedToday => '오늘은 이미 줬어요';

  @override
  String affection(int count) {
    return '친밀도 $count';
  }

  @override
  String get petStageEgg => '알';

  @override
  String get petStageBaby => '아기';

  @override
  String get petStageTeen => '성장기';

  @override
  String get petStageAdult => '성체';

  @override
  String get petGrowthHint => '레벨이 오르면 펫도 자라요.';

  @override
  String get noDecor => '상점에서 장식을 사서 방을 꾸며 보세요.';

  @override
  String get place => '배치';

  @override
  String get removeDecor => '치우기';

  @override
  String get leaderboardOffline => '랭킹은 온라인 계정 연결 후 열립니다.';

  @override
  String checkInReward(int count) {
    return '출석 완료! $count일 연속';
  }

  @override
  String get achFirstLesson => '첫걸음';

  @override
  String get achFirstLessonDesc => '첫 단원 완료';

  @override
  String get achLessons10 => '책벌레';

  @override
  String get achLessons10Desc => '단원 10개 완료';

  @override
  String get achFirstQuiz => '첫 도전';

  @override
  String get achFirstQuizDesc => '첫 퀴즈 완료';

  @override
  String get achPerfect => '만점';

  @override
  String get achPerfectDesc => '퀴즈 모두 정답';

  @override
  String get achCourseDone => '강좌 완료';

  @override
  String get achCourseDoneDesc => '강좌 하나의 모든 단원 완료';

  @override
  String get achStreak3 => '워밍업';

  @override
  String get achStreak3Desc => '3일 연속 학습';

  @override
  String get achStreak7 => '습관 만들기';

  @override
  String get achStreak7Desc => '7일 연속 학습';

  @override
  String get achMastered5 => '오답 극복';

  @override
  String get achMastered5Desc => '오답 노트에서 5문제 해결';

  @override
  String get achLevel5 => '떠오르는 별';

  @override
  String get achLevel5Desc => 'Lv 5 달성';

  @override
  String get itemOutfitCardigan => '포근한 카디건';

  @override
  String get itemOutfitLabcoat => '실험 가운';

  @override
  String get itemOutfitGraduation => '졸업 가운';

  @override
  String get itemLookGlasses => '동그란 안경';

  @override
  String get itemLookStarClip => '별 머리핀';

  @override
  String get itemPetCat => '고양이';

  @override
  String get itemPetDog => '강아지';

  @override
  String get itemPetBunny => '토끼';

  @override
  String get itemPetDragon => '꼬마 용';

  @override
  String get itemPetScarf => '목도리';

  @override
  String get itemPetCrown => '왕관';

  @override
  String get itemDecorPlant => '화분';

  @override
  String get itemDecorLamp => '스탠드';

  @override
  String get itemDecorBookshelf => '책장';

  @override
  String get itemDecorTelescope => '망원경';

  @override
  String get itemBgMint => '민트';

  @override
  String get itemBgPeach => '피치';

  @override
  String get itemBgLavender => '라벤더';

  @override
  String get itemBgSky => '하늘';

  @override
  String get learnerStage => '학습 단계';

  @override
  String get tutorOfflineIntro => 'AI 선생님이 지금 오프라인이에요. 관련 단원을 찾았어요:';

  @override
  String get tutorOfflineNoMatch =>
      'AI 선생님이 오프라인이고 관련 단원도 찾지 못했어요. 다른 키워드로 시도하거나 강좌 탭을 둘러보세요.';

  @override
  String get tutorDeclined => '그 질문에는 답할 수 없어요. 다시 공부로 돌아가요. 어떤 과목이든 물어보세요!';

  @override
  String get tutorQuota => '오늘의 AI 질문 횟수를 다 썼어요. 내일 초기화돼요. 그동안 강좌와 퀴즈를 해 보세요!';

  @override
  String get tutorNetworkError => 'AI 선생님과 연결할 수 없어요. 인터넷 연결을 확인하고 다시 시도하세요.';

  @override
  String get tutorBusy => 'AI 선생님이 바빠요. 잠시 후 다시 시도하세요.';

  @override
  String tutorRemaining(int count) {
    return '오늘 $count번 더 질문할 수 있어요';
  }

  @override
  String get aiDisclaimer => 'AI도 틀릴 수 있어요. 중요한 답은 교과서나 선생님께 다시 확인하세요.';

  @override
  String get askAiAboutThis => 'AI 선생님께 묻기';

  @override
  String askAiPrompt(String question, String answer) {
    return '이 문제를 알려 주세요: \"$question\" 정답은 \"$answer\"이에요. 왜 그런가요?';
  }

  @override
  String get attachPhoto => '사진 추가';

  @override
  String get removePhoto => '사진 삭제';

  @override
  String get photoQuestionDefault => '사진 속 문제를 보고 푸는 방법을 알려 주세요.';

  @override
  String get photoAttached => '[사진]';

  @override
  String get aiGrading => 'AI 선생님이 채점 중…';

  @override
  String get aiFeedback => 'AI 선생님의 피드백';

  @override
  String get tutorThinking => '생각 중…';

  @override
  String get voiceComingSoon => '음성 대화는 곧 제공됩니다';
}
