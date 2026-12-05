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
    return '단원 $count개';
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

  @override
  String get community => '학습 커뮤니티';

  @override
  String get communityEntryDesc => '질문하고, 노트를 나누고, 친구와 함께 공부해요';

  @override
  String get communityRules =>
      '친절하게 말해요. 전화번호, 주소, 학교, 비밀번호는 공개하지 마세요. 불편한 내용은 신고해 주세요.';

  @override
  String get forum => '토론 게시판';

  @override
  String get friends => '친구';

  @override
  String get groups => '스터디 그룹';

  @override
  String get all => '전체';

  @override
  String get friendsFeed => '친구 소식';

  @override
  String get newPost => '글쓰기';

  @override
  String get noPosts => '아직 글이 없어요. 첫 글을 남겨 보세요!';

  @override
  String get kindDiscussion => '질문·토론';

  @override
  String get kindNote => '노트 공유';

  @override
  String get subject => '과목';

  @override
  String get noSubject => '분류 없음';

  @override
  String get postTitle => '제목';

  @override
  String get postBody => '내용';

  @override
  String get safetyReminder => '전화번호, 이메일, 링크, 부적절한 표현이 있으면 자동으로 차단돼요.';

  @override
  String get publish => '게시';

  @override
  String get postUnavailable => '이 글은 더 이상 볼 수 없어요.';

  @override
  String get report => '신고';

  @override
  String blockMember(String name) {
    return '$name 차단';
  }

  @override
  String get blockedNotice => '차단했어요. 이제 이 사람의 글과 메시지가 보이지 않아요.';

  @override
  String get delete => '삭제';

  @override
  String repliesCount(int count) {
    return '댓글 $count개';
  }

  @override
  String get writeReply => '댓글 쓰기…';

  @override
  String get reportTitle => '신고 사유';

  @override
  String get reportHint => '관리자가 확인해요. 누가 신고했는지 상대방은 알 수 없어요.';

  @override
  String get reasonSpam => '스팸·광고';

  @override
  String get reasonBullying => '괴롭힘·희롱';

  @override
  String get reasonInappropriate => '부적절한 내용';

  @override
  String get reasonPersonalInfo => '개인정보 노출';

  @override
  String get reasonOther => '기타';

  @override
  String get reportThanks => '신고해 주셔서 감사해요. 확인할게요.';

  @override
  String get refuseEmpty => '먼저 내용을 입력해 주세요.';

  @override
  String get refuseTooLong => '너무 길어요. 조금 줄여 주세요.';

  @override
  String get refusePersonalInfo => '안전을 위해 전화번호, 이메일, 주소, 메신저 ID는 공유할 수 없어요.';

  @override
  String get refuseLink => '링크는 올릴 수 없어요.';

  @override
  String get refuseInappropriate => '친절한 말을 사용해 주세요.';

  @override
  String get refuseSuspended => '관리자가 커뮤니티 이용을 일시 정지했어요.';

  @override
  String get refuseNotFound => '해당 코드를 찾을 수 없어요.';

  @override
  String get refuseSelf => '내 코드예요.';

  @override
  String get refuseAlready => '이미 처리됐어요.';

  @override
  String get refuseNotFriends => '친구와만 채팅할 수 있어요.';

  @override
  String get refuseChatOff => '보호자가 개인 채팅을 꺼 두었어요.';

  @override
  String get refuseBlocked => '차단 설정 때문에 할 수 없어요.';

  @override
  String get refuseNotAllowed => '권한이 없어요.';

  @override
  String get myMemberCode => '내 회원 코드';

  @override
  String get memberCodeHint => '실제로 아는 사람에게만 알려 주세요.';

  @override
  String get memberCodeLabel => '코드';

  @override
  String get confirm => '확인';

  @override
  String get addFriend => '친구 추가';

  @override
  String get friendRequestSent => '친구 요청을 보냈어요.';

  @override
  String get friendRequests => '친구 요청';

  @override
  String get accept => '수락';

  @override
  String get decline => '거절';

  @override
  String get noFriends => '아직 친구가 없어요. 회원 코드로 추가해 보세요.';

  @override
  String get requestPending => '응답 대기 중';

  @override
  String get blockedMembers => '차단 목록';

  @override
  String get unblock => '차단 해제';

  @override
  String get removeFriend => '친구 삭제';

  @override
  String get chatSafety =>
      '비밀번호를 알려 주거나 모르는 사람을 만나지 마세요. 메시지를 길게 누르면 신고할 수 있어요.';

  @override
  String get typeMessage => '메시지 입력';

  @override
  String get createGroup => '그룹 만들기';

  @override
  String get joinGroup => '코드로 참여';

  @override
  String get joinedGroup => '그룹에 참여했어요.';

  @override
  String get groupName => '그룹 이름';

  @override
  String get groupsHint => '함께 공부해요: 그룹에서 질문과 노트를 나눠요.';

  @override
  String get groupsTeacherHint => '반을 만들고 코드를 학생과 공유한 뒤 강좌를 과제로 내 주세요.';

  @override
  String get noGroups => '아직 참여한 그룹이 없어요.';

  @override
  String memberCount(int count) {
    return '멤버 $count명';
  }

  @override
  String homeworkCount(int count) {
    return '과제 $count개';
  }

  @override
  String get groupCode => '그룹 코드';

  @override
  String get groupCodeHint => '멤버는 이 코드로 참여해요.';

  @override
  String get homework => '과제';

  @override
  String get assignHomework => '과제 내기';

  @override
  String get noHomework => '과제가 없어요.';

  @override
  String get done => '완료';

  @override
  String get groupDiscussion => '그룹 토론';

  @override
  String get leaveGroup => '그룹 나가기';

  @override
  String get deleteGroup => '그룹 삭제';

  @override
  String get tapForProgress => '눌러서 학생별 진도 보기';

  @override
  String get noStudentsYet => '아직 참여한 학생이 없어요.';

  @override
  String classCompletion(int done, int total) {
    return '$total명 중 $done명 완료';
  }

  @override
  String get family => '가족';

  @override
  String get familyParentHint => '자녀에게 회원 코드(프로필 › 가족)를 받아 주세요. 자녀가 승인하면 연결돼요.';

  @override
  String get familyChildHint => '이 코드를 보호자에게 알려 주면 학습 상황을 볼 수 있어요.';

  @override
  String get linkChild => '자녀 연결';

  @override
  String get linkRequested => '요청을 보냈어요. 자녀의 승인을 기다려요.';

  @override
  String get noChildren => '연결된 자녀가 없어요.';

  @override
  String get noParents => '연결된 보호자가 없어요.';

  @override
  String get linkedParent => '연결된 보호자';

  @override
  String get parentWantsLink => '보호자로 연결을 요청했어요';

  @override
  String get unlink => '연결 해제';

  @override
  String get waitingForChild => '자녀의 승인을 기다리는 중이에요.';

  @override
  String childSummary(int lessons, int quizzes, String average, int mistakes) {
    return '단원 $lessons개 · 퀴즈 $quizzes회 · 평균 $average · 복습 $mistakes문제';
  }

  @override
  String get allowChat => '개인 채팅 허용';

  @override
  String get allowChatHint => '게시판과 그룹은 계속 이용할 수 있어요.';

  @override
  String get teacherStudio => '교사 스튜디오';

  @override
  String get studioHint => '강좌를 만들어 심사를 요청하세요. 승인되면 모든 학습자에게 공개돼요.';

  @override
  String get newCourse => '새 강좌';

  @override
  String get noCourses => '아직 강좌가 없어요.';

  @override
  String get untitled => '제목 없음';

  @override
  String questionCount(int count) {
    return '$count문제';
  }

  @override
  String get statusDraft => '초안';

  @override
  String get statusPending => '심사 중';

  @override
  String get statusPublished => '공개됨';

  @override
  String get statusRejected => '수정 필요';

  @override
  String get reviewerNote => '심사 의견';

  @override
  String get pendingLocked => '심사 중이라 수정할 수 없어요.';

  @override
  String get publishedLocked => '공개된 강좌예요. 수정하려면 관리자에게 비공개를 요청하세요.';

  @override
  String get courseTitle => '강좌 이름';

  @override
  String get courseSummary => '소개';

  @override
  String get minutesShort => '분';

  @override
  String get addLesson => '단원 추가';

  @override
  String get editLesson => '단원 수정';

  @override
  String get lessonTitle => '단원 이름';

  @override
  String get lessonBody => '교재 내용';

  @override
  String get lessonBodyHint => '문단 사이는 한 줄 띄워요. \"## \"로 시작하면 소제목이 돼요.';

  @override
  String get noLessonsYet => '단원이 없어요.';

  @override
  String get addQuestion => '문제 추가';

  @override
  String get noQuestionsYet => '문제가 없어요.';

  @override
  String get typeSingle => '객관식';

  @override
  String get typeFill => '빈칸 채우기';

  @override
  String get questionPrompt => '문제';

  @override
  String optionN(int n) {
    return '보기 $n';
  }

  @override
  String get markCorrectHint => '정답 보기 앞의 동그라미를 선택하세요.';

  @override
  String get acceptedAnswers => '정답';

  @override
  String get acceptedAnswersHint => '여러 정답은 쉼표로 구분해요.';

  @override
  String get explanationOptional => '해설 (선택)';

  @override
  String get questionIncomplete => '문제와 정답을 입력해 주세요.';

  @override
  String get save => '저장';

  @override
  String get saved => '저장했어요.';

  @override
  String get saveDraft => '초안 저장';

  @override
  String get submitForReview => '심사 요청';

  @override
  String get submittedForReview => '심사를 요청했어요.';

  @override
  String get cannotSubmit => '아직 제출할 수 없어요';

  @override
  String get problemNoTitle => '강좌 이름을 입력하세요.';

  @override
  String get problemNoSummary => '소개를 입력하세요.';

  @override
  String get problemNoLessons => '단원을 하나 이상 추가하세요.';

  @override
  String get problemNoQuiz => '문제를 하나 이상 추가하세요.';

  @override
  String get problemContent => '링크, 연락처 또는 부적절한 표현이 포함돼 있어요.';

  @override
  String get reviewPolicy => 'AI로 만든 자료를 포함해 모든 강좌는 사람이 심사한 뒤 공개돼요.';

  @override
  String get preview => '미리보기';

  @override
  String get adminConsole => '관리자 콘솔';

  @override
  String get overview => '개요';

  @override
  String get reports => '신고';

  @override
  String get courseReview => '강좌 심사';

  @override
  String get members => '회원';

  @override
  String get forumPosts => '게시글';

  @override
  String get openReports => '처리 대기 신고';

  @override
  String get pendingCourses => '심사 대기 강좌';

  @override
  String get teacherCourses => '교사 강좌';

  @override
  String get noReports => '처리할 신고가 없어요.';

  @override
  String reportedBy(String reporter, String author) {
    return '$reporter 님이 $author 님을 신고';
  }

  @override
  String get dismissReport => '유지';

  @override
  String get removeContent => '삭제';

  @override
  String get suspendAuthor => '작성자 정지';

  @override
  String get reviewChecklist => '승인 전에 정확성, 연령 적합성, 출처, 안전성을 확인하세요.';

  @override
  String get noPendingCourses => '심사 대기 강좌가 없어요.';

  @override
  String get approveCourse => '승인';

  @override
  String get rejectCourse => '반려';

  @override
  String get rejectReason => '수정할 부분을 알려 주세요';

  @override
  String get rejectReasonRequired => '사유를 입력해 주세요.';

  @override
  String get suspended => '정지됨';

  @override
  String get roleLearner => '학습자';

  @override
  String get roleParent => '보호자';

  @override
  String get roleTeacher => '교사';

  @override
  String get roleAdmin => '관리자';

  @override
  String get devRole => '계정 유형 (테스트용)';

  @override
  String get devRoleHint => '개발 버전에서만 보여요. 실제 역할은 관리자가 정해요.';

  @override
  String get notifications => '알림';

  @override
  String get notificationSettings => '알림 설정';

  @override
  String get inboxEmpty => '새 알림이 없어요!';

  @override
  String get inboxDaily => '오늘의 학습을 아직 끝내지 않았어요.';

  @override
  String inboxMistakes(int count) {
    return '오답 노트에 복습할 문제가 $count개 있어요.';
  }

  @override
  String inboxHomework(String course) {
    return '끝내야 할 과제: $course';
  }

  @override
  String inboxApproved(String course) {
    return '강좌 \"$course\"가 공개됐어요.';
  }

  @override
  String inboxRejected(String course) {
    return '강좌 \"$course\"에 수정이 필요해요.';
  }

  @override
  String inboxFriend(String name) {
    return '$name 님이 친구 요청을 보냈어요.';
  }

  @override
  String inboxFamily(String name) {
    return '$name 님이 보호자 연결을 요청했어요.';
  }

  @override
  String inboxReply(String name, String post) {
    return '$name 님이 \"$post\"에 댓글을 남겼어요.';
  }

  @override
  String get notifyDaily => '매일 학습 알림';

  @override
  String get notifyDailyDesc => '오늘의 학습을 끝내지 않았을 때';

  @override
  String get notifyExam => '시험·복습 알림';

  @override
  String get notifyExamDesc => '오답 노트에 복습할 문제가 있을 때';

  @override
  String get notifyCourse => '강좌 알림';

  @override
  String get notifyCourseDesc => '반 과제와 강좌 심사 결과';

  @override
  String get notifyCommunity => '커뮤니티 알림';

  @override
  String get notifyCommunityDesc => '친구·가족 요청, 내 글의 댓글';

  @override
  String get notifyRewards => '보상 알림';

  @override
  String get notifyRewardsDesc => '학습 후 경험치·코인 메시지';

  @override
  String get reminderTime => '알림 시간';

  @override
  String get pushNotice => '지금은 앱 안에서 알려 드려요. 클라우드에 연결되면 휴대폰 알림도 보내요.';

  @override
  String get about => '정보 및 도움말';

  @override
  String get version => '버전';

  @override
  String get help => '사용 방법';

  @override
  String get privacyPolicy => '개인정보 처리방침';

  @override
  String get termsOfService => '이용약관';

  @override
  String get licenses => '오픈소스 라이선스';

  @override
  String get sendFeedback => '의견 보내기';

  @override
  String get sendFeedbackDesc => '문제 신고나 아이디어 제안';

  @override
  String get feedbackBug => '오류';

  @override
  String get feedbackSuggestion => '제안';

  @override
  String get feedbackContent => '교재 내용';

  @override
  String get feedbackBody => '무슨 일이 있었나요? 무엇이 도움이 될까요?';

  @override
  String get feedbackThanks => '고마워요! 팀이 꼼꼼히 읽을게요.';

  @override
  String get feedbackInbox => '의견';

  @override
  String get noFeedback => '아직 의견이 없어요.';

  @override
  String get deleteAccount => '계정 삭제';

  @override
  String get deleteAccountTitle => '계정을 삭제할까요?';

  @override
  String get deleteAccountBody =>
      '학습 기록, 코인과 아이템, 글, 채팅, 친구와 가족 연결이 모두 삭제되며 되돌릴 수 없어요.';
}
