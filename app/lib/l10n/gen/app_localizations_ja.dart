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
    return 'レッスン $count';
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

  @override
  String get community => '学習コミュニティ';

  @override
  String get communityEntryDesc => '質問・ノート共有・友だちと学習';

  @override
  String get communityRules =>
      'やさしい言葉で。電話番号・住所・学校名・パスワードは書かないでね。嫌な内容は通報してください。';

  @override
  String get forum => '掲示板';

  @override
  String get friends => '友だち';

  @override
  String get groups => '学習グループ';

  @override
  String get all => 'すべて';

  @override
  String get friendsFeed => '友だちの投稿';

  @override
  String get newPost => '投稿する';

  @override
  String get noPosts => 'まだ投稿がありません。最初の投稿をしよう！';

  @override
  String get kindDiscussion => '質問・議論';

  @override
  String get kindNote => 'ノート共有';

  @override
  String get subject => '教科';

  @override
  String get noSubject => '指定なし';

  @override
  String get postTitle => 'タイトル';

  @override
  String get postBody => '本文';

  @override
  String get safetyReminder => '電話番号・メール・リンク・不適切な言葉を含む投稿は自動的にブロックされます。';

  @override
  String get publish => '投稿';

  @override
  String get postUnavailable => 'この投稿は表示できません。';

  @override
  String get report => '通報';

  @override
  String blockMember(String name) {
    return '$name をブロック';
  }

  @override
  String get blockedNotice => 'ブロックしました。今後この人の投稿やメッセージは表示されません。';

  @override
  String get delete => '削除';

  @override
  String repliesCount(int count) {
    return '返信 $count 件';
  }

  @override
  String get writeReply => '返信を書く…';

  @override
  String get reportTitle => '通報の理由';

  @override
  String get reportHint => '管理者が確認します。通報者が誰かは相手に伝わりません。';

  @override
  String get reasonSpam => 'スパム・広告';

  @override
  String get reasonBullying => 'いじめ・嫌がらせ';

  @override
  String get reasonInappropriate => '不適切な内容';

  @override
  String get reasonPersonalInfo => '個人情報の公開';

  @override
  String get reasonOther => 'その他';

  @override
  String get reportThanks => '通報ありがとうございます。確認します。';

  @override
  String get refuseEmpty => '内容を入力してください。';

  @override
  String get refuseTooLong => '長すぎます。短くしてください。';

  @override
  String get refusePersonalInfo => '安全のため、電話番号・メール・住所・連絡先IDは共有できません。';

  @override
  String get refuseLink => 'リンクは投稿できません。';

  @override
  String get refuseInappropriate => 'やさしい言葉を使ってください。';

  @override
  String get refuseSuspended => '管理者によりコミュニティ機能が停止されています。';

  @override
  String get refuseNotFound => 'そのコードは見つかりません。';

  @override
  String get refuseSelf => 'それはあなた自身のコードです。';

  @override
  String get refuseAlready => 'すでに完了しています。';

  @override
  String get refuseNotFriends => '友だちとだけチャットできます。';

  @override
  String get refuseChatOff => '保護者がチャットをオフにしています。';

  @override
  String get refuseBlocked => 'ブロック設定のため利用できません。';

  @override
  String get refuseNotAllowed => 'この操作の権限がありません。';

  @override
  String get myMemberCode => 'わたしの会員コード';

  @override
  String get memberCodeHint => '実際に知っている人にだけ教えてね。';

  @override
  String get memberCodeLabel => 'コード';

  @override
  String get confirm => 'OK';

  @override
  String get addFriend => '友だち追加';

  @override
  String get friendRequestSent => '友だち申請を送りました。';

  @override
  String get friendRequests => '友だち申請';

  @override
  String get accept => '承認';

  @override
  String get decline => '拒否';

  @override
  String get noFriends => 'まだ友だちがいません。会員コードで追加しよう。';

  @override
  String get requestPending => '返事待ち';

  @override
  String get blockedMembers => 'ブロック中';

  @override
  String get unblock => 'ブロック解除';

  @override
  String get removeFriend => '友だちから削除';

  @override
  String get chatSafety => 'パスワードを教えたり、知らない人と会ったりしないで。メッセージを長押しで通報できます。';

  @override
  String get typeMessage => 'メッセージ';

  @override
  String get createGroup => 'グループ作成';

  @override
  String get joinGroup => 'コードで参加';

  @override
  String get joinedGroup => 'グループに参加しました。';

  @override
  String get groupName => 'グループ名';

  @override
  String get groupsHint => '仲間と一緒に学ぼう：グループで質問やノートを共有。';

  @override
  String get groupsTeacherHint => 'クラスを作り、コードを生徒に共有して、コースを宿題に出しましょう。';

  @override
  String get noGroups => 'まだグループに参加していません。';

  @override
  String memberCount(int count) {
    return 'メンバー $count 人';
  }

  @override
  String homeworkCount(int count) {
    return '宿題 $count 件';
  }

  @override
  String get groupCode => 'グループコード';

  @override
  String get groupCodeHint => 'メンバーはこのコードで参加します。';

  @override
  String get homework => '宿題';

  @override
  String get assignHomework => '宿題を出す';

  @override
  String get noHomework => '宿題はありません。';

  @override
  String get done => '完了';

  @override
  String get groupDiscussion => 'グループの話し合い';

  @override
  String get leaveGroup => 'グループを抜ける';

  @override
  String get deleteGroup => 'グループを削除';

  @override
  String get tapForProgress => 'タップで生徒ごとの進み具合';

  @override
  String get noStudentsYet => 'まだ生徒が参加していません。';

  @override
  String classCompletion(int done, int total) {
    return '$total 人中 $done 人が完了';
  }

  @override
  String get family => '家族';

  @override
  String get familyParentHint =>
      'お子さまに会員コード（プロフィール › 家族）を聞いてください。お子さまの承認で連携されます。';

  @override
  String get familyChildHint => 'このコードを保護者に伝えると、学習の様子を見てもらえます。';

  @override
  String get linkChild => '子どもを連携';

  @override
  String get linkRequested => '送信しました。お子さまの承認を待っています。';

  @override
  String get noChildren => '連携したお子さまはいません。';

  @override
  String get noParents => '保護者は連携されていません。';

  @override
  String get linkedParent => '連携中の保護者';

  @override
  String get parentWantsLink => '保護者として連携を希望しています';

  @override
  String get unlink => '連携解除';

  @override
  String get waitingForChild => 'お子さまの承認待ちです。';

  @override
  String childSummary(int lessons, int quizzes, String average, int mistakes) {
    return 'レッスン $lessons · テスト $quizzes 回 · 平均 $average · 復習 $mistakes 問';
  }

  @override
  String get allowChat => 'プライベートチャットを許可';

  @override
  String get allowChatHint => '掲示板とグループは引き続き使えます。';

  @override
  String get teacherStudio => '先生スタジオ';

  @override
  String get studioHint => 'コースを作って審査に出しましょう。承認されると全員に公開されます。';

  @override
  String get newCourse => '新しいコース';

  @override
  String get noCourses => 'まだコースがありません。';

  @override
  String get untitled => '無題';

  @override
  String questionCount(int count) {
    return '$count 問';
  }

  @override
  String get statusDraft => '下書き';

  @override
  String get statusPending => '審査中';

  @override
  String get statusPublished => '公開中';

  @override
  String get statusRejected => '要修正';

  @override
  String get reviewerNote => '審査コメント';

  @override
  String get pendingLocked => '審査中のため編集できません。';

  @override
  String get publishedLocked => '公開中です。編集するには管理者に非公開にしてもらってください。';

  @override
  String get courseTitle => 'コース名';

  @override
  String get courseSummary => '概要';

  @override
  String get minutesShort => '分';

  @override
  String get addLesson => 'レッスン追加';

  @override
  String get editLesson => 'レッスン編集';

  @override
  String get lessonTitle => 'レッスン名';

  @override
  String get lessonBody => '教材テキスト';

  @override
  String get lessonBodyHint => '段落の間は1行空けます。「## 」で始まる行は見出しになります。';

  @override
  String get noLessonsYet => 'レッスンがありません。';

  @override
  String get addQuestion => '問題追加';

  @override
  String get noQuestionsYet => '問題がありません。';

  @override
  String get typeSingle => '選択問題';

  @override
  String get typeFill => '穴埋め';

  @override
  String get questionPrompt => '問題文';

  @override
  String optionN(int n) {
    return '選択肢 $n';
  }

  @override
  String get markCorrectHint => '正解の選択肢の丸を選んでください。';

  @override
  String get acceptedAnswers => '正解';

  @override
  String get acceptedAnswersHint => '複数の正解はカンマで区切ります。';

  @override
  String get explanationOptional => '解説（任意）';

  @override
  String get questionIncomplete => '問題文と答えを入力してください。';

  @override
  String get save => '保存';

  @override
  String get saved => '保存しました。';

  @override
  String get saveDraft => '下書き保存';

  @override
  String get submitForReview => '審査に出す';

  @override
  String get submittedForReview => '審査に出しました。';

  @override
  String get cannotSubmit => 'まだ提出できません';

  @override
  String get problemNoTitle => 'コース名を入力してください。';

  @override
  String get problemNoSummary => '概要を入力してください。';

  @override
  String get problemNoLessons => 'レッスンを1つ以上追加してください。';

  @override
  String get problemNoQuiz => '問題を1つ以上追加してください。';

  @override
  String get problemContent => 'リンク・連絡先・不適切な言葉が含まれています。';

  @override
  String get reviewPolicy => 'AIを使った教材も含め、すべてのコースは人の審査を経て公開されます。';

  @override
  String get preview => 'プレビュー';

  @override
  String get adminConsole => '管理コンソール';

  @override
  String get overview => '概要';

  @override
  String get reports => '通報';

  @override
  String get courseReview => 'コース審査';

  @override
  String get members => 'メンバー';

  @override
  String get forumPosts => '投稿';

  @override
  String get openReports => '未対応の通報';

  @override
  String get pendingCourses => '審査待ちコース';

  @override
  String get teacherCourses => '先生のコース';

  @override
  String get noReports => '未対応の通報はありません。';

  @override
  String reportedBy(String reporter, String author) {
    return '$reporter が $author を通報';
  }

  @override
  String get dismissReport => '問題なし';

  @override
  String get removeContent => '削除';

  @override
  String get suspendAuthor => '投稿者を停止';

  @override
  String get reviewChecklist => '承認前に正確さ・対象年齢・出典・安全性を確認してください。';

  @override
  String get noPendingCourses => '審査待ちのコースはありません。';

  @override
  String get approveCourse => '承認';

  @override
  String get rejectCourse => '差し戻し';

  @override
  String get rejectReason => '修正してほしい点';

  @override
  String get rejectReasonRequired => '理由を入力してください。';

  @override
  String get suspended => '停止中';

  @override
  String get roleLearner => '学習者';

  @override
  String get roleParent => '保護者';

  @override
  String get roleTeacher => '先生';

  @override
  String get roleAdmin => '管理者';

  @override
  String get devRole => 'アカウント種別（テスト用）';

  @override
  String get devRoleHint => '開発版のみ。本番では管理者が設定します。';

  @override
  String get notifications => 'お知らせ';

  @override
  String get notificationSettings => '通知設定';

  @override
  String get inboxEmpty => '新しいお知らせはありません！';

  @override
  String get inboxDaily => '今日の学習がまだ終わっていません。';

  @override
  String inboxMistakes(int count) {
    return '間違えた問題が $count 問あります。復習しよう。';
  }

  @override
  String inboxHomework(String course) {
    return '未完了の宿題：$course';
  }

  @override
  String inboxApproved(String course) {
    return 'コース「$course」が公開されました。';
  }

  @override
  String inboxRejected(String course) {
    return 'コース「$course」に修正が必要です。';
  }

  @override
  String inboxFriend(String name) {
    return '$name さんから友だち申請が届きました。';
  }

  @override
  String inboxFamily(String name) {
    return '$name さんが保護者として連携を希望しています。';
  }

  @override
  String inboxReply(String name, String post) {
    return '$name さんが「$post」に返信しました。';
  }

  @override
  String get notifyDaily => '毎日の学習リマインダー';

  @override
  String get notifyDailyDesc => '今日の学習が終わっていないとき';

  @override
  String get notifyExam => 'テスト・復習リマインダー';

  @override
  String get notifyExamDesc => '間違えた問題が残っているとき';

  @override
  String get notifyCourse => 'コースのお知らせ';

  @override
  String get notifyCourseDesc => 'クラスの宿題とコース審査の結果';

  @override
  String get notifyCommunity => 'コミュニティ';

  @override
  String get notifyCommunityDesc => '友だち・家族の申請、投稿への返信';

  @override
  String get notifyRewards => 'ごほうびのお知らせ';

  @override
  String get notifyRewardsDesc => '学習後の経験値・コインの表示';

  @override
  String get reminderTime => '通知の時刻';

  @override
  String get pushNotice => '現在はアプリ内に表示されます。クラウドに接続後はスマホにも通知が届きます。';

  @override
  String get about => 'アプリについて・ヘルプ';

  @override
  String get version => 'バージョン';

  @override
  String get help => '使い方';

  @override
  String get privacyPolicy => 'プライバシーポリシー';

  @override
  String get termsOfService => '利用規約';

  @override
  String get licenses => 'オープンソースライセンス';

  @override
  String get sendFeedback => 'ご意見・不具合の報告';

  @override
  String get sendFeedbackDesc => '問題の報告やアイデアの提案';

  @override
  String get feedbackBug => '不具合';

  @override
  String get feedbackSuggestion => 'アイデア';

  @override
  String get feedbackContent => '教材の内容';

  @override
  String get feedbackBody => '何が起きましたか？どうなると良いですか？';

  @override
  String get feedbackThanks => 'ありがとうございます！チームが確認します。';

  @override
  String get feedbackInbox => 'ご意見';

  @override
  String get noFeedback => 'ご意見はまだありません。';

  @override
  String get deleteAccount => 'アカウントを削除';

  @override
  String get deleteAccountTitle => 'アカウントを削除しますか？';

  @override
  String get deleteAccountBody =>
      '学習記録・コイン・アイテム・投稿・チャット・友だち・家族の連携がすべて削除され、元に戻せません。';
}
