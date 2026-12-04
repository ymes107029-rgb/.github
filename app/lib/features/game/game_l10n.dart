import '../../l10n/gen/app_localizations.dart';
import 'game_controller.dart';
import 'game_models.dart';

extension GameL10n on AppLocalizations {
  String achievementName(Achievement a) => switch (a) {
    Achievement.firstLesson => achFirstLesson,
    Achievement.lessons10 => achLessons10,
    Achievement.firstQuiz => achFirstQuiz,
    Achievement.perfect => achPerfect,
    Achievement.courseDone => achCourseDone,
    Achievement.streak3 => achStreak3,
    Achievement.streak7 => achStreak7,
    Achievement.mastered5 => achMastered5,
    Achievement.level5 => achLevel5,
  };

  String achievementDesc(Achievement a) => switch (a) {
    Achievement.firstLesson => achFirstLessonDesc,
    Achievement.lessons10 => achLessons10Desc,
    Achievement.firstQuiz => achFirstQuizDesc,
    Achievement.perfect => achPerfectDesc,
    Achievement.courseDone => achCourseDoneDesc,
    Achievement.streak3 => achStreak3Desc,
    Achievement.streak7 => achStreak7Desc,
    Achievement.mastered5 => achMastered5Desc,
    Achievement.level5 => achLevel5Desc,
  };

  String categoryName(ItemCategory c) => switch (c) {
    ItemCategory.teacherOutfit => catTeacherOutfit,
    ItemCategory.teacherLook => catTeacherLook,
    ItemCategory.pet => catPet,
    ItemCategory.petOutfit => catPetOutfit,
    ItemCategory.roomDecor => catRoomDecor,
    ItemCategory.avatarBg => catAvatarBg,
  };

  String itemName(ShopItem i) => switch (i.id) {
    'outfit-cardigan' => itemOutfitCardigan,
    'outfit-labcoat' => itemOutfitLabcoat,
    'outfit-graduation' => itemOutfitGraduation,
    'look-glasses' => itemLookGlasses,
    'look-starclip' => itemLookStarClip,
    'pet-cat' => itemPetCat,
    'pet-dog' => itemPetDog,
    'pet-bunny' => itemPetBunny,
    'pet-dragon' => itemPetDragon,
    'petwear-scarf' => itemPetScarf,
    'petwear-crown' => itemPetCrown,
    'decor-plant' => itemDecorPlant,
    'decor-lamp' => itemDecorLamp,
    'decor-bookshelf' => itemDecorBookshelf,
    'decor-telescope' => itemDecorTelescope,
    'bg-mint' => itemBgMint,
    'bg-peach' => itemBgPeach,
    'bg-lavender' => itemBgLavender,
    'bg-sky' => itemBgSky,
    _ => i.id,
  };

  String price(ShopItem i) => i.currency == Currency.coins
      ? '${i.price} $coins'
      : '${i.price} $diamonds';

  String petStageName(PetStage s) => switch (s) {
    PetStage.egg => petStageEgg,
    PetStage.baby => petStageBaby,
    PetStage.teen => petStageTeen,
    PetStage.adult => petStageAdult,
  };

  /// One line summarising a reward, e.g. "+10 XP · +5 coins".
  String rewardSummary(RewardNotice n) => [
    if (n.checkInStreak case final s?) checkInReward(s),
    if (n.xp > 0) rewardXp(n.xp),
    if (n.coins > 0) rewardCoins(n.coins),
    if (n.diamonds > 0) rewardDiamonds(n.diamonds),
    if (n.newLevel case final lv?) levelUp(lv),
    for (final a in n.unlocked) achievementUnlocked(achievementName(a)),
  ].join(' · ');
}
