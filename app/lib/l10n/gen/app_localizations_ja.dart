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
  String get tutorNotConnected =>
      'AI サービスはまだ接続されていません。フェーズ 4 で安全なバックエンド経由で追加されます。';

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
}
