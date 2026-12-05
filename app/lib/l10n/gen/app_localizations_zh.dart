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
  String get themeSystem => '系統';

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

  @override
  String get community => '學習社群';

  @override
  String get communityEntryDesc => '討論問題、分享筆記、和朋友一起學';

  @override
  String get communityRules => '請友善發言。不要公開電話、地址、學校或密碼；看到讓你不舒服的內容請檢舉。';

  @override
  String get forum => '討論區';

  @override
  String get friends => '好友';

  @override
  String get groups => '學習小組';

  @override
  String get all => '全部';

  @override
  String get friendsFeed => '好友動態';

  @override
  String get newPost => '發文';

  @override
  String get noPosts => '還沒有貼文，來發第一篇吧！';

  @override
  String get kindDiscussion => '問題討論';

  @override
  String get kindNote => '筆記分享';

  @override
  String get subject => '科目';

  @override
  String get noSubject => '不分類';

  @override
  String get postTitle => '標題';

  @override
  String get postBody => '內容';

  @override
  String get safetyReminder => '含電話、Email、連結或不當用語的內容會被自動擋下。';

  @override
  String get publish => '發布';

  @override
  String get postUnavailable => '這篇貼文已無法查看。';

  @override
  String get report => '檢舉';

  @override
  String blockMember(String name) {
    return '封鎖 $name';
  }

  @override
  String get blockedNotice => '已封鎖，你將不會再看到對方的貼文與訊息。';

  @override
  String get delete => '刪除';

  @override
  String repliesCount(int count) {
    return '$count 則回覆';
  }

  @override
  String get writeReply => '寫下回覆…';

  @override
  String get reportTitle => '檢舉原因';

  @override
  String get reportHint => '管理員會進行審核，對方不會知道是誰檢舉的。';

  @override
  String get reasonSpam => '垃圾訊息或廣告';

  @override
  String get reasonBullying => '霸凌或騷擾';

  @override
  String get reasonInappropriate => '不當內容';

  @override
  String get reasonPersonalInfo => '洩漏個人資料';

  @override
  String get reasonOther => '其他';

  @override
  String get reportThanks => '感謝檢舉，我們會盡快處理。';

  @override
  String get refuseEmpty => '請先輸入內容。';

  @override
  String get refuseTooLong => '內容太長了，請縮短一些。';

  @override
  String get refusePersonalInfo => '為了你的安全，不能分享電話、Email、地址或通訊軟體帳號。';

  @override
  String get refuseLink => '不能張貼連結。';

  @override
  String get refuseInappropriate => '請使用友善的用語。';

  @override
  String get refuseSuspended => '你的社群功能已被管理員暫停。';

  @override
  String get refuseNotFound => '找不到這個代碼。';

  @override
  String get refuseSelf => '這是你自己的代碼。';

  @override
  String get refuseAlready => '已經完成過了。';

  @override
  String get refuseNotFriends => '只能和好友聊天。';

  @override
  String get refuseChatOff => '家長已關閉私人聊天。';

  @override
  String get refuseBlocked => '因封鎖設定無法進行。';

  @override
  String get refuseNotAllowed => '你沒有這項權限。';

  @override
  String get myMemberCode => '我的會員代碼';

  @override
  String get memberCodeHint => '只分享給現實生活中認識的人。';

  @override
  String get memberCodeLabel => '代碼';

  @override
  String get confirm => '確定';

  @override
  String get addFriend => '加好友';

  @override
  String get friendRequestSent => '已送出好友邀請。';

  @override
  String get friendRequests => '好友邀請';

  @override
  String get accept => '接受';

  @override
  String get decline => '拒絕';

  @override
  String get noFriends => '還沒有好友，用會員代碼加好友吧。';

  @override
  String get requestPending => '等待對方回覆';

  @override
  String get blockedMembers => '已封鎖';

  @override
  String get unblock => '解除封鎖';

  @override
  String get removeFriend => '刪除好友';

  @override
  String get chatSafety => '不要分享密碼，也不要和網友見面。長按訊息可以檢舉。';

  @override
  String get typeMessage => '輸入訊息';

  @override
  String get createGroup => '建立小組';

  @override
  String get joinGroup => '輸入代碼加入';

  @override
  String get joinedGroup => '已加入小組。';

  @override
  String get groupName => '小組名稱';

  @override
  String get groupsHint => '和同學一起讀書：在小組裡討論問題、分享筆記。';

  @override
  String get groupsTeacherHint => '建立班級，把代碼給學生加入，再指派課程當作業。';

  @override
  String get noGroups => '你還沒有加入任何小組。';

  @override
  String memberCount(int count) {
    return '$count 位成員';
  }

  @override
  String homeworkCount(int count) {
    return '$count 項作業';
  }

  @override
  String get groupCode => '小組代碼';

  @override
  String get groupCodeHint => '成員輸入這組代碼即可加入。';

  @override
  String get homework => '作業';

  @override
  String get assignHomework => '指派作業';

  @override
  String get noHomework => '目前沒有作業。';

  @override
  String get done => '完成';

  @override
  String get groupDiscussion => '小組討論';

  @override
  String get leaveGroup => '退出小組';

  @override
  String get deleteGroup => '刪除小組';

  @override
  String get tapForProgress => '點開查看每位學生進度';

  @override
  String get noStudentsYet => '還沒有學生加入。';

  @override
  String classCompletion(int done, int total) {
    return '$total 位學生中已有 $done 位完成';
  }

  @override
  String get family => '家庭';

  @override
  String get familyParentHint => '請孩子提供會員代碼（個人資料 › 家庭），孩子同意後即可連結。';

  @override
  String get familyChildHint => '把這組代碼給家長，家長就能關心你的學習。';

  @override
  String get linkChild => '連結孩子帳號';

  @override
  String get linkRequested => '已送出，等待孩子同意。';

  @override
  String get noChildren => '尚未連結任何孩子。';

  @override
  String get noParents => '尚未連結家長。';

  @override
  String get linkedParent => '已連結的家長';

  @override
  String get parentWantsLink => '想要連結為你的家長';

  @override
  String get unlink => '解除連結';

  @override
  String get waitingForChild => '等待孩子同意中。';

  @override
  String childSummary(int lessons, int quizzes, String average, int mistakes) {
    return '完成 $lessons 單元 · 測驗 $quizzes 次 · 平均 $average · 待複習 $mistakes 題';
  }

  @override
  String get allowChat => '允許私人聊天';

  @override
  String get allowChatHint => '討論區與小組不受影響。';

  @override
  String get teacherStudio => '教師工作室';

  @override
  String get studioHint => '製作課程並送審，通過後所有學習者都能看到。';

  @override
  String get newCourse => '新課程';

  @override
  String get noCourses => '還沒有課程。';

  @override
  String get untitled => '未命名';

  @override
  String questionCount(int count) {
    return '$count 題';
  }

  @override
  String get statusDraft => '草稿';

  @override
  String get statusPending => '審核中';

  @override
  String get statusPublished => '已上架';

  @override
  String get statusRejected => '需修改';

  @override
  String get reviewerNote => '審核意見';

  @override
  String get pendingLocked => '課程審核中，暫時無法編輯。';

  @override
  String get publishedLocked => '課程已上架，如需修改請管理員先下架。';

  @override
  String get courseTitle => '課程名稱';

  @override
  String get courseSummary => '課程簡介';

  @override
  String get minutesShort => '分鐘';

  @override
  String get addLesson => '新增單元';

  @override
  String get editLesson => '編輯單元';

  @override
  String get lessonTitle => '單元名稱';

  @override
  String get lessonBody => '教材內容';

  @override
  String get lessonBodyHint => '段落之間空一行；以「## 」開頭的行會成為小標題。';

  @override
  String get noLessonsYet => '還沒有單元。';

  @override
  String get addQuestion => '新增題目';

  @override
  String get noQuestionsYet => '還沒有題目。';

  @override
  String get typeSingle => '選擇題';

  @override
  String get typeFill => '填充題';

  @override
  String get questionPrompt => '題目';

  @override
  String optionN(int n) {
    return '選項 $n';
  }

  @override
  String get markCorrectHint => '點選正確選項前的圓圈。';

  @override
  String get acceptedAnswers => '正確答案';

  @override
  String get acceptedAnswersHint => '多個可接受答案請用逗號分隔。';

  @override
  String get explanationOptional => '解析（選填）';

  @override
  String get questionIncomplete => '請填寫題目與答案。';

  @override
  String get save => '儲存';

  @override
  String get saved => '已儲存。';

  @override
  String get saveDraft => '儲存草稿';

  @override
  String get submitForReview => '送出審核';

  @override
  String get submittedForReview => '已送出審核。';

  @override
  String get cannotSubmit => '還不能送審';

  @override
  String get problemNoTitle => '請填寫課程名稱。';

  @override
  String get problemNoSummary => '請填寫課程簡介。';

  @override
  String get problemNoLessons => '至少要有一個單元。';

  @override
  String get problemNoQuiz => '至少要有一題測驗。';

  @override
  String get problemContent => '部分內容含有連結、聯絡資料或不當用語。';

  @override
  String get reviewPolicy => '所有課程（包含 AI 協助製作的教材）都會經過人工審核才會上架。';

  @override
  String get preview => '預覽';

  @override
  String get adminConsole => '管理後台';

  @override
  String get overview => '總覽';

  @override
  String get reports => '檢舉';

  @override
  String get courseReview => '課程審核';

  @override
  String get members => '會員';

  @override
  String get forumPosts => '貼文';

  @override
  String get openReports => '待處理檢舉';

  @override
  String get pendingCourses => '待審課程';

  @override
  String get teacherCourses => '教師課程';

  @override
  String get noReports => '目前沒有待處理的檢舉。';

  @override
  String reportedBy(String reporter, String author) {
    return '$reporter 檢舉了 $author';
  }

  @override
  String get dismissReport => '保留內容';

  @override
  String get removeContent => '移除內容';

  @override
  String get suspendAuthor => '停權作者';

  @override
  String get reviewChecklist => '核准前請確認正確性、適齡程度、出處與安全性。';

  @override
  String get noPendingCourses => '沒有待審的課程。';

  @override
  String get approveCourse => '核准上架';

  @override
  String get rejectCourse => '退回修改';

  @override
  String get rejectReason => '請說明需要修改的地方';

  @override
  String get rejectReasonRequired => '請填寫退回原因。';

  @override
  String get suspended => '已停權';

  @override
  String get roleLearner => '學習者';

  @override
  String get roleParent => '家長';

  @override
  String get roleTeacher => '教師';

  @override
  String get roleAdmin => '管理員';

  @override
  String get devRole => '帳號身分（測試用）';

  @override
  String get devRoleHint => '僅在開發版提供；正式版由管理員設定身分。';

  @override
  String get notifications => '通知';

  @override
  String get notificationSettings => '通知設定';

  @override
  String get inboxEmpty => '目前沒有新通知！';

  @override
  String get inboxDaily => '今天的學習還沒完成喔。';

  @override
  String inboxMistakes(int count) {
    return '錯題本有 $count 題可以複習。';
  }

  @override
  String inboxHomework(String course) {
    return '作業待完成：$course';
  }

  @override
  String inboxApproved(String course) {
    return '你的課程「$course」已核准上架。';
  }

  @override
  String inboxRejected(String course) {
    return '你的課程「$course」需要修改。';
  }

  @override
  String inboxFriend(String name) {
    return '$name 想加你為好友。';
  }

  @override
  String inboxFamily(String name) {
    return '$name 想連結為你的家長。';
  }

  @override
  String inboxReply(String name, String post) {
    return '$name 回覆了「$post」。';
  }

  @override
  String get notifyDaily => '每日學習提醒';

  @override
  String get notifyDailyDesc => '當天還沒完成每日學習時提醒';

  @override
  String get notifyExam => '考試與複習提醒';

  @override
  String get notifyExamDesc => '錯題本有題目待複習時';

  @override
  String get notifyCourse => '課程提醒';

  @override
  String get notifyCourseDesc => '班級作業與課程審核結果';

  @override
  String get notifyCommunity => '社群通知';

  @override
  String get notifyCommunityDesc => '好友與家庭邀請、貼文回覆';

  @override
  String get notifyRewards => '遊戲獎勵通知';

  @override
  String get notifyRewardsDesc => '學習後顯示經驗值與金幣訊息';

  @override
  String get reminderTime => '提醒時間';

  @override
  String get pushNotice => '目前通知會顯示在 APP 內；連上雲端服務後，也會傳送手機推播。';

  @override
  String get about => '關於與說明';

  @override
  String get version => '版本';

  @override
  String get help => '使用說明';

  @override
  String get privacyPolicy => '隱私權政策';

  @override
  String get termsOfService => '使用者服務條款';

  @override
  String get licenses => '開放原始碼授權';

  @override
  String get sendFeedback => '意見回報';

  @override
  String get sendFeedbackDesc => '回報問題或提出建議';

  @override
  String get feedbackBug => '程式問題';

  @override
  String get feedbackSuggestion => '功能建議';

  @override
  String get feedbackContent => '教材內容';

  @override
  String get feedbackBody => '發生了什麼事，或希望改善什麼？';

  @override
  String get feedbackThanks => '謝謝你！我們會仔細閱讀。';

  @override
  String get feedbackInbox => '意見回報';

  @override
  String get noFeedback => '目前沒有意見回報。';

  @override
  String get deleteAccount => '刪除帳號';

  @override
  String get deleteAccountTitle => '確定要刪除帳號嗎？';

  @override
  String get deleteAccountBody => '你的學習紀錄、金幣與物品、貼文、聊天、好友與家庭連結都會被刪除，而且無法復原。';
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
  String get themeSystem => '系统';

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

  @override
  String get community => '学习社区';

  @override
  String get communityEntryDesc => '讨论问题、分享笔记、和朋友一起学';

  @override
  String get communityRules => '请友善发言。不要公开电话、地址、学校或密码；看到让你不舒服的内容请举报。';

  @override
  String get forum => '讨论区';

  @override
  String get friends => '好友';

  @override
  String get groups => '学习小组';

  @override
  String get all => '全部';

  @override
  String get friendsFeed => '好友动态';

  @override
  String get newPost => '发帖';

  @override
  String get noPosts => '还没有帖子，来发第一篇吧！';

  @override
  String get kindDiscussion => '问题讨论';

  @override
  String get kindNote => '笔记分享';

  @override
  String get subject => '科目';

  @override
  String get noSubject => '不分类';

  @override
  String get postTitle => '标题';

  @override
  String get postBody => '内容';

  @override
  String get safetyReminder => '含电话、Email、链接或不当用语的内容会被自动拦截。';

  @override
  String get publish => '发布';

  @override
  String get postUnavailable => '该帖子已无法查看。';

  @override
  String get report => '举报';

  @override
  String blockMember(String name) {
    return '屏蔽 $name';
  }

  @override
  String get blockedNotice => '已屏蔽，你将不会再看到对方的帖子与消息。';

  @override
  String get delete => '删除';

  @override
  String repliesCount(int count) {
    return '$count 条回复';
  }

  @override
  String get writeReply => '写下回复…';

  @override
  String get reportTitle => '举报原因';

  @override
  String get reportHint => '管理员会进行审核，对方不会知道是谁举报的。';

  @override
  String get reasonSpam => '垃圾信息或广告';

  @override
  String get reasonBullying => '霸凌或骚扰';

  @override
  String get reasonInappropriate => '不当内容';

  @override
  String get reasonPersonalInfo => '泄露个人信息';

  @override
  String get reasonOther => '其他';

  @override
  String get reportThanks => '感谢举报，我们会尽快处理。';

  @override
  String get refuseEmpty => '请先输入内容。';

  @override
  String get refuseTooLong => '内容太长了，请缩短一些。';

  @override
  String get refusePersonalInfo => '为了你的安全，不能分享电话、Email、地址或社交账号。';

  @override
  String get refuseLink => '不能发布链接。';

  @override
  String get refuseInappropriate => '请使用友善的用语。';

  @override
  String get refuseSuspended => '你的社区功能已被管理员暂停。';

  @override
  String get refuseNotFound => '找不到这个代码。';

  @override
  String get refuseSelf => '这是你自己的代码。';

  @override
  String get refuseAlready => '已经完成过了。';

  @override
  String get refuseNotFriends => '只能和好友聊天。';

  @override
  String get refuseChatOff => '家长已关闭私聊。';

  @override
  String get refuseBlocked => '因屏蔽设置无法进行。';

  @override
  String get refuseNotAllowed => '你没有这项权限。';

  @override
  String get myMemberCode => '我的会员代码';

  @override
  String get memberCodeHint => '只分享给现实生活中认识的人。';

  @override
  String get memberCodeLabel => '代码';

  @override
  String get confirm => '确定';

  @override
  String get addFriend => '加好友';

  @override
  String get friendRequestSent => '已发送好友邀请。';

  @override
  String get friendRequests => '好友邀请';

  @override
  String get accept => '接受';

  @override
  String get decline => '拒绝';

  @override
  String get noFriends => '还没有好友，用会员代码加好友吧。';

  @override
  String get requestPending => '等待对方回复';

  @override
  String get blockedMembers => '已屏蔽';

  @override
  String get unblock => '解除屏蔽';

  @override
  String get removeFriend => '删除好友';

  @override
  String get chatSafety => '不要分享密码，也不要和网友见面。长按消息可以举报。';

  @override
  String get typeMessage => '输入消息';

  @override
  String get createGroup => '创建小组';

  @override
  String get joinGroup => '输入代码加入';

  @override
  String get joinedGroup => '已加入小组。';

  @override
  String get groupName => '小组名称';

  @override
  String get groupsHint => '和同学一起学习：在小组里讨论问题、分享笔记。';

  @override
  String get groupsTeacherHint => '创建班级，把代码给学生加入，再布置课程作业。';

  @override
  String get noGroups => '你还没有加入任何小组。';

  @override
  String memberCount(int count) {
    return '$count 位成员';
  }

  @override
  String homeworkCount(int count) {
    return '$count 项作业';
  }

  @override
  String get groupCode => '小组代码';

  @override
  String get groupCodeHint => '成员输入这组代码即可加入。';

  @override
  String get homework => '作业';

  @override
  String get assignHomework => '布置作业';

  @override
  String get noHomework => '目前没有作业。';

  @override
  String get done => '完成';

  @override
  String get groupDiscussion => '小组讨论';

  @override
  String get leaveGroup => '退出小组';

  @override
  String get deleteGroup => '删除小组';

  @override
  String get tapForProgress => '点开查看每位学生进度';

  @override
  String get noStudentsYet => '还没有学生加入。';

  @override
  String classCompletion(int done, int total) {
    return '$total 位学生中已有 $done 位完成';
  }

  @override
  String get family => '家庭';

  @override
  String get familyParentHint => '请孩子提供会员代码（个人资料 › 家庭），孩子同意后即可关联。';

  @override
  String get familyChildHint => '把这组代码给家长，家长就能关心你的学习。';

  @override
  String get linkChild => '关联孩子账号';

  @override
  String get linkRequested => '已发送，等待孩子同意。';

  @override
  String get noChildren => '尚未关联任何孩子。';

  @override
  String get noParents => '尚未关联家长。';

  @override
  String get linkedParent => '已关联的家长';

  @override
  String get parentWantsLink => '想要关联为你的家长';

  @override
  String get unlink => '解除关联';

  @override
  String get waitingForChild => '等待孩子同意中。';

  @override
  String childSummary(int lessons, int quizzes, String average, int mistakes) {
    return '完成 $lessons 单元 · 测验 $quizzes 次 · 平均 $average · 待复习 $mistakes 题';
  }

  @override
  String get allowChat => '允许私聊';

  @override
  String get allowChatHint => '讨论区与小组不受影响。';

  @override
  String get teacherStudio => '教师工作室';

  @override
  String get studioHint => '制作课程并送审，通过后所有学习者都能看到。';

  @override
  String get newCourse => '新课程';

  @override
  String get noCourses => '还没有课程。';

  @override
  String get untitled => '未命名';

  @override
  String questionCount(int count) {
    return '$count 题';
  }

  @override
  String get statusDraft => '草稿';

  @override
  String get statusPending => '审核中';

  @override
  String get statusPublished => '已上架';

  @override
  String get statusRejected => '需修改';

  @override
  String get reviewerNote => '审核意见';

  @override
  String get pendingLocked => '课程审核中，暂时无法编辑。';

  @override
  String get publishedLocked => '课程已上架，如需修改请管理员先下架。';

  @override
  String get courseTitle => '课程名称';

  @override
  String get courseSummary => '课程简介';

  @override
  String get minutesShort => '分钟';

  @override
  String get addLesson => '新增单元';

  @override
  String get editLesson => '编辑单元';

  @override
  String get lessonTitle => '单元名称';

  @override
  String get lessonBody => '教材内容';

  @override
  String get lessonBodyHint => '段落之间空一行；以“## ”开头的行会成为小标题。';

  @override
  String get noLessonsYet => '还没有单元。';

  @override
  String get addQuestion => '新增题目';

  @override
  String get noQuestionsYet => '还没有题目。';

  @override
  String get typeSingle => '选择题';

  @override
  String get typeFill => '填空题';

  @override
  String get questionPrompt => '题目';

  @override
  String optionN(int n) {
    return '选项 $n';
  }

  @override
  String get markCorrectHint => '点选正确选项前的圆圈。';

  @override
  String get acceptedAnswers => '正确答案';

  @override
  String get acceptedAnswersHint => '多个可接受答案请用逗号分隔。';

  @override
  String get explanationOptional => '解析（选填）';

  @override
  String get questionIncomplete => '请填写题目与答案。';

  @override
  String get save => '保存';

  @override
  String get saved => '已保存。';

  @override
  String get saveDraft => '保存草稿';

  @override
  String get submitForReview => '提交审核';

  @override
  String get submittedForReview => '已提交审核。';

  @override
  String get cannotSubmit => '还不能提交';

  @override
  String get problemNoTitle => '请填写课程名称。';

  @override
  String get problemNoSummary => '请填写课程简介。';

  @override
  String get problemNoLessons => '至少要有一个单元。';

  @override
  String get problemNoQuiz => '至少要有一道测验题。';

  @override
  String get problemContent => '部分内容含有链接、联系方式或不当用语。';

  @override
  String get reviewPolicy => '所有课程（包含 AI 协助制作的教材）都会经过人工审核才会上架。';

  @override
  String get preview => '预览';

  @override
  String get adminConsole => '管理后台';

  @override
  String get overview => '总览';

  @override
  String get reports => '举报';

  @override
  String get courseReview => '课程审核';

  @override
  String get members => '会员';

  @override
  String get forumPosts => '帖子';

  @override
  String get openReports => '待处理举报';

  @override
  String get pendingCourses => '待审课程';

  @override
  String get teacherCourses => '教师课程';

  @override
  String get noReports => '目前没有待处理的举报。';

  @override
  String reportedBy(String reporter, String author) {
    return '$reporter 举报了 $author';
  }

  @override
  String get dismissReport => '保留内容';

  @override
  String get removeContent => '移除内容';

  @override
  String get suspendAuthor => '封禁作者';

  @override
  String get reviewChecklist => '批准前请确认正确性、适龄程度、出处与安全性。';

  @override
  String get noPendingCourses => '没有待审的课程。';

  @override
  String get approveCourse => '批准上架';

  @override
  String get rejectCourse => '退回修改';

  @override
  String get rejectReason => '请说明需要修改的地方';

  @override
  String get rejectReasonRequired => '请填写退回原因。';

  @override
  String get suspended => '已封禁';

  @override
  String get roleLearner => '学习者';

  @override
  String get roleParent => '家长';

  @override
  String get roleTeacher => '教师';

  @override
  String get roleAdmin => '管理员';

  @override
  String get devRole => '账号身份（测试用）';

  @override
  String get devRoleHint => '仅在开发版提供；正式版由管理员设置身份。';

  @override
  String get notifications => '通知';

  @override
  String get notificationSettings => '通知设置';

  @override
  String get inboxEmpty => '目前没有新通知！';

  @override
  String get inboxDaily => '今天的学习还没完成哦。';

  @override
  String inboxMistakes(int count) {
    return '错题本有 $count 题可以复习。';
  }

  @override
  String inboxHomework(String course) {
    return '作业待完成：$course';
  }

  @override
  String inboxApproved(String course) {
    return '你的课程“$course”已批准上架。';
  }

  @override
  String inboxRejected(String course) {
    return '你的课程“$course”需要修改。';
  }

  @override
  String inboxFriend(String name) {
    return '$name 想加你为好友。';
  }

  @override
  String inboxFamily(String name) {
    return '$name 想关联为你的家长。';
  }

  @override
  String inboxReply(String name, String post) {
    return '$name 回复了“$post”。';
  }

  @override
  String get notifyDaily => '每日学习提醒';

  @override
  String get notifyDailyDesc => '当天还没完成每日学习时提醒';

  @override
  String get notifyExam => '考试与复习提醒';

  @override
  String get notifyExamDesc => '错题本有题目待复习时';

  @override
  String get notifyCourse => '课程提醒';

  @override
  String get notifyCourseDesc => '班级作业与课程审核结果';

  @override
  String get notifyCommunity => '社区通知';

  @override
  String get notifyCommunityDesc => '好友与家庭邀请、帖子回复';

  @override
  String get notifyRewards => '游戏奖励通知';

  @override
  String get notifyRewardsDesc => '学习后显示经验值与金币消息';

  @override
  String get reminderTime => '提醒时间';

  @override
  String get pushNotice => '目前通知会显示在 APP 内；连上云端服务后，也会发送手机推送。';

  @override
  String get about => '关于与说明';

  @override
  String get version => '版本';

  @override
  String get help => '使用说明';

  @override
  String get privacyPolicy => '隐私政策';

  @override
  String get termsOfService => '用户服务条款';

  @override
  String get licenses => '开源许可';

  @override
  String get sendFeedback => '意见反馈';

  @override
  String get sendFeedbackDesc => '反馈问题或提出建议';

  @override
  String get feedbackBug => '程序问题';

  @override
  String get feedbackSuggestion => '功能建议';

  @override
  String get feedbackContent => '教材内容';

  @override
  String get feedbackBody => '发生了什么事，或希望改善什么？';

  @override
  String get feedbackThanks => '谢谢你！我们会仔细阅读。';

  @override
  String get feedbackInbox => '意见反馈';

  @override
  String get noFeedback => '目前没有意见反馈。';

  @override
  String get deleteAccount => '删除账号';

  @override
  String get deleteAccountTitle => '确定要删除账号吗？';

  @override
  String get deleteAccountBody => '你的学习记录、金币与物品、帖子、聊天、好友与家庭关联都会被删除，而且无法恢复。';
}
