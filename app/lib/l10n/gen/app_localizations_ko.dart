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
  String get tutorNotConnected =>
      'AI 서비스가 아직 연결되지 않았습니다. 4단계에서 안전한 백엔드를 통해 연결됩니다.';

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
}
