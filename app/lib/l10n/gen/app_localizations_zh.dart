// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'AI 智慧學習';

  @override
  String get navHome => '首頁';

  @override
  String get navCourses => '課程';

  @override
  String get navTutor => 'AI 家教';

  @override
  String get navShop => '商城';

  @override
  String get navProfile => '個人資料';

  @override
  String greeting(String name) {
    return '嗨，$name！';
  }

  @override
  String get dailyLearning => '今日學習';

  @override
  String get dailyLearningDesc => '完成一堂短課，保持連續學習紀錄。';

  @override
  String get aiTutorEntry => '詢問 AI 家教';

  @override
  String get aiTutorEntryDesc => '可用文字、拍照或語音提問';

  @override
  String get recommendedCourses => '推薦課程';

  @override
  String get learningProgress => '學習進度';

  @override
  String get dailyCheckIn => '每日簽到';

  @override
  String get checkInAction => '簽到';

  @override
  String get checkInDone => '今天已簽到';

  @override
  String get popularQuizzes => '熱門題庫';

  @override
  String get leaderboard => '學習排行榜';

  @override
  String get comingSoon => '即將推出';

  @override
  String get coursesTitle => '課程';

  @override
  String get domainMath => '數學';

  @override
  String get domainLanguage => '語言';

  @override
  String get domainScience => '自然科學';

  @override
  String get domainSocial => '社會科學';

  @override
  String get domainIT => '資訊科技';

  @override
  String get domainArts => '藝術與生活';

  @override
  String get domainProfessional => '專業知識';

  @override
  String get tutorWelcome => '嗨！我是你的 AI 老師，今天想學什麼呢？';

  @override
  String get tutorInputHint => '輸入你的問題…';

  @override
  String get tutorNotConnected => 'AI 服務尚未連接，將於第四階段透過安全後端串接。';

  @override
  String get send => '送出';

  @override
  String get shopTitle => '商城';

  @override
  String get coins => '金幣';

  @override
  String get diamonds => '鑽石';

  @override
  String get shopNotice => '商品僅供裝飾與學習獎勵，不會提供任何考試優勢。';

  @override
  String get profileTitle => '個人資料';

  @override
  String get settings => '設定';

  @override
  String get theme => '主題';

  @override
  String get themeSystem => '跟隨系統';

  @override
  String get themeLight => '淺色';

  @override
  String get themeDark => '深色';

  @override
  String get language => '語言';

  @override
  String get languageSystem => '跟隨系統';

  @override
  String get signOut => '登出';

  @override
  String get login => '登入';

  @override
  String get register => '註冊帳號';

  @override
  String get email => '電子郵件';

  @override
  String get password => '密碼';

  @override
  String get displayName => '暱稱';

  @override
  String get noAccount => '還沒有帳號？立即註冊';

  @override
  String get haveAccount => '已有帳號？前往登入';

  @override
  String get errEmailInvalid => '請輸入有效的電子郵件';

  @override
  String get errPasswordShort => '密碼至少需要 8 個字元';

  @override
  String get errNameRequired => '請輸入暱稱';

  @override
  String get errAuthFailed => '登入失敗，請再試一次。';

  @override
  String get devAuthNotice => '開發模式：在連接 Firebase 之前，帳號只保存在這台裝置上。';

  @override
  String get lessons => '課程單元';

  @override
  String get quiz => '小考';

  @override
  String get startQuiz => '開始小考';

  @override
  String lessonCount(int count) {
    return '$count 個單元';
  }

  @override
  String minutes(int count) {
    return '$count 分鐘';
  }

  @override
  String get markComplete => '完成本單元';

  @override
  String get completed => '已完成';

  @override
  String get nextLesson => '下一個單元';

  @override
  String questionProgress(int current, int total) {
    return '第 $current 題／共 $total 題';
  }

  @override
  String get submit => '確認答案';

  @override
  String get next => '下一題';

  @override
  String get finish => '查看成績';

  @override
  String get correct => '答對了！';

  @override
  String get incorrect => '答錯了';

  @override
  String get correctAnswer => '正確答案';

  @override
  String get explanation => '解析';

  @override
  String get referenceAnswer => '參考答案';

  @override
  String get selfCheckPrompt => '請對照參考答案，你答對了嗎？';

  @override
  String get iGotIt => '我答對了';

  @override
  String get notYet => '還不會';

  @override
  String get answerHint => '輸入你的答案';

  @override
  String get quizResult => '小考成績';

  @override
  String scoreLabel(int correct, int total) {
    return '答對 $correct / $total 題';
  }

  @override
  String get retry => '再考一次';

  @override
  String get backToCourse => '回到課程';

  @override
  String get mistakeBook => '錯題本';

  @override
  String get mistakeBookEmpty => '目前沒有錯題，做得好！';

  @override
  String get mastered => '我已經會了';

  @override
  String get noCoursesYet => '這個領域的課程即將推出。';

  @override
  String get statsLessons => '完成單元';

  @override
  String get statsQuizzes => '小考次數';

  @override
  String get statsAverage => '平均答對率';

  @override
  String get quizHistory => '考試紀錄';

  @override
  String get quizHistoryEmpty => '還沒有考試紀錄。';

  @override
  String get levelElementary => '國小';

  @override
  String get levelJunior => '國中';

  @override
  String get levelSenior => '高中';

  @override
  String get levelAdult => '成人';

  @override
  String courseProgress(int done, int total) {
    return '單元進度 $done/$total';
  }

  @override
  String progressSummary(int done, int total) {
    return '已完成 $done / $total 個單元';
  }

  @override
  String get contentLanguageNote => '初始教材目前為繁體中文。';
}

/// The translations for Chinese, using the Han script (`zh_Hans`).
class AppLocalizationsZhHans extends AppLocalizationsZh {
  AppLocalizationsZhHans() : super('zh_Hans');

  @override
  String get appTitle => 'AI 智慧学习';

  @override
  String get navHome => '首页';

  @override
  String get navCourses => '课程';

  @override
  String get navTutor => 'AI 家教';

  @override
  String get navShop => '商城';

  @override
  String get navProfile => '个人资料';

  @override
  String greeting(String name) {
    return '嗨，$name！';
  }

  @override
  String get dailyLearning => '今日学习';

  @override
  String get dailyLearningDesc => '完成一堂短课，保持连续学习记录。';

  @override
  String get aiTutorEntry => '询问 AI 家教';

  @override
  String get aiTutorEntryDesc => '可用文字、拍照或语音提问';

  @override
  String get recommendedCourses => '推荐课程';

  @override
  String get learningProgress => '学习进度';

  @override
  String get dailyCheckIn => '每日签到';

  @override
  String get checkInAction => '签到';

  @override
  String get checkInDone => '今天已签到';

  @override
  String get popularQuizzes => '热门题库';

  @override
  String get leaderboard => '学习排行榜';

  @override
  String get comingSoon => '即将推出';

  @override
  String get coursesTitle => '课程';

  @override
  String get domainMath => '数学';

  @override
  String get domainLanguage => '语言';

  @override
  String get domainScience => '自然科学';

  @override
  String get domainSocial => '社会科学';

  @override
  String get domainIT => '信息技术';

  @override
  String get domainArts => '艺术与生活';

  @override
  String get domainProfessional => '专业知识';

  @override
  String get tutorWelcome => '嗨！我是你的 AI 老师，今天想学什么呢？';

  @override
  String get tutorInputHint => '输入你的问题…';

  @override
  String get tutorNotConnected => 'AI 服务尚未连接，将于第四阶段通过安全后端接入。';

  @override
  String get send => '发送';

  @override
  String get shopTitle => '商城';

  @override
  String get coins => '金币';

  @override
  String get diamonds => '钻石';

  @override
  String get shopNotice => '商品仅供装饰与学习奖励，不会提供任何考试优势。';

  @override
  String get profileTitle => '个人资料';

  @override
  String get settings => '设置';

  @override
  String get theme => '主题';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get signOut => '退出登录';

  @override
  String get login => '登录';

  @override
  String get register => '注册账号';

  @override
  String get email => '电子邮箱';

  @override
  String get password => '密码';

  @override
  String get displayName => '昵称';

  @override
  String get noAccount => '还没有账号？立即注册';

  @override
  String get haveAccount => '已有账号？前往登录';

  @override
  String get errEmailInvalid => '请输入有效的电子邮箱';

  @override
  String get errPasswordShort => '密码至少需要 8 个字符';

  @override
  String get errNameRequired => '请输入昵称';

  @override
  String get errAuthFailed => '登录失败，请再试一次。';

  @override
  String get devAuthNotice => '开发模式：在连接 Firebase 之前，账号只保存在这台设备上。';

  @override
  String get lessons => '课程单元';

  @override
  String get quiz => '小测验';

  @override
  String get startQuiz => '开始小测验';

  @override
  String lessonCount(int count) {
    return '$count 个单元';
  }

  @override
  String minutes(int count) {
    return '$count 分钟';
  }

  @override
  String get markComplete => '完成本单元';

  @override
  String get completed => '已完成';

  @override
  String get nextLesson => '下一个单元';

  @override
  String questionProgress(int current, int total) {
    return '第 $current 题／共 $total 题';
  }

  @override
  String get submit => '确认答案';

  @override
  String get next => '下一题';

  @override
  String get finish => '查看成绩';

  @override
  String get correct => '答对了！';

  @override
  String get incorrect => '答错了';

  @override
  String get correctAnswer => '正确答案';

  @override
  String get explanation => '解析';

  @override
  String get referenceAnswer => '参考答案';

  @override
  String get selfCheckPrompt => '请对照参考答案，你答对了吗？';

  @override
  String get iGotIt => '我答对了';

  @override
  String get notYet => '还不会';

  @override
  String get answerHint => '输入你的答案';

  @override
  String get quizResult => '小测验成绩';

  @override
  String scoreLabel(int correct, int total) {
    return '答对 $correct / $total 题';
  }

  @override
  String get retry => '再考一次';

  @override
  String get backToCourse => '回到课程';

  @override
  String get mistakeBook => '错题本';

  @override
  String get mistakeBookEmpty => '目前没有错题，做得好！';

  @override
  String get mastered => '我已经会了';

  @override
  String get noCoursesYet => '这个领域的课程即将推出。';

  @override
  String get statsLessons => '完成单元';

  @override
  String get statsQuizzes => '小测验次数';

  @override
  String get statsAverage => '平均答对率';

  @override
  String get quizHistory => '考试记录';

  @override
  String get quizHistoryEmpty => '还没有考试记录。';

  @override
  String get levelElementary => '小学';

  @override
  String get levelJunior => '初中';

  @override
  String get levelSenior => '高中';

  @override
  String get levelAdult => '成人';

  @override
  String courseProgress(int done, int total) {
    return '单元进度 $done/$total';
  }

  @override
  String progressSummary(int done, int total) {
    return '已完成 $done / $total 个单元';
  }

  @override
  String get contentLanguageNote => '初始教材目前为繁体中文。';
}
