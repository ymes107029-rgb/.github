import 'package:material_ui/material_ui.dart';

/// Reward amounts. Kept in one place so they are easy to tune and,
/// later, to mirror in the Cloud Functions that grant them for real.
abstract final class Rewards {
  static const lessonXp = 10, lessonCoins = 5;
  static const quizXpPerCorrect = 2, quizCoinsPerCorrect = 2;
  static const perfectXp = 10, perfectCoins = 10;
  static const checkInXp = 5, checkInCoins = 10, checkInStreakBonus = 2;
  static const dailyChallengeXp = 10, dailyChallengeCoins = 20;
  static const weeklyChallengeDiamonds = 5;
  static const levelUpDiamonds = 2;
  static const petSnackPrice = 10;
  static const weeklyLessonGoal = 5;
}

/// Total XP needed to reach [level]: each level costs 50 more than the last.
int xpForLevel(int level) => 50 * (level - 1) + 25 * (level - 1) * level;

int levelForXp(int xp) {
  var level = 1;
  while (xp >= xpForLevel(level + 1)) {
    level++;
  }
  return level;
}

/// "2026-12-04" in local time.
String dayKey(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

DateTime _date(DateTime t) => DateTime(t.year, t.month, t.day);

/// Key of the week (Monday-based) containing [t].
String weekKey(DateTime t) =>
    dayKey(_date(t).subtract(Duration(days: t.weekday - 1)));

/// Days in a row, ending today or yesterday, that appear in [days].
int streakOf(Set<String> days, DateTime now) {
  var d = _date(now);
  if (!days.contains(dayKey(d))) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (days.contains(dayKey(d))) {
    n++;
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return n;
}

class DayActivity {
  DayActivity({this.lessons = 0, this.quizzes = 0});
  int lessons;
  int quizzes;

  Map<String, Object?> toJson() => {'l': lessons, 'q': quizzes};
  factory DayActivity.fromJson(Map<String, Object?> j) =>
      DayActivity(lessons: j['l'] as int? ?? 0, quizzes: j['q'] as int? ?? 0);
}

enum Achievement {
  firstLesson(Icons.flag_rounded, 1),
  lessons10(Icons.menu_book_rounded, 3),
  firstQuiz(Icons.edit_note_rounded, 1),
  perfect(Icons.workspace_premium_rounded, 2),
  courseDone(Icons.school_rounded, 3),
  streak3(Icons.local_fire_department_rounded, 2),
  streak7(Icons.whatshot_rounded, 5),
  mastered5(Icons.replay_circle_filled_rounded, 3),
  level5(Icons.star_rounded, 3);

  const Achievement(this.icon, this.diamonds);
  final IconData icon;
  final int diamonds;
}

enum ItemCategory {
  teacherOutfit,
  teacherLook,
  pet,
  petOutfit,
  roomDecor,
  avatarBg,
}

enum Currency { coins, diamonds }

class ShopItem {
  const ShopItem(
    this.id,
    this.category,
    this.icon,
    this.color, {
    this.price = 0,
    this.currency = Currency.coins,
    this.starter = false,
  });

  final String id;
  final ItemCategory category;
  final IconData icon;
  final Color color;
  final int price;
  final Currency currency;

  /// Owned and in use from the start.
  final bool starter;
}

/// Everything sold in the shop. Decorative only: nothing here affects
/// lessons, quizzes or scores (plan section 2.4 / 5).
const shopCatalog = <ShopItem>[
  ShopItem(
    'outfit-cardigan',
    ItemCategory.teacherOutfit,
    Icons.checkroom_rounded,
    Color(0xFFF4B393),
    price: 80,
  ),
  ShopItem(
    'outfit-labcoat',
    ItemCategory.teacherOutfit,
    Icons.science_rounded,
    Color(0xFF8EC5E8),
    price: 120,
  ),
  ShopItem(
    'outfit-graduation',
    ItemCategory.teacherOutfit,
    Icons.school_rounded,
    Color(0xFF6C6A9E),
    price: 10,
    currency: Currency.diamonds,
  ),
  ShopItem(
    'look-glasses',
    ItemCategory.teacherLook,
    Icons.visibility_rounded,
    Color(0xFF7CC6B6),
    price: 60,
  ),
  ShopItem(
    'look-starclip',
    ItemCategory.teacherLook,
    Icons.star_rounded,
    Color(0xFFF2D58A),
    price: 90,
  ),
  ShopItem(
    'pet-cat',
    ItemCategory.pet,
    Icons.pets_rounded,
    Color(0xFFF4B393),
    starter: true,
  ),
  ShopItem(
    'pet-dog',
    ItemCategory.pet,
    Icons.pets_rounded,
    Color(0xFFC8A27A),
    price: 150,
  ),
  ShopItem(
    'pet-bunny',
    ItemCategory.pet,
    Icons.cruelty_free_rounded,
    Color(0xFFE9A6B8),
    price: 150,
  ),
  ShopItem(
    'pet-dragon',
    ItemCategory.pet,
    Icons.local_fire_department_rounded,
    Color(0xFF7CC6B6),
    price: 20,
    currency: Currency.diamonds,
  ),
  ShopItem(
    'petwear-scarf',
    ItemCategory.petOutfit,
    Icons.dry_cleaning_rounded,
    Color(0xFFE9A6B8),
    price: 50,
  ),
  ShopItem(
    'petwear-crown',
    ItemCategory.petOutfit,
    Icons.emoji_events_rounded,
    Color(0xFFF2D58A),
    price: 8,
    currency: Currency.diamonds,
  ),
  ShopItem(
    'decor-plant',
    ItemCategory.roomDecor,
    Icons.local_florist_rounded,
    Color(0xFFA7C4A0),
    price: 40,
  ),
  ShopItem(
    'decor-lamp',
    ItemCategory.roomDecor,
    Icons.light_rounded,
    Color(0xFFF2D58A),
    price: 70,
  ),
  ShopItem(
    'decor-bookshelf',
    ItemCategory.roomDecor,
    Icons.shelves,
    Color(0xFFC8A27A),
    price: 100,
  ),
  ShopItem(
    'decor-telescope',
    ItemCategory.roomDecor,
    Icons.travel_explore_rounded,
    Color(0xFFB6A8E0),
    price: 12,
    currency: Currency.diamonds,
  ),
  ShopItem(
    'bg-mint',
    ItemCategory.avatarBg,
    Icons.circle,
    Color(0xFF7CC6B6),
    starter: true,
  ),
  ShopItem(
    'bg-peach',
    ItemCategory.avatarBg,
    Icons.circle,
    Color(0xFFF4B393),
    price: 30,
  ),
  ShopItem(
    'bg-lavender',
    ItemCategory.avatarBg,
    Icons.circle,
    Color(0xFFB6A8E0),
    price: 30,
  ),
  ShopItem(
    'bg-sky',
    ItemCategory.avatarBg,
    Icons.circle,
    Color(0xFF8EC5E8),
    price: 30,
  ),
];

ShopItem? itemById(String id) =>
    shopCatalog.where((i) => i.id == id).firstOrNull;

/// One learner's game progress, persisted as JSON.
class GameState {
  GameState({
    this.xp = 0,
    this.coins = 0,
    this.diamonds = 0,
    Set<String>? checkIns,
    Map<String, DayActivity>? activity,
    Set<Achievement>? achievements,
    Set<String>? owned,
    Map<ItemCategory, String>? equipped,
    Set<String>? placedDecor,
    Set<String>? claimed,
    Map<String, String>? quizRewardDays,
    Map<String, int>? counters,
    this.petAffection = 0,
    this.petFedOn,
  }) : checkIns = checkIns ?? {},
       activity = activity ?? {},
       achievements = achievements ?? {},
       owned =
           owned ??
           {
             for (final i in shopCatalog)
               if (i.starter) i.id,
           },
       equipped =
           equipped ??
           {
             for (final i in shopCatalog)
               if (i.starter) i.category: i.id,
           },
       placedDecor = placedDecor ?? {},
       claimed = claimed ?? {},
       quizRewardDays = quizRewardDays ?? {},
       counters = counters ?? {};

  int xp, coins, diamonds;
  final Set<String> checkIns;
  final Map<String, DayActivity> activity;
  final Set<Achievement> achievements;
  final Set<String> owned;
  final Map<ItemCategory, String> equipped;
  final Set<String> placedDecor;

  /// Challenge rewards already taken, e.g. "daily:2026-12-04".
  final Set<String> claimed;

  /// courseId → day its quiz last paid out (one paid attempt per day).
  final Map<String, String> quizRewardDays;

  /// lessons, quizzes, perfect, courses, mastered.
  final Map<String, int> counters;
  int petAffection;
  String? petFedOn;

  int count(String key) => counters[key] ?? 0;
  void bump(String key, [int by = 1]) => counters[key] = count(key) + by;

  DayActivity day(String key) => activity.putIfAbsent(key, DayActivity.new);

  Map<String, Object?> toJson() => {
    'xp': xp,
    'coins': coins,
    'diamonds': diamonds,
    'checkIns': checkIns.toList(),
    'activity': {for (final e in activity.entries) e.key: e.value.toJson()},
    'achievements': [for (final a in achievements) a.name],
    'owned': owned.toList(),
    'equipped': {for (final e in equipped.entries) e.key.name: e.value},
    'placedDecor': placedDecor.toList(),
    'claimed': claimed.toList(),
    'quizRewardDays': quizRewardDays,
    'counters': counters,
    'petAffection': petAffection,
    'petFedOn': petFedOn,
  };

  factory GameState.fromJson(Map<String, Object?> j) {
    List<String> strings(String k) => (j[k] as List? ?? []).cast<String>();
    Map<String, Object?> map(String k) =>
        (j[k] as Map? ?? {}).cast<String, Object?>();
    return GameState(
      xp: j['xp'] as int? ?? 0,
      coins: j['coins'] as int? ?? 0,
      diamonds: j['diamonds'] as int? ?? 0,
      checkIns: {...strings('checkIns')},
      activity: {
        for (final e in map('activity').entries)
          e.key: DayActivity.fromJson((e.value! as Map).cast()),
      },
      achievements: {
        for (final n in strings('achievements'))
          ?Achievement.values.asNameMap()[n],
      },
      owned: {...strings('owned')},
      equipped: {
        for (final e in map('equipped').entries)
          ?ItemCategory.values.asNameMap()[e.key]: e.value! as String,
      },
      placedDecor: {...strings('placedDecor')},
      claimed: {...strings('claimed')},
      quizRewardDays: map('quizRewardDays').cast<String, String>(),
      counters: map('counters').cast<String, int>(),
      petAffection: j['petAffection'] as int? ?? 0,
      petFedOn: j['petFedOn'] as String?,
    );
  }
}
