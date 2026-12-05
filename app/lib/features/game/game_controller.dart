import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../learning/learning_controller.dart';
import 'game_models.dart';
import 'game_repository.dart';

/// What one action earned, for a short on-screen message.
class RewardNotice {
  RewardNotice({this.checkInStreak});

  int xp = 0, coins = 0, diamonds = 0;
  int? newLevel;
  final unlocked = <Achievement>[];
  final int? checkInStreak;

  bool get isEmpty =>
      xp == 0 &&
      coins == 0 &&
      diamonds == 0 &&
      newLevel == null &&
      unlocked.isEmpty;
}

enum PetStage { egg, baby, teen, adult }

enum PetMood { happy, ok, sleepy }

enum BuyResult { bought, alreadyOwned, notEnough }

/// XP, levels, currencies, streaks, challenges, achievements, shop and pet.
class GameController extends ChangeNotifier {
  GameController(this._repo, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final GameRepository _repo;
  final DateTime Function() _clock;
  final _notices = StreamController<RewardNotice>.broadcast();

  String? _uid;
  GameState _s = GameState();

  Stream<RewardNotice> get notices => _notices.stream;

  /// Erases the signed-in learner's game data (account deletion).
  Future<void> deleteData() async {
    if (_uid case final uid?) await _repo.delete(uid);
    _s = GameState();
    notifyListeners();
  }

  Future<void> bindUser(String? uid) async {
    if (uid == _uid) return;
    _uid = uid;
    final s = uid == null ? GameState() : await _repo.load(uid);
    if (uid != _uid) return;
    _s = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _notices.close();
    super.dispose();
  }

  // ---- read-only views -------------------------------------------------

  DateTime get _now => _clock();
  String get _today => dayKey(_now);

  int get xp => _s.xp;
  int get coins => _s.coins;
  int get diamonds => _s.diamonds;
  int get level => levelForXp(_s.xp);
  int get xpIntoLevel => _s.xp - xpForLevel(level);
  int get xpLevelSpan => xpForLevel(level + 1) - xpForLevel(level);

  Set<String> get _studyDays => {
    for (final e in _s.activity.entries)
      if (e.value.lessons + e.value.quizzes > 0) e.key,
  };

  /// Consecutive days with at least one lesson or quiz.
  int get learningStreak => streakOf(_studyDays, _now);
  int get checkInStreak => streakOf(_s.checkIns, _now);
  bool get checkedInToday => _s.checkIns.contains(_today);

  DayActivity get _todayActivity => _s.activity[_today] ?? DayActivity();
  int get todayLessons => _todayActivity.lessons;
  int get todayQuizzes => _todayActivity.quizzes;
  bool get dailyDone => todayLessons >= 1 && todayQuizzes >= 1;
  bool get dailyClaimed => _s.claimed.contains('daily:$_today');

  int get weekLessons {
    final now = _now;
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    var n = 0;
    for (var i = 0; i < 7; i++) {
      final d = DateTime(monday.year, monday.month, monday.day + i);
      n += _s.activity[dayKey(d)]?.lessons ?? 0;
    }
    return n;
  }

  bool get weeklyDone => weekLessons >= Rewards.weeklyLessonGoal;
  bool get weeklyClaimed => _s.claimed.contains('weekly:${weekKey(_now)}');

  Set<Achievement> get achievements => Set.unmodifiable(_s.achievements);
  bool owns(ShopItem i) => _s.owned.contains(i.id);
  bool isEquipped(ShopItem i) => i.category == ItemCategory.roomDecor
      ? _s.placedDecor.contains(i.id)
      : _s.equipped[i.category] == i.id;
  ShopItem? equipped(ItemCategory c) =>
      _s.equipped[c] == null ? null : itemById(_s.equipped[c]!);
  List<ShopItem> get placedDecor => [
    for (final i in shopCatalog)
      if (_s.placedDecor.contains(i.id)) i,
  ];
  List<ShopItem> get ownedDecor => [
    for (final i in shopCatalog)
      if (i.category == ItemCategory.roomDecor && owns(i)) i,
  ];

  PetStage get petStage => switch (level) {
    <= 2 => PetStage.egg,
    <= 4 => PetStage.baby,
    <= 9 => PetStage.teen,
    _ => PetStage.adult,
  };

  PetMood get petMood {
    final days = _studyDays;
    if (days.contains(_today)) return PetMood.happy;
    final y = _now.subtract(const Duration(days: 1));
    if (days.isEmpty ||
        days.contains(dayKey(DateTime(y.year, y.month, y.day)))) {
      return PetMood.ok;
    }
    return PetMood.sleepy;
  }

  int get petAffection => _s.petAffection;
  bool get fedToday => _s.petFedOn == _today;

  // ---- actions ---------------------------------------------------------

  Future<void> handle(LearningEvent e) async {
    final n = RewardNotice();
    switch (e) {
      case LessonCompleted(:final courseFinished):
        _s.day(_today).lessons++;
        _s.bump('lessons');
        if (courseFinished) _s.bump('courses');
        _grant(n, xp: Rewards.lessonXp, coins: Rewards.lessonCoins);
      case QuizFinished(:final course, :final correct, :final total):
        _s.day(_today).quizzes++;
        _s.bump('quizzes');
        final perfect = total > 0 && correct == total;
        if (perfect) _s.bump('perfect');
        // Only the first attempt of a course each day pays, so retaking
        // the same quiz can't be farmed.
        if (_s.quizRewardDays[course.id] != _today) {
          _s.quizRewardDays[course.id] = _today;
          _grant(
            n,
            xp:
                correct * Rewards.quizXpPerCorrect +
                (perfect ? Rewards.perfectXp : 0),
            coins:
                correct * Rewards.quizCoinsPerCorrect +
                (perfect ? Rewards.perfectCoins : 0),
          );
        }
      case MistakesCleared(:final count):
        _s.bump('mastered', count);
    }
    await _commit(n);
  }

  Future<bool> checkIn() async {
    if (checkedInToday) return false;
    _s.checkIns.add(_today);
    final streak = checkInStreak;
    final n = RewardNotice(checkInStreak: streak);
    _grant(
      n,
      xp: Rewards.checkInXp,
      coins:
          Rewards.checkInCoins +
          Rewards.checkInStreakBonus * (streak.clamp(1, 7) - 1),
    );
    await _commit(n);
    return true;
  }

  Future<bool> claimDaily() async {
    if (!dailyDone || dailyClaimed) return false;
    _s.claimed.add('daily:$_today');
    final n = RewardNotice();
    _grant(n, xp: Rewards.dailyChallengeXp, coins: Rewards.dailyChallengeCoins);
    await _commit(n);
    return true;
  }

  Future<bool> claimWeekly() async {
    if (!weeklyDone || weeklyClaimed) return false;
    _s.claimed.add('weekly:${weekKey(_now)}');
    final n = RewardNotice();
    _grant(n, diamonds: Rewards.weeklyChallengeDiamonds);
    await _commit(n);
    return true;
  }

  Future<BuyResult> buy(ShopItem item) async {
    if (owns(item)) return BuyResult.alreadyOwned;
    final balance = item.currency == Currency.coins ? _s.coins : _s.diamonds;
    if (balance < item.price) return BuyResult.notEnough;
    if (item.currency == Currency.coins) {
      _s.coins -= item.price;
    } else {
      _s.diamonds -= item.price;
    }
    _s.owned.add(item.id);
    await _commit(null);
    return BuyResult.bought;
  }

  /// Puts an owned item to use; room decorations toggle on and off.
  Future<void> equip(ShopItem item) async {
    if (!owns(item)) return;
    if (item.category == ItemCategory.roomDecor) {
      if (!_s.placedDecor.remove(item.id)) _s.placedDecor.add(item.id);
    } else {
      _s.equipped[item.category] = item.id;
    }
    await _commit(null);
  }

  Future<bool> feedPet() async {
    if (fedToday || _s.coins < Rewards.petSnackPrice) return false;
    _s.coins -= Rewards.petSnackPrice;
    _s.petFedOn = _today;
    _s.petAffection++;
    await _commit(null);
    return true;
  }

  // ---- internals -------------------------------------------------------

  void _grant(RewardNotice n, {int xp = 0, int coins = 0, int diamonds = 0}) {
    final before = level;
    _s.xp += xp;
    _s.coins += coins;
    _s.diamonds += diamonds;
    n.xp += xp;
    n.coins += coins;
    n.diamonds += diamonds;
    final after = level;
    if (after > before) {
      n.newLevel = after;
      final bonus = (after - before) * Rewards.levelUpDiamonds;
      _s.diamonds += bonus;
      n.diamonds += bonus;
    }
  }

  bool _earned(Achievement a) => switch (a) {
    Achievement.firstLesson => _s.count('lessons') >= 1,
    Achievement.lessons10 => _s.count('lessons') >= 10,
    Achievement.firstQuiz => _s.count('quizzes') >= 1,
    Achievement.perfect => _s.count('perfect') >= 1,
    Achievement.courseDone => _s.count('courses') >= 1,
    Achievement.streak3 => learningStreak >= 3,
    Achievement.streak7 => learningStreak >= 7,
    Achievement.mastered5 => _s.count('mastered') >= 5,
    Achievement.level5 => level >= 5,
  };

  Future<void> _commit(RewardNotice? n) async {
    if (n != null) {
      // Unlocking can level up, which can unlock more: repeat until stable.
      var changed = true;
      while (changed) {
        changed = false;
        for (final a in Achievement.values) {
          if (!_s.achievements.contains(a) && _earned(a)) {
            _s.achievements.add(a);
            n.unlocked.add(a);
            _grant(n, diamonds: a.diamonds);
            changed = true;
          }
        }
      }
    }
    notifyListeners();
    if (_uid case final uid?) await _repo.save(uid, _s);
    if (n != null && !n.isEmpty) _notices.add(n);
  }
}
