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

  @override
  String levelLabel(int level) {
    return 'Lv $level';
  }

  @override
  String xpProgress(int current, int needed) {
    return '$current / $needed 經驗值';
  }

  @override
  String streakDays(int count) {
    return '連續學習 $count 天';
  }

  @override
  String rewardXp(int amount) {
    return '+$amount 經驗值';
  }

  @override
  String rewardCoins(int amount) {
    return '+$amount 金幣';
  }

  @override
  String rewardDiamonds(int amount) {
    return '+$amount 鑽石';
  }

  @override
  String levelUp(int level) {
    return '升級了！現在是 Lv $level';
  }

  @override
  String achievementUnlocked(String name) {
    return '解鎖成就：$name';
  }

  @override
  String get achievements => '成就與徽章';

  @override
  String get myProgress => '我的成長';

  @override
  String get dailyChallenge => '每日挑戰';

  @override
  String get dailyChallengeDesc => '今天完成 1 個單元和 1 次小考';

  @override
  String get weeklyChallenge => '每週挑戰';

  @override
  String get weeklyChallengeDesc => '本週完成 5 個單元';

  @override
  String get claim => '領取';

  @override
  String get claimed => '已領取';

  @override
  String progressCount(int done, int total) {
    return '$done/$total';
  }

  @override
  String get locked => '未解鎖';

  @override
  String get buy => '購買';

  @override
  String get owned => '已擁有';

  @override
  String get equip => '使用';

  @override
  String get equipped => '使用中';

  @override
  String buyConfirm(String item, String price) {
    return '要花 $price 購買「$item」嗎？';
  }

  @override
  String get cancel => '取消';

  @override
  String get notEnough => '餘額不足，繼續學習就能賺到更多！';

  @override
  String purchased(String item) {
    return '已購買「$item」！';
  }

  @override
  String get catTeacherOutfit => '老師服裝';

  @override
  String get catTeacherLook => '老師外觀';

  @override
  String get catPet => '虛擬寵物';

  @override
  String get catPetOutfit => '寵物服裝';

  @override
  String get catRoomDecor => '空間裝飾';

  @override
  String get catAvatarBg => '頭像背景';

  @override
  String get myRoom => '我的房間';

  @override
  String petMoodHappy(String name) {
    return '$name 很開心你今天有學習！';
  }

  @override
  String petMoodOk(String name) {
    return '$name 在等你今天的學習。';
  }

  @override
  String petMoodSleepy(String name) {
    return '$name 想你了，學一點東西叫醒牠吧！';
  }

  @override
  String feedPet(int price) {
    return '餵點心（$price 金幣）';
  }

  @override
  String get fedToday => '今天已經餵過了';

  @override
  String affection(int count) {
    return '親密度 $count';
  }

  @override
  String get petStageEgg => '蛋';

  @override
  String get petStageBaby => '幼年';

  @override
  String get petStageTeen => '成長期';

  @override
  String get petStageAdult => '成年';

  @override
  String get petGrowthHint => '寵物會隨著你的等級成長。';

  @override
  String get noDecor => '到商城購買裝飾，布置你的房間。';

  @override
  String get place => '擺放';

  @override
  String get removeDecor => '收起';

  @override
  String get leaderboardOffline => '排行榜會在連接線上帳號後開放。';

  @override
  String checkInReward(int count) {
    return '簽到成功！已連續 $count 天';
  }

  @override
  String get achFirstLesson => '踏出第一步';

  @override
  String get achFirstLessonDesc => '完成第一個單元';

  @override
  String get achLessons10 => '小書蟲';

  @override
  String get achLessons10Desc => '完成 10 個單元';

  @override
  String get achFirstQuiz => '初試身手';

  @override
  String get achFirstQuizDesc => '完成第一次小考';

  @override
  String get achPerfect => '滿分達人';

  @override
  String get achPerfectDesc => '小考全部答對';

  @override
  String get achCourseDone => '完成課程';

  @override
  String get achCourseDoneDesc => '完成一門課程的所有單元';

  @override
  String get achStreak3 => '漸入佳境';

  @override
  String get achStreak3Desc => '連續學習 3 天';

  @override
  String get achStreak7 => '學習好習慣';

  @override
  String get achStreak7Desc => '連續學習 7 天';

  @override
  String get achMastered5 => '知錯能改';

  @override
  String get achMastered5Desc => '從錯題本清除 5 題';

  @override
  String get achLevel5 => '明日之星';

  @override
  String get achLevel5Desc => '達到 Lv 5';

  @override
  String get itemOutfitCardigan => '溫暖毛衣';

  @override
  String get itemOutfitLabcoat => '實驗袍';

  @override
  String get itemOutfitGraduation => '學士服';

  @override
  String get itemLookGlasses => '圓框眼鏡';

  @override
  String get itemLookStarClip => '星星髮夾';

  @override
  String get itemPetCat => '小貓';

  @override
  String get itemPetDog => '小狗';

  @override
  String get itemPetBunny => '小兔';

  @override
  String get itemPetDragon => '小龍';

  @override
  String get itemPetScarf => '小圍巾';

  @override
  String get itemPetCrown => '小皇冠';

  @override
  String get itemDecorPlant => '盆栽';

  @override
  String get itemDecorLamp => '檯燈';

  @override
  String get itemDecorBookshelf => '書櫃';

  @override
  String get itemDecorTelescope => '望遠鏡';

  @override
  String get itemBgMint => '薄荷綠';

  @override
  String get itemBgPeach => '蜜桃橘';

  @override
  String get itemBgLavender => '薰衣草紫';

  @override
  String get itemBgSky => '天空藍';

  @override
  String get learnerStage => '學習階段';

  @override
  String get tutorOfflineIntro => 'AI 老師目前離線，我在教材裡找到這些相關單元：';

  @override
  String get tutorOfflineNoMatch => 'AI 老師目前離線，也沒有找到相關單元。換個關鍵字試試，或到「課程」看看。';

  @override
  String get tutorDeclined => '這個問題我沒辦法回答。我們回到學習吧，任何科目都可以問我！';

  @override
  String get tutorQuota => '今天的 AI 提問次數用完了，明天會重置。先去看看課程和小考吧！';

  @override
  String get tutorNetworkError => '連不上 AI 老師，請檢查網路後再試一次。';

  @override
  String get tutorBusy => 'AI 老師現在很忙，請稍後再試。';

  @override
  String tutorRemaining(int count) {
    return '今天還可以問 $count 次';
  }

  @override
  String get aiDisclaimer => 'AI 也可能出錯，重要的答案請和課本或老師再確認。';

  @override
  String get askAiAboutThis => '問 AI 老師';

  @override
  String askAiPrompt(String question, String answer) {
    return '請教我這一題：「$question」正確答案是「$answer」，為什麼呢？';
  }

  @override
  String get attachPhoto => '加入照片';

  @override
  String get removePhoto => '移除照片';

  @override
  String get photoQuestionDefault => '請幫我看看照片裡的題目，教我怎麼解。';

  @override
  String get photoAttached => '［照片］';

  @override
  String get aiGrading => 'AI 老師批改中…';

  @override
  String get aiFeedback => 'AI 老師講評';

  @override
  String get tutorThinking => '思考中…';

  @override
  String get voiceComingSoon => '語音對話即將推出';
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

  @override
  String levelLabel(int level) {
    return 'Lv $level';
  }

  @override
  String xpProgress(int current, int needed) {
    return '$current / $needed 经验值';
  }

  @override
  String streakDays(int count) {
    return '连续学习 $count 天';
  }

  @override
  String rewardXp(int amount) {
    return '+$amount 经验值';
  }

  @override
  String rewardCoins(int amount) {
    return '+$amount 金币';
  }

  @override
  String rewardDiamonds(int amount) {
    return '+$amount 钻石';
  }

  @override
  String levelUp(int level) {
    return '升级了！现在是 Lv $level';
  }

  @override
  String achievementUnlocked(String name) {
    return '解锁成就：$name';
  }

  @override
  String get achievements => '成就与徽章';

  @override
  String get myProgress => '我的成长';

  @override
  String get dailyChallenge => '每日挑战';

  @override
  String get dailyChallengeDesc => '今天完成 1 个单元和 1 次小测验';

  @override
  String get weeklyChallenge => '每周挑战';

  @override
  String get weeklyChallengeDesc => '本周完成 5 个单元';

  @override
  String get claim => '领取';

  @override
  String get claimed => '已领取';

  @override
  String progressCount(int done, int total) {
    return '$done/$total';
  }

  @override
  String get locked => '未解锁';

  @override
  String get buy => '购买';

  @override
  String get owned => '已拥有';

  @override
  String get equip => '使用';

  @override
  String get equipped => '使用中';

  @override
  String buyConfirm(String item, String price) {
    return '要花 $price 购买「$item」吗？';
  }

  @override
  String get cancel => '取消';

  @override
  String get notEnough => '余额不足，继续学习就能赚到更多！';

  @override
  String purchased(String item) {
    return '已购买「$item」！';
  }

  @override
  String get catTeacherOutfit => '老师服装';

  @override
  String get catTeacherLook => '老师外观';

  @override
  String get catPet => '虚拟宠物';

  @override
  String get catPetOutfit => '宠物服装';

  @override
  String get catRoomDecor => '空间装饰';

  @override
  String get catAvatarBg => '头像背景';

  @override
  String get myRoom => '我的房间';

  @override
  String petMoodHappy(String name) {
    return '$name 很开心你今天有学习！';
  }

  @override
  String petMoodOk(String name) {
    return '$name 在等你今天的学习。';
  }

  @override
  String petMoodSleepy(String name) {
    return '$name 想你了，学一点东西叫醒它吧！';
  }

  @override
  String feedPet(int price) {
    return '喂点心（$price 金币）';
  }

  @override
  String get fedToday => '今天已经喂过了';

  @override
  String affection(int count) {
    return '亲密度 $count';
  }

  @override
  String get petStageEgg => '蛋';

  @override
  String get petStageBaby => '幼年';

  @override
  String get petStageTeen => '成长期';

  @override
  String get petStageAdult => '成年';

  @override
  String get petGrowthHint => '宠物会随着你的等级成长。';

  @override
  String get noDecor => '到商城购买装饰，布置你的房间。';

  @override
  String get place => '摆放';

  @override
  String get removeDecor => '收起';

  @override
  String get leaderboardOffline => '排行榜会在连接线上账号后开放。';

  @override
  String checkInReward(int count) {
    return '签到成功！已连续 $count 天';
  }

  @override
  String get achFirstLesson => '迈出第一步';

  @override
  String get achFirstLessonDesc => '完成第一个单元';

  @override
  String get achLessons10 => '小书虫';

  @override
  String get achLessons10Desc => '完成 10 个单元';

  @override
  String get achFirstQuiz => '初试身手';

  @override
  String get achFirstQuizDesc => '完成第一次小测验';

  @override
  String get achPerfect => '满分达人';

  @override
  String get achPerfectDesc => '小测验全部答对';

  @override
  String get achCourseDone => '完成课程';

  @override
  String get achCourseDoneDesc => '完成一门课程的所有单元';

  @override
  String get achStreak3 => '渐入佳境';

  @override
  String get achStreak3Desc => '连续学习 3 天';

  @override
  String get achStreak7 => '学习好习惯';

  @override
  String get achStreak7Desc => '连续学习 7 天';

  @override
  String get achMastered5 => '知错能改';

  @override
  String get achMastered5Desc => '从错题本清除 5 题';

  @override
  String get achLevel5 => '明日之星';

  @override
  String get achLevel5Desc => '达到 Lv 5';

  @override
  String get itemOutfitCardigan => '温暖毛衣';

  @override
  String get itemOutfitLabcoat => '实验袍';

  @override
  String get itemOutfitGraduation => '学士服';

  @override
  String get itemLookGlasses => '圆框眼镜';

  @override
  String get itemLookStarClip => '星星发夹';

  @override
  String get itemPetCat => '小猫';

  @override
  String get itemPetDog => '小狗';

  @override
  String get itemPetBunny => '小兔';

  @override
  String get itemPetDragon => '小龙';

  @override
  String get itemPetScarf => '小围巾';

  @override
  String get itemPetCrown => '小皇冠';

  @override
  String get itemDecorPlant => '盆栽';

  @override
  String get itemDecorLamp => '台灯';

  @override
  String get itemDecorBookshelf => '书柜';

  @override
  String get itemDecorTelescope => '望远镜';

  @override
  String get itemBgMint => '薄荷绿';

  @override
  String get itemBgPeach => '蜜桃橘';

  @override
  String get itemBgLavender => '薰衣草紫';

  @override
  String get itemBgSky => '天空蓝';

  @override
  String get learnerStage => '学习阶段';

  @override
  String get tutorOfflineIntro => 'AI 老师目前离线，我在教材里找到这些相关单元：';

  @override
  String get tutorOfflineNoMatch => 'AI 老师目前离线，也没有找到相关单元。换个关键词试试，或到「课程」看看。';

  @override
  String get tutorDeclined => '这个问题我没办法回答。我们回到学习吧，任何科目都可以问我！';

  @override
  String get tutorQuota => '今天的 AI 提问次数用完了，明天会重置。先去看看课程和小测验吧！';

  @override
  String get tutorNetworkError => '连不上 AI 老师，请检查网络后再试一次。';

  @override
  String get tutorBusy => 'AI 老师现在很忙，请稍后再试。';

  @override
  String tutorRemaining(int count) {
    return '今天还可以问 $count 次';
  }

  @override
  String get aiDisclaimer => 'AI 也可能出错，重要的答案请和课本或老师再确认。';

  @override
  String get askAiAboutThis => '问 AI 老师';

  @override
  String askAiPrompt(String question, String answer) {
    return '请教我这一题：「$question」正确答案是「$answer」，为什么呢？';
  }

  @override
  String get attachPhoto => '加入照片';

  @override
  String get removePhoto => '移除照片';

  @override
  String get photoQuestionDefault => '请帮我看看照片里的题目，教我怎么解。';

  @override
  String get photoAttached => '［照片］';

  @override
  String get aiGrading => 'AI 老师批改中…';

  @override
  String get aiFeedback => 'AI 老师讲评';

  @override
  String get tutorThinking => '思考中…';

  @override
  String get voiceComingSoon => '语音对话即将推出';
}
