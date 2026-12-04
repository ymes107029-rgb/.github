// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'AI ラーニング';

  @override
  String get navHome => 'ホーム';

  @override
  String get navCourses => 'コース';

  @override
  String get navTutor => 'AI 家庭教師';

  @override
  String get navShop => 'ショップ';

  @override
  String get navProfile => 'プロフィール';

  @override
  String greeting(String name) {
    return 'こんにちは、$nameさん！';
  }

  @override
  String get dailyLearning => '今日の学習';

  @override
  String get dailyLearningDesc => '短いレッスンで連続記録を続けましょう。';

  @override
  String get aiTutorEntry => 'AI 家庭教師に質問';

  @override
  String get aiTutorEntryDesc => 'テキスト・写真・音声で質問できます';

  @override
  String get recommendedCourses => 'おすすめコース';

  @override
  String get learningProgress => '学習の進み具合';

  @override
  String get dailyCheckIn => '毎日のチェックイン';

  @override
  String get checkInAction => 'チェックイン';

  @override
  String get checkInDone => '今日はチェックイン済み';

  @override
  String get popularQuizzes => '人気の問題集';

  @override
  String get leaderboard => 'ランキング';

  @override
  String get comingSoon => '近日公開';

  @override
  String get coursesTitle => 'コース';

  @override
  String get domainMath => '数学';

  @override
  String get domainLanguage => '語学';

  @override
  String get domainScience => '自然科学';

  @override
  String get domainSocial => '社会科学';

  @override
  String get domainIT => '情報技術';

  @override
  String get domainArts => 'アートと生活';

  @override
  String get domainProfessional => '専門知識';

  @override
  String get tutorWelcome => 'こんにちは！AI 先生です。今日は何を学びたいですか？';

  @override
  String get tutorInputHint => '質問を入力…';

  @override
  String get send => '送信';

  @override
  String get shopTitle => 'ショップ';

  @override
  String get coins => 'コイン';

  @override
  String get diamonds => 'ダイヤ';

  @override
  String get shopNotice => 'アイテムは装飾と学習のごほうびのみで、テストで有利になることはありません。';

  @override
  String get profileTitle => 'プロフィール';

  @override
  String get settings => '設定';

  @override
  String get theme => 'テーマ';

  @override
  String get themeSystem => 'システムに従う';

  @override
  String get themeLight => 'ライト';

  @override
  String get themeDark => 'ダーク';

  @override
  String get language => '言語';

  @override
  String get languageSystem => 'システムに従う';

  @override
  String get signOut => 'ログアウト';

  @override
  String get login => 'ログイン';

  @override
  String get register => 'アカウント作成';

  @override
  String get email => 'メールアドレス';

  @override
  String get password => 'パスワード';

  @override
  String get displayName => '表示名';

  @override
  String get noAccount => 'アカウントがない方は新規作成';

  @override
  String get haveAccount => 'アカウントをお持ちの方はログイン';

  @override
  String get errEmailInvalid => '有効なメールアドレスを入力してください';

  @override
  String get errPasswordShort => 'パスワードは 8 文字以上にしてください';

  @override
  String get errNameRequired => '名前を入力してください';

  @override
  String get errAuthFailed => 'ログインに失敗しました。もう一度お試しください。';

  @override
  String get devAuthNotice => '開発モード：Firebase に接続するまで、アカウントはこの端末にのみ保存されます。';

  @override
  String get lessons => 'レッスン';

  @override
  String get quiz => '小テスト';

  @override
  String get startQuiz => '小テストを始める';

  @override
  String lessonCount(int count) {
    return '$count レッスン';
  }

  @override
  String minutes(int count) {
    return '$count 分';
  }

  @override
  String get markComplete => 'このレッスンを完了';

  @override
  String get completed => '完了';

  @override
  String get nextLesson => '次のレッスン';

  @override
  String questionProgress(int current, int total) {
    return '$total 問中 $current 問目';
  }

  @override
  String get submit => '答え合わせ';

  @override
  String get next => '次へ';

  @override
  String get finish => '結果を見る';

  @override
  String get correct => '正解！';

  @override
  String get incorrect => '不正解';

  @override
  String get correctAnswer => '正解';

  @override
  String get explanation => '解説';

  @override
  String get referenceAnswer => '参考解答';

  @override
  String get selfCheckPrompt => '参考解答と比べて、正しく答えられましたか？';

  @override
  String get iGotIt => 'できた';

  @override
  String get notYet => 'まだ';

  @override
  String get answerHint => '答えを入力';

  @override
  String get quizResult => '小テストの結果';

  @override
  String scoreLabel(int correct, int total) {
    return '$total 問中 $correct 問正解';
  }

  @override
  String get retry => 'もう一度';

  @override
  String get backToCourse => 'コースに戻る';

  @override
  String get mistakeBook => '間違いノート';

  @override
  String get mistakeBookEmpty => '復習する間違いはありません。よくできました！';

  @override
  String get mastered => '理解できた';

  @override
  String get noCoursesYet => 'この分野のコースは近日公開です。';

  @override
  String get statsLessons => '完了レッスン';

  @override
  String get statsQuizzes => '受けた小テスト';

  @override
  String get statsAverage => '平均正答率';

  @override
  String get quizHistory => 'テスト履歴';

  @override
  String get quizHistoryEmpty => 'まだテストの記録はありません。';

  @override
  String get levelElementary => '小学生';

  @override
  String get levelJunior => '中学生';

  @override
  String get levelSenior => '高校生';

  @override
  String get levelAdult => '大人';

  @override
  String courseProgress(int done, int total) {
    return 'レッスン $done/$total';
  }

  @override
  String progressSummary(int done, int total) {
    return '$total レッスン中 $done 完了';
  }

  @override
  String get contentLanguageNote => '最初の教材は現在、繁体字中国語のみです。';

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
    return '$count 日連続';
  }

  @override
  String rewardXp(int amount) {
    return '+$amount XP';
  }

  @override
  String rewardCoins(int amount) {
    return '+$amount コイン';
  }

  @override
  String rewardDiamonds(int amount) {
    return '+$amount ダイヤ';
  }

  @override
  String levelUp(int level) {
    return 'レベルアップ！Lv $level になりました';
  }

  @override
  String achievementUnlocked(String name) {
    return '実績解除：$name';
  }

  @override
  String get achievements => '実績とバッジ';

  @override
  String get myProgress => '成長の記録';

  @override
  String get dailyChallenge => 'デイリーチャレンジ';

  @override
  String get dailyChallengeDesc => '今日 1 レッスンと 1 回の小テストを完了';

  @override
  String get weeklyChallenge => 'ウィークリーチャレンジ';

  @override
  String get weeklyChallengeDesc => '今週 5 レッスンを完了';

  @override
  String get claim => '受け取る';

  @override
  String get claimed => '受け取り済み';

  @override
  String progressCount(int done, int total) {
    return '$done/$total';
  }

  @override
  String get locked => '未解除';

  @override
  String get buy => '購入';

  @override
  String get owned => '所持';

  @override
  String get equip => '使う';

  @override
  String get equipped => '使用中';

  @override
  String buyConfirm(String item, String price) {
    return '$price で「$item」を購入しますか？';
  }

  @override
  String get cancel => 'キャンセル';

  @override
  String get notEnough => 'まだ足りません。学習を続けて集めましょう！';

  @override
  String purchased(String item) {
    return '「$item」を購入しました！';
  }

  @override
  String get catTeacherOutfit => '先生の服';

  @override
  String get catTeacherLook => '先生の見た目';

  @override
  String get catPet => 'ペット';

  @override
  String get catPetOutfit => 'ペットの服';

  @override
  String get catRoomDecor => '部屋の飾り';

  @override
  String get catAvatarBg => 'アイコン背景';

  @override
  String get myRoom => 'マイルーム';

  @override
  String petMoodHappy(String name) {
    return '今日も勉強したので $name はご機嫌です！';
  }

  @override
  String petMoodOk(String name) {
    return '$name は今日のレッスンを待っています。';
  }

  @override
  String petMoodSleepy(String name) {
    return '$name はさみしそう。少し勉強して起こしてあげよう！';
  }

  @override
  String feedPet(int price) {
    return 'おやつをあげる（$price コイン）';
  }

  @override
  String get fedToday => '今日はもうあげました';

  @override
  String affection(int count) {
    return 'なかよし度 $count';
  }

  @override
  String get petStageEgg => 'たまご';

  @override
  String get petStageBaby => 'こども';

  @override
  String get petStageTeen => '成長期';

  @override
  String get petStageAdult => 'おとな';

  @override
  String get petGrowthHint => 'レベルが上がるとペットも成長します。';

  @override
  String get noDecor => 'ショップで飾りを買って部屋を飾ろう。';

  @override
  String get place => '置く';

  @override
  String get removeDecor => 'しまう';

  @override
  String get leaderboardOffline => 'ランキングはオンラインアカウント接続後に公開されます。';

  @override
  String checkInReward(int count) {
    return 'チェックイン完了！$count 日連続';
  }

  @override
  String get achFirstLesson => 'はじめの一歩';

  @override
  String get achFirstLessonDesc => '最初のレッスンを完了';

  @override
  String get achLessons10 => '本の虫';

  @override
  String get achLessons10Desc => '10 レッスンを完了';

  @override
  String get achFirstQuiz => '初挑戦';

  @override
  String get achFirstQuizDesc => '最初の小テストを完了';

  @override
  String get achPerfect => '満点';

  @override
  String get achPerfectDesc => '小テストで全問正解';

  @override
  String get achCourseDone => 'コース修了';

  @override
  String get achCourseDoneDesc => '1 コースのレッスンをすべて完了';

  @override
  String get achStreak3 => '調子が出てきた';

  @override
  String get achStreak3Desc => '3 日連続で学習';

  @override
  String get achStreak7 => '習慣の達人';

  @override
  String get achStreak7Desc => '7 日連続で学習';

  @override
  String get achMastered5 => 'リベンジ';

  @override
  String get achMastered5Desc => '間違いノートから 5 問クリア';

  @override
  String get achLevel5 => '期待の星';

  @override
  String get achLevel5Desc => 'Lv 5 に到達';

  @override
  String get itemOutfitCardigan => 'あったかカーディガン';

  @override
  String get itemOutfitLabcoat => '白衣';

  @override
  String get itemOutfitGraduation => '卒業ガウン';

  @override
  String get itemLookGlasses => '丸メガネ';

  @override
  String get itemLookStarClip => '星のヘアピン';

  @override
  String get itemPetCat => 'ねこ';

  @override
  String get itemPetDog => 'こいぬ';

  @override
  String get itemPetBunny => 'うさぎ';

  @override
  String get itemPetDragon => 'ちびドラゴン';

  @override
  String get itemPetScarf => 'マフラー';

  @override
  String get itemPetCrown => 'おうかん';

  @override
  String get itemDecorPlant => '観葉植物';

  @override
  String get itemDecorLamp => 'デスクライト';

  @override
  String get itemDecorBookshelf => '本棚';

  @override
  String get itemDecorTelescope => '望遠鏡';

  @override
  String get itemBgMint => 'ミント';

  @override
  String get itemBgPeach => 'ピーチ';

  @override
  String get itemBgLavender => 'ラベンダー';

  @override
  String get itemBgSky => 'スカイ';

  @override
  String get learnerStage => '学習段階';

  @override
  String get tutorOfflineIntro => 'AI 先生は現在オフラインです。関連するレッスンはこちら：';

  @override
  String get tutorOfflineNoMatch =>
      'AI 先生は現在オフラインで、関連レッスンも見つかりませんでした。別のキーワードを試すか、コースを見てみてください。';

  @override
  String get tutorDeclined => 'その質問にはお答えできません。学習に戻りましょう。どの教科でも聞いてね！';

  @override
  String get tutorQuota => '今日の AI 質問回数を使い切りました。明日リセットされます。その間にレッスンや小テストをどうぞ！';

  @override
  String get tutorNetworkError => 'AI 先生に接続できません。通信環境を確認して、もう一度お試しください。';

  @override
  String get tutorBusy => 'AI 先生は混み合っています。少し待ってからお試しください。';

  @override
  String tutorRemaining(int count) {
    return '今日はあと $count 回質問できます';
  }

  @override
  String get aiDisclaimer => 'AI も間違えることがあります。大事な答えは教科書や先生に確認しましょう。';

  @override
  String get askAiAboutThis => 'AI 先生に聞く';

  @override
  String askAiPrompt(String question, String answer) {
    return 'この問題を教えてください：「$question」正解は「$answer」です。なぜですか？';
  }

  @override
  String get attachPhoto => '写真を追加';

  @override
  String get removePhoto => '写真を削除';

  @override
  String get photoQuestionDefault => 'この写真の問題を見て、解き方を教えてください。';

  @override
  String get photoAttached => '［写真］';

  @override
  String get aiGrading => 'AI 先生が採点中…';

  @override
  String get aiFeedback => 'AI 先生のコメント';

  @override
  String get tutorThinking => '考え中…';

  @override
  String get voiceComingSoon => '音声会話は近日公開';
}
