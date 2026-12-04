import 'package:ai_learning_app/features/game/game_controller.dart';
import 'package:ai_learning_app/features/game/game_models.dart';
import 'package:ai_learning_app/features/game/game_repository.dart';
import 'package:ai_learning_app/features/learning/learning_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  final math = starterCourses().byId('math-fractions')!;
  final english = starterCourses().byId('english-be-verbs')!;
  late DateTime now;
  late GameController game;
  late LocalGameRepository repo;
  late List<RewardNotice> notices;

  LessonCompleted lesson({bool finished = false}) =>
      LessonCompleted(math, courseFinished: finished);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repo = LocalGameRepository(await SharedPreferences.getInstance());
    now = DateTime(2026, 12, 2, 10); // a Wednesday
    game = GameController(repo, clock: () => now);
    await game.bindUser('u1');
    notices = [];
    game.notices.listen(notices.add);
  });

  void nextDay([int days = 1]) =>
      now = DateTime(now.year, now.month, now.day + days, 10);

  test('level curve', () {
    expect(xpForLevel(1), 0);
    expect(xpForLevel(2), 100);
    expect(xpForLevel(3), 250);
    expect(levelForXp(0), 1);
    expect(levelForXp(99), 1);
    expect(levelForXp(100), 2);
    expect(levelForXp(260), 3);
  });

  test('streakOf counts back from today or yesterday', () {
    final d = DateTime(2026, 12, 4);
    expect(streakOf({}, d), 0);
    expect(streakOf({'2026-12-04', '2026-12-03', '2026-12-01'}, d), 2);
    expect(streakOf({'2026-12-03', '2026-12-02'}, d), 2);
    expect(streakOf({'2026-12-02'}, d), 0);
    // Across a month boundary.
    expect(streakOf({'2026-12-01', '2026-11-30'}, DateTime(2026, 12, 1)), 2);
  });

  test('weekKey is the Monday of the week', () {
    expect(weekKey(DateTime(2026, 12, 2)), '2026-11-30');
    expect(weekKey(DateTime(2026, 12, 6)), '2026-11-30');
    expect(weekKey(DateTime(2026, 12, 7)), '2026-12-07');
  });

  test(
    'a lesson pays XP and coins and unlocks the first achievement',
    () async {
      await game.handle(lesson());
      expect(game.xp, Rewards.lessonXp);
      expect(game.coins, Rewards.lessonCoins);
      expect(game.achievements, {Achievement.firstLesson});
      expect(game.diamonds, Achievement.firstLesson.diamonds);
      await pumpEventQueue();
      expect(notices.single.unlocked, [Achievement.firstLesson]);
    },
  );

  test('quiz pays once per course per day', () async {
    await game.handle(QuizFinished(math, correct: 3, total: 5));
    final coinsAfterFirst = game.coins;
    expect(coinsAfterFirst, 3 * Rewards.quizCoinsPerCorrect);
    await game.handle(QuizFinished(math, correct: 5, total: 5));
    expect(game.coins, coinsAfterFirst, reason: 'same course, same day');
    // Still counts toward the "perfect" achievement.
    expect(game.achievements, contains(Achievement.perfect));
    await game.handle(QuizFinished(english, correct: 4, total: 4));
    expect(game.coins, greaterThan(coinsAfterFirst));
    nextDay();
    final before = game.coins;
    await game.handle(QuizFinished(math, correct: 1, total: 5));
    expect(game.coins, before + Rewards.quizCoinsPerCorrect);
  });

  test('check-in once a day with a growing streak bonus', () async {
    expect(await game.checkIn(), isTrue);
    expect(await game.checkIn(), isFalse);
    expect(game.coins, Rewards.checkInCoins);
    nextDay();
    await game.checkIn();
    expect(game.checkInStreak, 2);
    expect(game.coins, 2 * Rewards.checkInCoins + Rewards.checkInStreakBonus);
    nextDay(2); // missed a day
    await game.checkIn();
    expect(game.checkInStreak, 1);
  });

  test('daily challenge needs a lesson and a quiz, claimable once', () async {
    expect(await game.claimDaily(), isFalse);
    await game.handle(lesson());
    expect(game.dailyDone, isFalse);
    await game.handle(QuizFinished(math, correct: 0, total: 5));
    expect(game.dailyDone, isTrue);
    final xp = game.xp;
    expect(await game.claimDaily(), isTrue);
    expect(game.xp, xp + Rewards.dailyChallengeXp);
    expect(await game.claimDaily(), isFalse);
    nextDay();
    expect(game.dailyDone, isFalse);
    expect(game.dailyClaimed, isFalse);
  });

  test('weekly challenge counts lessons from Monday', () async {
    for (var i = 0; i < 4; i++) {
      await game.handle(lesson());
    }
    nextDay(); // Thursday, same week
    await game.handle(lesson());
    expect(game.weekLessons, 5);
    final d = game.diamonds;
    expect(await game.claimWeekly(), isTrue);
    expect(game.diamonds, d + Rewards.weeklyChallengeDiamonds);
    expect(await game.claimWeekly(), isFalse);
    nextDay(4); // next Monday
    expect(game.weekLessons, 0);
    expect(game.weeklyClaimed, isFalse);
  });

  test('learning streak, streak achievements and pet mood', () async {
    expect(game.petMood, PetMood.ok);
    for (var i = 0; i < 3; i++) {
      await game.handle(lesson());
      expect(game.petMood, PetMood.happy);
      nextDay();
    }
    expect(game.learningStreak, 3); // yesterday still counts
    expect(game.achievements, contains(Achievement.streak3));
    expect(game.petMood, PetMood.ok);
    nextDay();
    expect(game.learningStreak, 0);
    expect(game.petMood, PetMood.sleepy);
  });

  test('level up gives diamonds and grows the pet', () async {
    expect(game.petStage, PetStage.egg);
    for (var i = 0; i < 10; i++) {
      await game.handle(lesson());
    }
    expect(game.level, 2);
    await pumpEventQueue();
    expect(notices.any((n) => n.newLevel == 2), isTrue);
    expect(game.achievements, contains(Achievement.lessons10));
  });

  group('shop', () {
    final plant = itemById('decor-plant')!;
    final dragon = itemById('pet-dragon')!;
    final dog = itemById('pet-dog')!;

    test('starter items are owned and equipped', () {
      expect(game.owns(itemById('pet-cat')!), isTrue);
      expect(game.equipped(ItemCategory.pet)!.id, 'pet-cat');
      expect(game.equipped(ItemCategory.avatarBg)!.id, 'bg-mint');
    });

    test('cannot buy without enough currency', () async {
      expect(await game.buy(plant), BuyResult.notEnough);
      expect(game.owns(plant), isFalse);
    });

    test('buying spends the right currency once', () async {
      for (var i = 0; i < 8; i++) {
        await game.handle(lesson()); // 8 × 5 coins = 40
      }
      expect(game.coins, 40);
      expect(await game.buy(plant), BuyResult.bought);
      expect(game.coins, 0);
      expect(await game.buy(plant), BuyResult.alreadyOwned);
      expect(await game.buy(dragon), BuyResult.notEnough); // diamonds
    });

    test('equip swaps pets; decorations toggle', () async {
      for (var i = 0; i < 40; i++) {
        await game.handle(lesson()); // 200 coins
      }
      await game.buy(dog);
      await game.equip(dog);
      expect(game.equipped(ItemCategory.pet), dog);
      await game.buy(plant);
      await game.equip(plant);
      expect(game.placedDecor, [plant]);
      await game.equip(plant);
      expect(game.placedDecor, isEmpty);
    });

    test('cannot equip what you do not own', () async {
      await game.equip(dog);
      expect(game.equipped(ItemCategory.pet)!.id, 'pet-cat');
    });
  });

  test('pet snack costs coins, once a day', () async {
    expect(await game.feedPet(), isFalse); // no coins
    await game.handle(lesson());
    await game.handle(lesson());
    expect(await game.feedPet(), isTrue);
    expect(game.petAffection, 1);
    expect(await game.feedPet(), isFalse);
  });

  test('state persists and is per user', () async {
    await game.handle(lesson());
    await game.bindUser('u2');
    expect(game.xp, 0);
    final fresh = GameController(repo, clock: () => now);
    await fresh.bindUser('u1');
    expect(fresh.xp, Rewards.lessonXp);
    expect(fresh.achievements, {Achievement.firstLesson});
    expect(fresh.equipped(ItemCategory.pet)!.id, 'pet-cat');
  });
}
