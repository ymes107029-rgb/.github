extends Node
## 遊戲資料表：角色、武器、被動、怪物、首領、關卡、商店、成就。

const NA := "res://assets/na/"

# ---------------- 角色 ----------------
const CHARACTERS := {
	"aoi": {
		"name": "小藍", "title": "疾風見習忍者",
		"sheet": "Actor/Characters/NinjaBlue/SpriteSheet.png",
		"face": "Actor/Characters/NinjaBlue/Faceset.png",
		"weapon": "shuriken", "desc": "起始武器：手裡劍\n特性：移動速度 +10%",
		"bonus": {"speed": 0.10}, "unlock": "",
		"ult": "疾風・千刃亂舞",
	},
	"akamaru": {
		"name": "赤丸", "title": "紅蓮武士",
		"sheet": "Actor/Characters/RedSamurai/redsamurai.png",
		"face": "Actor/Characters/RedSamurai/Faceset.png",
		"weapon": "katana", "desc": "起始武器：居合斬\n特性：生命上限 +30、護甲 +1",
		"bonus": {"max_hp": 30.0, "armor": 1.0}, "unlock": "clear_1",
		"ult": "紅蓮・一閃",
	},
	"kitsune": {
		"name": "狐面", "title": "白狐暗殺者",
		"sheet": "Actor/Characters/MaskedNinja/SpriteSheet.png",
		"face": "Actor/Characters/MaskedNinja/Faceset.png",
		"weapon": "kunai", "desc": "起始武器：苦無\n特性：暴擊率 +10%",
		"bonus": {"crit": 0.10}, "unlock": "level_20",
		"ult": "白狐・影縫",
	},
	"master": {
		"name": "老師父", "title": "雷之隱者",
		"sheet": "Actor/Characters/Master/SpriteSheet.png",
		"face": "Actor/Characters/Master/Faceset.png",
		"weapon": "thunder", "desc": "起始武器：雷遁\n特性：經驗值 +15%",
		"bonus": {"xp": 0.15}, "unlock": "kills_3000",
		"ult": "天雷・神鳴",
	},
	"kage": {
		"name": "影", "title": "隱藏角色・無名之忍",
		"sheet": "Actor/Characters/NinjaDark/SpriteSheet.png",
		"face": "Actor/Characters/NinjaDark/Faceset.png",
		"weapon": "spirit", "desc": "起始武器：式神\n特性：全傷害 +15%、冷卻 -10%",
		"bonus": {"might": 0.15, "cooldown": 0.10}, "unlock": "scrolls_9",
		"ult": "影・百鬼夜行",
	},
	"iwabo": {
		"name": "岩坊", "title": "金剛力僧兵",
		"sheet": "Actor/Characters/Monk2/SpriteSheet.png",
		"face": "Actor/Characters/Monk2/Faceset.png",
		"weapon": "rock", "desc": "起始武器：土遁・岩突\n特性：生命上限 +50，但移動速度 -8%",
		"bonus": {"max_hp": 50.0, "speed": -0.08}, "unlock": "clear_2",
		"ult": "金剛・大地鳴動",
	},
	"hayate": {
		"name": "疾矢", "title": "破魔的獵人",
		"sheet": "Actor/Characters/Hunter/SpriteSheet.png",
		"face": "Actor/Characters/Hunter/Faceset.png",
		"weapon": "arrow", "desc": "起始武器：破魔矢\n特性：暴擊率 +8%、移動速度 +5%",
		"bonus": {"crit": 0.08, "speed": 0.05}, "unlock": "combo_200",
		"ult": "破魔・流星千矢",
	},
	"yukimaru": {
		"name": "雪丸", "title": "雪國的冰忍",
		"sheet": "Actor/Characters/NinjaEskimo/SpriteSheet.png",
		"face": "Actor/Characters/NinjaEskimo/Faceset.png",
		"weapon": "ice", "desc": "起始武器：冰遁\n特性：拾取範圍 +30%、冷卻 -5%",
		"bonus": {"magnet": 0.3, "cooldown": 0.05}, "unlock": "clear_3",
		"ult": "雪華・六花封陣",
	},
	# ---- v1.8 新角色 ----
	"bakumaru": {
		"name": "爆丸", "title": "火藥忍者",
		"sheet": "Actor/Characters/NinjaBomb/SpriteSheet.png",
		"face": "Actor/Characters/NinjaBomb/Faceset.png",
		"weapon": "fireball", "desc": "起始武器：火遁\n特性：攻擊範圍 +20%",
		"bonus": {"area": 0.20}, "unlock": "ach:kill_1000",
		"ult": "爆炎・大花火",
	},
	"karasu": {
		"name": "鴉丸", "title": "黑羽鴉天狗",
		"sheet": "Actor/Characters/Tengu2/SpriteSheet.png",
		"face": "Actor/Characters/Tengu2/Faceset.png",
		"weapon": "wind", "desc": "起始武器：風遁・旋風\n特性：移速 +15%、衝刺冷卻 -30%",
		"bonus": {"speed": 0.15, "dash": 0.30}, "unlock": "ach:infinite_5",
		"ult": "天狗・颶風落",
	},
	"tsukihime": {
		"name": "月姬", "title": "月下的巫女",
		"sheet": "Actor/Characters/Princess/SpriteSheet.png",
		"face": "Actor/Characters/Princess/Faceset.png",
		"weapon": "beam", "desc": "起始武器：光遁・破邪光\n特性：奧義 +50%、回血 0.5/秒",
		"bonus": {"ult_gain": 0.5, "regen": 0.5}, "unlock": "ach:rage_first",
		"ult": "月華・十二光輪",
	},
	"yasha": {
		"name": "夜叉", "title": "嗜血的夜行者",
		"sheet": "Actor/Characters/Vampire/SpriteSheet.png",
		"face": "Actor/Characters/Vampire/Faceset.png",
		"weapon": "smoke", "desc": "起始武器：煙玉\n特性：擊殺回血 +0.3、生命 -20",
		"bonus": {"leech": 0.3, "max_hp": -20.0}, "unlock": "ach:last_stand",
		"ult": "血月・夜宴",
	},
	"tetsu": {
		"name": "鐵之介", "title": "鐵鎖武者",
		"sheet": "Actor/Characters/SamuraiBlue/SpriteSheet.png",
		"face": "Actor/Characters/SamuraiBlue/Faceset.png",
		"weapon": "kusari", "desc": "起始武器：鎖鐮\n特性：護甲 +2、生命上限 +20",
		"bonus": {"armor": 2.0, "max_hp": 20.0}, "unlock": "ach:combo_500",
		"ult": "修羅・鎖獄",
	},
	"seimei": {
		"name": "晴明", "title": "陰陽師",
		"sheet": "Actor/Characters/SorcererBlack/SpriteSheet.png",
		"face": "Actor/Characters/SorcererBlack/Faceset.png",
		"weapon": "aura", "desc": "起始武器：結界\n特性：夥伴傷害 +40%、開局帶夥伴",
		"bonus": {"ally": 0.40}, "unlock": "ach:fusion",
		"ult": "陰陽・式神召來",
	},
}
const CHAR_ORDER := ["aoi", "akamaru", "kitsune", "master", "iwabo", "hayate", "yukimaru", "kage",
	"bakumaru", "karasu", "tsukihime", "yasha", "tetsu", "seimei"]

const UNLOCK_TEXT := {
	"clear_1": "通關「竹林之丘」後解鎖",
	"ach:kill_1000": "取得成就「千斬」（單局擊敗 1000 隻）後解鎖",
	"ach:infinite_5": "取得成就「登城」（無限城到達第 5 層）後解鎖",
	"ach:rage_first": "取得成就「鬼神降臨」（第一次鬼神化）後解鎖",
	"ach:last_stand": "取得成就「九死一生」（在九死一生的爆發中活下來）後解鎖",
	"ach:combo_500": "取得成就「修羅之舞」（單局 500 連斬）後解鎖",
	"ach:fusion": "取得成就「大妖合體」（三隻同種夥伴合體）後解鎖",
	"level_20": "在任一局中達到 20 級後解鎖",
	"kills_3000": "累計擊敗 3000 隻妖怪後解鎖",
	"scrolls_9": "？？？（傳說散落各地的秘卷能喚醒他）",
	"clear_2": "通關「黃沙古城」後解鎖",
	"clear_3": "通關「雪見神社」後解鎖",
	"combo_200": "在任一局中達成 200 連斬後解鎖",
}

# ---------------- 武器 ----------------
# 每把武器 5 級；達 5 級且擁有對應被動即可在寶箱中進化。
const WEAPONS := {
	"shuriken": {"name": "手裡劍", "icon": "FX/Projectile/Shuriken.png", "icon_frames": 2,
		"desc": ["朝最近的敵人擲出旋轉手裡劍。", "多擲出 1 枚。", "傷害 +40%。", "多擲出 1 枚、穿透 +1。", "傷害 +40%、速度提升。"],
		"evo": "fuma", "evo_need": "haste"},
	"kunai": {"name": "苦無", "icon": "FX/Projectile/Kunai.png", "icon_frames": 1,
		"desc": ["朝瞄準方向快速連射苦無。", "多射出 1 支。", "傷害 +30%、冷卻 -15%。", "多射出 2 支。", "穿透 +2。"],
		"evo": "senbon", "evo_need": "amount"},
	"katana": {"name": "居合斬", "icon": "Items/Weapons/Katana/Sprite.png", "icon_frames": 1,
		"desc": ["向前方揮出強力斬擊並擊退敵人。", "斬擊範圍 +25%。", "傷害 +50%。", "前後同時斬擊。", "傷害 +50%、冷卻 -15%。"],
		"evo": "mikazuki", "evo_need": "might"},
	"fireball": {"name": "火遁", "icon": "FX/Projectile/Fireball.png", "icon_frames": 4,
		"desc": ["朝隨機敵人投出爆炸火球。", "爆炸範圍 +30%。", "多投 1 顆。", "傷害 +50%。", "多投 1 顆、留下火焰地帶。"],
		"evo": "gouka", "evo_need": "area"},
	"thunder": {"name": "雷遁", "icon": "Items/Scroll/ScrollThunder.png", "icon_frames": 1,
		"desc": ["天雷隨機劈中畫面中的敵人。", "多劈 1 道。", "傷害 +40%。", "多劈 2 道。", "雷擊範圍 +50%。"],
		"evo": "raijin", "evo_need": "luck"},
	"ice": {"name": "冰遁", "icon": "Items/Scroll/ScrollIce.png", "icon_frames": 1,
		"desc": ["向四周射出冰錐並使敵人減速。", "冰錐 +2。", "傷害 +40%。", "冰錐 +2、減速加強。", "傷害 +50%。"],
		"evo": "zero", "evo_need": "armor"},
	"spirit": {"name": "式神", "icon": "Items/Scroll/ScrollFire.png", "icon_frames": 1,
		"desc": ["召喚環繞身邊的靈火。", "靈火 +1。", "傷害 +40%、轉速提升。", "靈火 +1。", "環繞半徑擴大、持續時間延長。"],
		"evo": "hyakki", "evo_need": "speed"},
	"aura": {"name": "結界", "icon": "Items/Scroll/ScrollPlant.png", "icon_frames": 1,
		"desc": ["在身邊展開持續傷害的結界。", "範圍 +20%。", "傷害 +40%。", "範圍 +20%、敵人減速。", "傷害 +60%。"],
		"evo": "kyuukon", "evo_need": "magnet"},
	"rock": {"name": "土遁・岩突", "icon": "Items/Scroll/ScrollRock.png", "icon_frames": 1,
		"desc": ["朝瞄準方向接連隆起岩槍。", "岩槍 +2 根。", "傷害 +40%。", "同時隆起兩道岩槍。", "範圍 +30%、傷害 +30%。"],
		"evo": "chiretsu", "evo_need": "vital"},
	"arrow": {"name": "破魔矢", "icon": "Items/Weapons/Bow/Sprite.png", "icon_frames": 1,
		"desc": ["朝血量最多的敵人射出無限穿透的箭。", "多射 1 支。", "傷害 +50%。", "多射 1 支。", "傷害 +50%、冷卻 -20%。"],
		"evo": "hamaya", "evo_need": "luck"},
	"kusari": {"name": "鎖鐮", "icon": "Items/Weapons/Whip/Sprite.png", "icon_frames": 1,
		"desc": ["甩出鎖鐮繞身旋轉一圈，擊退周圍敵人。", "鎖鏈範圍 +25%。", "傷害 +40%。", "連續甩兩圈。", "傷害 +40%、冷卻 -20%。"],
		"evo": "shura", "evo_need": "guard"},
	"smoke": {"name": "煙玉", "icon": "FX/Projectile/CanonBall.png", "icon_frames": 5,
		"desc": ["投出煙玉炸開毒霧，持續傷害並減速敵人。", "毒霧範圍 +30%。", "多投 1 顆。", "毒傷 +60%、毒霧多留 1 秒。", "多投 1 顆、爆炸傷害 +50%。"],
		"evo": "dokugiri", "evo_need": "leech"},
	"wind": {"name": "風遁・旋風", "icon": "FX/Projectile/ShurikenMagic.png", "icon_frames": 2,
		"desc": ["放出緩慢前進的旋風，把敵人捲進中心反覆切割。", "多 1 道旋風。", "傷害 +40%。", "旋風變大 30%、多持續 1 秒。", "多 1 道旋風、傷害 +40%。"],
		"evo": "kamikaze", "evo_need": "shield"},
	"beam": {"name": "光遁・破邪光", "icon": "Items/Weapons/MagicWand/Sprite.png", "icon_frames": 1,
		"desc": ["朝瞄準方向射出貫穿一切的光束。", "左右再多 1 道光束。", "傷害 +40%。", "光束加粗 50%、射程 +30%。", "四方同時發射、傷害 +30%。"],
		"evo": "amaterasu", "evo_need": "laststand"},
}
const EVOLUTIONS := {
	"fuma": {"name": "風魔大手裡劍", "from": "shuriken", "desc": "巨大的迴旋手裡劍，無限穿透並會飛回手中。", "icon": "FX/Projectile/BigShuriken.png", "icon_frames": 2},
	"senbon": {"name": "千本苦無", "from": "kunai", "desc": "扇形齊射大量苦無，並追蹤敵人。", "icon": "FX/Projectile/BigKunai.png", "icon_frames": 1},
	"mikazuki": {"name": "月牙・居合", "from": "katana", "desc": "360 度迴旋斬，並放出月牙劍氣。", "icon": "Items/Weapons/Katana/Sprite.png", "icon_frames": 1},
	"gouka": {"name": "業火", "from": "fireball", "desc": "巨大火球引發連鎖爆炸，留下燃燒地獄。", "icon": "FX/Projectile/BigEnergyBall.png", "icon_frames": 4},
	"raijin": {"name": "雷神", "from": "thunder", "desc": "雷擊在敵人之間連鎖跳躍。", "icon": "Items/Scroll/ScrollThunder.png", "icon_frames": 1},
	"zero": {"name": "絕對零度", "from": "ice", "desc": "週期性冰封全畫面敵人。", "icon": "Items/Scroll/ScrollIce.png", "icon_frames": 1},
	"hyakki": {"name": "百鬼護法", "from": "spirit", "desc": "八道鬼火環繞並向外爆發。", "icon": "Items/Scroll/ScrollFire.png", "icon_frames": 1},
	"kyuukon": {"name": "吸魂結界", "from": "aura", "desc": "巨大結界吸引敵人，擊殺時回復生命。", "icon": "Items/Scroll/ScrollPlant.png", "icon_frames": 1},
	"chiretsu": {"name": "地裂天崩", "from": "rock", "desc": "八方同時隆起巨岩，暈眩命中的敵人。", "icon": "Items/Scroll/ScrollRock.png", "icon_frames": 1},
	"shura": {"name": "修羅鎖鐮", "from": "kusari", "desc": "雙鎖鐮連甩三圈，範圍大增並短暫暈眩敵人。", "icon": "Items/Weapons/Whip/Sprite.png", "icon_frames": 1},
	"dokugiri": {"name": "毒霧地獄", "from": "smoke", "desc": "三顆巨型煙玉，毒霧更大更久，減速 60%，霧中擊殺會回血。", "icon": "FX/Projectile/CanonBall.png", "icon_frames": 5},
	"kamikaze": {"name": "神風", "from": "wind", "desc": "三道巨大旋風螺旋擴散，強力吸住整群敵人。", "icon": "FX/Projectile/ShurikenMagic.png", "icon_frames": 2},
	"amaterasu": {"name": "天照", "from": "beam", "desc": "十字光束繞身旋轉半圈，焚盡周圍一切。", "icon": "Items/Weapons/MagicWand/Sprite.png", "icon_frames": 1},
	"hamaya": {"name": "天之破魔矢", "from": "arrow", "desc": "巨箭齊射，並從天降下破魔箭雨。", "icon": "Items/Weapons/Bow2/Sprite.png", "icon_frames": 1},
}

# ---------------- 被動 ----------------
# 等級沒有上限："max" 之前用 desc，之後每級用 over（超越強化）。
const PASSIVES := {
	"might": {"name": "鬼神之力", "icon": "Items/Food/Beaf.png", "desc": "全傷害 +10%。", "max": 5, "over": "全傷害再 +10%。"},
	"speed": {"name": "疾風草鞋", "icon": "Items/Food/TeaLeaf.png", "desc": "移動速度 +8%。", "max": 5, "over": "移動速度再 +3%（最高 +100%）。"},
	"armor": {"name": "鐵壁護甲", "icon": "Items/Food/Nut.png", "desc": "受到傷害 -1、生命上限 +10%。", "max": 5, "over": "受到傷害再 -1、生命上限 +5%。"},
	"vital": {"name": "大福飯糰", "icon": "Items/Food/Onigiri.png", "desc": "生命上限 +20，每秒回復 +0.3。", "max": 5, "over": "生命上限 +20，每秒回復 +0.3。"},
	"magnet": {"name": "招魂磁石", "icon": "Items/Food/FortuneCookie.png", "desc": "拾取範圍 +30%。", "max": 5, "over": "拾取範圍再 +15%。"},
	"haste": {"name": "神速卷軸", "icon": "Items/Scroll/ScrollEmpty.png", "desc": "武器冷卻 -8%。", "max": 5, "over": "武器冷卻再 -3%（最低為原本的 25%）。"},
	"amount": {"name": "分身之術", "icon": "Items/Food/Sushi.png", "desc": "投射物數量 +1（每 2 級）。", "max": 4, "over": "投射物再 +1（每 2 級，最多 +4），之後每級全傷害 +6%。"},
	"area": {"name": "結印之手", "icon": "Items/Food/Noodle.png", "desc": "攻擊範圍 +10%。", "max": 5, "over": "攻擊範圍再 +5%（最高 +120%）。"},
	"luck": {"name": "幸運御守", "icon": "Items/Food/Honey.png", "desc": "暴擊率 +5%、幸運 +10%。", "max": 5, "over": "暴擊率 +5%（最高 80%）、暴擊傷害 +10%。"},
	"shield": {"name": "不動護符", "icon": "Items/Other/Letter.png", "desc": "定時張開護盾，完全抵擋一次傷害（每級冷卻縮短，Lv3、Lv6 多存一層）。", "max": 5, "over": "護盾冷卻再縮短（最短 4 秒）。"},
	"guard": {"name": "金剛身", "icon": "Items/Treasure/SilverCup.png", "desc": "受到的傷害 -8%。", "max": 5, "over": "受到的傷害再 -4%（最多減 70%）。"},
	"leech": {"name": "噬魂勾玉", "icon": "Items/Potion/Hear.png", "desc": "每擊敗 1 隻妖怪回復 0.15 生命（每秒最多回 3＋等級）。", "max": 5, "over": "擊殺回復再 +0.1。"},
	"laststand": {"name": "九死一生", "icon": "Items/Potion/Medipack.png", "desc": "生命低於 30% 時爆發：無敵 2 秒、震飛周圍妖怪並回復生命（冷卻 60 秒，每級 -6 秒）。", "max": 5, "over": "回復量 +3%、無敵 +0.2 秒、冷卻再 -2 秒（最短 20 秒）。"},
}

# ---------------- 怪物 ----------------
# hp / spd / dmg 為基準，實際會隨時間成長。kind: chase / shooter / dasher / swarm
const ENEMIES := {
	"slime": {"name": "藍史萊姆", "sheet": "Actor/Monsters/Slime/Slime.png", "hp": 9.0, "spd": 32.0, "dmg": 6.0, "xp": 1, "kind": "chase"},
	"mushroom": {"name": "跳跳菇", "sheet": "Actor/Monsters/Mushroom/mushroom.png", "hp": 14.0, "spd": 36.0, "dmg": 7.0, "xp": 1, "kind": "chase"},
	"bamboo": {"name": "竹筍妖", "sheet": "Actor/Monsters/Bamboo/SpriteSheet.png", "hp": 22.0, "spd": 30.0, "dmg": 8.0, "xp": 2, "kind": "chase"},
	"butterfly": {"name": "妖蝶", "sheet": "Actor/Monsters/Butterfly/SpriteSheet.png", "hp": 8.0, "spd": 58.0, "dmg": 5.0, "xp": 1, "kind": "swarm"},
	"snake": {"name": "青蛇", "sheet": "Actor/Monsters/Snake/Snake.png", "hp": 18.0, "spd": 44.0, "dmg": 8.0, "xp": 2, "kind": "dasher"},
	"owl": {"name": "咒梟", "sheet": "Actor/Monsters/Owl/Owl.png", "hp": 20.0, "spd": 28.0, "dmg": 7.0, "xp": 3, "kind": "shooter"},
	"cyclope": {"name": "獨眼鬼", "sheet": "Actor/Monsters/Cyclope/SpriteSheet.png", "hp": 60.0, "spd": 30.0, "dmg": 12.0, "xp": 6, "kind": "chase"},
	"lizard": {"name": "沙蜥", "sheet": "Actor/Monsters/Lizard/Lizard.png", "hp": 12.0, "spd": 40.0, "dmg": 8.0, "xp": 1, "kind": "chase"},
	"mole": {"name": "鑽地鼴", "sheet": "Actor/Monsters/Mole/Mole.png", "hp": 20.0, "spd": 34.0, "dmg": 9.0, "xp": 2, "kind": "chase"},
	"spider": {"name": "赤蛛", "sheet": "Actor/Monsters/SpiderRed/SpriteSheet.png", "hp": 10.0, "spd": 62.0, "dmg": 7.0, "xp": 1, "kind": "swarm"},
	"beast": {"name": "岩獸", "sheet": "Actor/Monsters/Beast/Beast.png", "hp": 56.0, "spd": 28.0, "dmg": 13.0, "xp": 6, "kind": "chase"},
	"reptile": {"name": "毒龍蜥", "sheet": "Actor/Monsters/Reptile/Reptile.png", "hp": 26.0, "spd": 46.0, "dmg": 10.0, "xp": 3, "kind": "dasher"},
	"mollusc": {"name": "砂蝸牛", "sheet": "Actor/Monsters/Mollusc/Mollusc.png", "hp": 28.0, "spd": 22.0, "dmg": 9.0, "xp": 3, "kind": "shooter"},
	"spirit": {"name": "雪靈", "sheet": "Actor/Monsters/Spirit/SpriteSheet.png", "hp": 14.0, "spd": 42.0, "dmg": 9.0, "xp": 2, "kind": "chase"},
	"skull": {"name": "火骷髏", "sheet": "Actor/Monsters/Skull/SpriteSheet.png", "hp": 22.0, "spd": 48.0, "dmg": 10.0, "xp": 2, "kind": "swarm"},
	"eye": {"name": "千里眼", "sheet": "Actor/Monsters/Eye/Eye.png", "hp": 24.0, "spd": 30.0, "dmg": 9.0, "xp": 3, "kind": "shooter"},
	"lantern": {"name": "提燈鬼", "sheet": "Actor/Monsters/LanternRed/SpriteSheet.png", "hp": 18.0, "spd": 40.0, "dmg": 10.0, "xp": 2, "kind": "chase"},
	"kappa": {"name": "河童", "sheet": "Actor/Monsters/KappaGreen/SpriteSheet.png", "hp": 34.0, "spd": 40.0, "dmg": 11.0, "xp": 3, "kind": "dasher"},
	"octopus": {"name": "雪章魚", "sheet": "Actor/Monsters/Octopus/SpriteSheet.png", "hp": 60.0, "spd": 26.0, "dmg": 14.0, "xp": 6, "kind": "chase"},
	"flam": {"name": "鬼火", "sheet": "Actor/Monsters/Flam/SpriteSheet.png", "hp": 16.0, "spd": 54.0, "dmg": 11.0, "xp": 2, "kind": "swarm"},
	"skullblue": {"name": "冥骷髏", "sheet": "Actor/Monsters/SkullBlue/SpriteSheet.png", "hp": 26.0, "spd": 46.0, "dmg": 12.0, "xp": 3, "kind": "chase"},
	"dragon": {"name": "幼龍", "sheet": "Actor/Monsters/Dragon/SpriteSheet.png", "hp": 44.0, "spd": 36.0, "dmg": 13.0, "xp": 4, "kind": "shooter"},
	"cyclope2": {"name": "赤獨眼", "sheet": "Actor/Monsters/Cyclope2/SpriteSheet.png", "hp": 90.0, "spd": 32.0, "dmg": 16.0, "xp": 8, "kind": "chase"},
	"kappared": {"name": "赤河童", "sheet": "Actor/Monsters/KappaRed/SpriteSheet.png", "hp": 44.0, "spd": 44.0, "dmg": 14.0, "xp": 4, "kind": "dasher"},
	"goldracoon": {"name": "金色浣熊", "sheet": "Actor/Monsters/GoldRacoon/SpriteSheet.png", "hp": 260.0, "spd": 75.0, "dmg": 0.0, "xp": 30, "kind": "flee"},
}

# ---------------- 首領 ----------------
# fw/fh 為每幀大小；patterns 為攻擊模式。
const BOSSES := {
	"giantfrog": {"name": "大蝦蟆", "title": "沼澤之主", "idle": "Actor/Boss/GiantFrog/Idle40x40.png", "move": "Actor/Boss/GiantFrog/Jump.png",
		"fw": 40, "fh": 40, "face": "Actor/Boss/GiantFrog/Faceset.png", "hp": 900.0, "spd": 34.0, "dmg": 16.0,
		"patterns": ["jump", "burst", "summon"]},
	"giantracoon": {"name": "狸大將", "title": "竹林的霸主", "idle": "Actor/Boss/GiantRacoon/Idle.png", "move": "Actor/Boss/GiantRacoon/Jump.png",
		"fw": 60, "fh": 60, "face": "Actor/Boss/GiantRacoon/Faceset.png", "hp": 3200.0, "spd": 40.0, "dmg": 20.0,
		"patterns": ["charge", "jump", "burst", "summon"]},
	"giantflam": {"name": "炎魔", "title": "灼熱沙漠的火靈", "idle": "Actor/Boss/GiantFlam/Idle.png", "move": "Actor/Boss/GiantFlam/Idle.png",
		"fw": 50, "fh": 50, "face": "Actor/Boss/GiantFlam/Faceset.png", "hp": 1700.0, "spd": 38.0, "dmg": 18.0,
		"patterns": ["burst", "spiral", "summon"]},
	"bluesamurai": {"name": "蒼鎧武者", "title": "沙城的亡靈將軍", "idle": "Actor/Boss/GiantBlueSamurai/Idle.png", "move": "Actor/Boss/GiantBlueSamurai/Walk.png",
		"fw": 96, "fh": 48, "face": "Actor/Boss/GiantBlueSamurai/Faceset.png", "hp": 5200.0, "spd": 42.0, "dmg": 24.0,
		"patterns": ["charge", "slash", "burst", "summon"]},
	"giantspirit": {"name": "雪女之魂", "title": "冰封神社的怨靈", "idle": "Actor/Boss/GiantSpirit/Idle.png", "move": "Actor/Boss/GiantSpirit/Idle.png",
		"fw": 50, "fh": 50, "face": "Actor/Boss/GiantSpirit/Faceset.png", "hp": 2600.0, "spd": 40.0, "dmg": 20.0,
		"patterns": ["spiral", "burst", "teleport"]},
	"tengu": {"name": "大天狗", "title": "雪峰之王", "idle": "Actor/Boss/TenguRed/Idle.png", "move": "Actor/Boss/TenguRed/Walk.png",
		"fw": 82, "fh": 82, "face": "Actor/Boss/TenguRed/Faceset.png", "hp": 7600.0, "spd": 46.0, "dmg": 26.0,
		"patterns": ["teleport", "spiral", "charge", "burst", "summon"]},
	"demoncyclop": {"name": "赤鬼", "title": "鬼門的守衛", "idle": "Actor/Boss/DemonCyclop/Idle.png", "move": "Actor/Boss/DemonCyclop/Walk.png",
		"fw": 50, "fh": 50, "face": "Actor/Boss/DemonCyclop/Faceset.png", "hp": 4200.0, "spd": 40.0, "dmg": 24.0,
		"patterns": ["jump", "burst", "charge"]},
	"redsamurai": {"name": "鬼王・朱天", "title": "百鬼之首", "idle": "Actor/Boss/GiantRedSamurai/Idle.png", "move": "Actor/Boss/GiantRedSamurai/Walk.png",
		"fw": 96, "fh": 48, "face": "Actor/Boss/GiantRedSamurai/Faceset.png", "hp": 13000.0, "spd": 48.0, "dmg": 30.0,
		"patterns": ["charge", "slash", "spiral", "summon", "burst", "teleport"]},
	"giantfrog2": {"name": "毒沼大蝦蟆", "title": "腐沼之主", "idle": "Actor/Boss/GiantFrog2/Idle.png", "move": "Actor/Boss/GiantFrog2/Jump.png",
		"fw": 40, "fh": 40, "face": "Actor/Boss/GiantFrog2/Faceset.png", "hp": 2400.0, "spd": 38.0, "dmg": 22.0,
		"patterns": ["jump", "nova", "burst", "summon", "jump"]},
	"demoncyclop2": {"name": "青鬼", "title": "鐵門的看守", "idle": "Actor/Boss/DemonCyclop2/Idle.png", "move": "Actor/Boss/DemonCyclop2/Walk.png",
		"fw": 50, "fh": 50, "face": "Actor/Boss/DemonCyclop2/Faceset.png", "hp": 4800.0, "spd": 44.0, "dmg": 26.0,
		"patterns": ["charge", "jump", "nova", "charge", "burst"]},
	"racoongold": {"name": "金狸大明神", "title": "黃金的化身", "idle": "Actor/Boss/GiantRacoonGold/Idle.png", "move": "Actor/Boss/GiantRacoonGold/Jump.png",
		"fw": 60, "fh": 60, "face": "Actor/Boss/GiantRacoonGold/Faceset.png", "hp": 6400.0, "spd": 46.0, "dmg": 26.0,
		"patterns": ["charge", "spiral", "jump", "nova", "summon", "teleport"]},
	"tengublue": {"name": "蒼天狗", "title": "天頂的支配者", "idle": "Actor/Boss/TenguBlue/Walk.png", "move": "Actor/Boss/TenguBlue/Walk.png",
		"fw": 82, "fh": 82, "face": "Actor/Boss/TenguBlue/Faceset.png", "hp": 9000.0, "spd": 50.0, "dmg": 30.0,
		"patterns": ["teleport", "nova", "spiral", "charge", "slash", "burst"]},
}

# ---------------- 關卡 ----------------
# 每關第一次進入時的劇情（頭像為 "@" 表示目前選用的角色）
const STORY := {
	1: [["Actor/Characters/Master/Faceset.png", "老師父", "百鬼夜行的傳說成真了……今夜起，妖怪將一連四夜湧入人間。"],
		["Actor/Characters/Master/Faceset.png", "老師父", "撐過八分鐘，擊倒統領這片竹林的首領，就能守住村子。"],
		["Actor/Characters/Master/Faceset.png", "老師父", "記住：被打倒的妖怪偶爾會留下藍色的「妖魂」。撿起來，牠就會成為你的夥伴。"],
		["Actor/Characters/Master/Faceset.png", "老師父", "三隻同種的夥伴會合體成大妖。按 R 號令整支百鬼夜行一起衝鋒！"],
		["@", "", "交給我吧！師父，我會活著回來的！"]],
	2: [["Actor/Characters/Master/Faceset.png", "老師父", "黃沙古城的封印也鬆動了。小心，那裡的亡靈武者劍法凌厲。"],
		["@", "", "沙子好燙……不過再多的敵人，我也不會退！"]],
	3: [["Actor/Characters/Master/Faceset.png", "老師父", "雪見神社的天狗，會呼風喚雪。寒氣會拖慢你的腳步。"],
		["@", "", "記得收集神社裡的祈願石像，聽說能得到祝福。"]],
	4: [["Actor/Characters/Master/Faceset.png", "老師父", "這就是鬼之城……百鬼夜行的源頭。九卷祕卷指引了你來到這裡。"],
		["Actor/Characters/Master/Faceset.png", "老師父", "城主赤鬼武者就在深處。去吧，結束這場長夜！"],
		["@", "", "四夜的戰鬥，就為了這一刻。上吧！"]],
	5: [["Actor/Characters/Master/Faceset.png", "老師父", "無限城……傳說中沒有盡頭的妖之城。每往上一層，妖怪就更多、更強。"],
		["Actor/Characters/Master/Faceset.png", "老師父", "每 3 層有首領鎮守，每 5 層會有兩隻首領同時出現。能爬到第幾層，就看你的本事了。"],
		["@", "", "沒有盡頭也無所謂，我會一直爬上去！"]],
}

const STAGES := {
	1: {"name": "竹林之丘", "sub": "第一夜", "floor": "grass", "music": "fight", "boss_music": "tension",
		"enemies": [["slime", 0], ["mushroom", 30], ["butterfly", 75], ["bamboo", 120], ["snake", 180], ["owl", 240], ["cyclope", 330]],
		"elite": ["bamboo", "cyclope"], "midboss": "giantfrog", "boss": "giantracoon", "hp_mul": 1.0,
		"desc": "微風吹過竹林，迷途的小妖怪們正成群結隊地出沒。", "unlock": ""},
	2: {"name": "黃沙古城", "sub": "第二夜", "floor": "sand", "music": "ruins", "boss_music": "tension",
		"enemies": [["lizard", 0], ["spider", 40], ["mole", 90], ["mollusc", 150], ["reptile", 210], ["beast", 300]],
		"elite": ["mole", "beast"], "midboss": "giantflam", "boss": "bluesamurai", "hp_mul": 1.25,
		"desc": "被風沙掩埋的古城中，亡靈武者正在甦醒。", "unlock": "clear_1"},
	3: {"name": "雪見神社", "sub": "第三夜", "floor": "snow", "music": "mystical", "boss_music": "tension",
		"enemies": [["spirit", 0], ["lantern", 35], ["skull", 90], ["eye", 150], ["kappa", 210], ["octopus", 300]],
		"elite": ["kappa", "octopus"], "midboss": "giantspirit", "boss": "tengu", "hp_mul": 1.5,
		"desc": "大雪覆蓋的山頂神社，天狗的笑聲在風中迴盪。", "unlock": "clear_2"},
	4: {"name": "鬼之城", "sub": "隱藏・百鬼之夜", "floor": "dungeon", "music": "dark_castle", "boss_music": "final_area",
		"enemies": [["flam", 0], ["skullblue", 30], ["kappared", 80], ["dragon", 140], ["cyclope2", 220], ["skull", 260]],
		"elite": ["cyclope2", "dragon"], "midboss": "demoncyclop", "boss": "redsamurai", "hp_mul": 1.8,
		"desc": "鬼門的盡頭。百鬼之首正在等待挑戰者。", "unlock": "clear_3"},
	5: {"name": "無限城", "sub": "無盡之塔", "floor": "dungeon", "music": "dark_castle", "boss_music": "final_area",
		"enemies": [["slime", 0], ["butterfly", 15], ["lizard", 30], ["spirit", 50], ["flam", 70], ["skull", 90], ["spider", 110], ["kappa", 130], ["skullblue", 150],
			["reptile", 150], ["dragon", 180], ["kappared", 210], ["beast", 240], ["octopus", 270], ["cyclope2", 300]],
		"elite": ["kappared", "cyclope2"], "midboss": "giantfrog2", "boss": "demoncyclop2", "hp_mul": 1.0,
		"desc": "沒有盡頭的妖之城。每 90 秒上一層，妖怪無限變多變強。", "unlock": ""},
}
const FLOOR_TIME := 90.0     # 無限城每層秒數
const INFINITE_BOSSES := ["giantfrog2", "demoncyclop2", "racoongold", "tengublue", "giantracoon", "bluesamurai", "tengu", "redsamurai",
	"giantfrog", "giantflam", "giantspirit", "demoncyclop"]
const STAGE_TIME := 480.0   # 8 分鐘後首領登場
const MIDBOSS_TIME := 240.0
const MIDBOSS2_TIME := 360.0   # v1.4：第二隻中頭目

# ---------------- 商店 ----------------
const SHOP := {
	"hp": {"name": "強健體魄", "desc": "生命上限 +10%", "max": 5, "icon": "Items/Potion/LifePot.png"},
	"might": {"name": "修行", "desc": "全傷害 +5%", "max": 5, "icon": "Items/Food/Beaf.png"},
	"armor": {"name": "鎖帷子", "desc": "護甲 +1", "max": 3, "icon": "Items/Food/Nut2.png"},
	"speed": {"name": "輕功", "desc": "移動速度 +5%", "max": 3, "icon": "Items/Food/TeaLeaf.png"},
	"magnet": {"name": "靈視", "desc": "拾取範圍 +15%", "max": 3, "icon": "Items/Food/FortuneCookie.png"},
	"xp": {"name": "悟性", "desc": "經驗值 +6%", "max": 5, "icon": "Items/Scroll/ScrollEmpty.png"},
	"gold": {"name": "招財", "desc": "金幣 +10%", "max": 5, "icon": "Items/Treasure/GoldCoin.png"},
	"cooldown": {"name": "精神統一", "desc": "冷卻 -3%", "max": 4, "icon": "Items/Scroll/ScrollThunder.png"},
	"parade": {"name": "百鬼之主", "desc": "百鬼夜行隊伍上限 +2", "max": 2, "icon": "Items/Scroll/ScrollEmpty.png"},
	"revive": {"name": "替身術", "desc": "死亡時復活一次（每級 +1 次）", "max": 2, "icon": "Items/Other/Stamp.png"},
	"reroll": {"name": "占卜", "desc": "升級時可重抽選項 +1 次", "max": 3, "icon": "Items/Food/FortuneCookie.png"},
}
const SHOP_COST := [120, 260, 480, 800, 1200]
const SHOP_SOFT_CAP := {"cooldown": 12, "speed": 10, "parade": 8}   # 效果上限（等級可以繼續買，但數值不再增加）


## 商店價格：前 5 級照表，之後每級 +600，等級沒有上限。
func shop_cost(lv: int) -> int:
	if lv < SHOP_COST.size():
		return SHOP_COST[lv]
	return 1200 + (lv - 4) * 600

# ---------------- 成就 ----------------
const ACHIEVEMENTS := {
	"first_blood": {"name": "初次出陣", "desc": "完成第一局遊戲。"},
	"kill_1000": {"name": "千斬", "desc": "單局擊敗 1000 隻妖怪。"},
	"evolve": {"name": "奧義開眼", "desc": "第一次進化武器。"},
	"clear_1": {"name": "竹林的守護者", "desc": "通關「竹林之丘」。"},
	"clear_2": {"name": "沙城解放", "desc": "通關「黃沙古城」。"},
	"clear_3": {"name": "雪峰征服者", "desc": "通關「雪見神社」。"},
	"clear_4": {"name": "百鬼斬", "desc": "擊敗百鬼之首，通關隱藏關卡。"},
	"gold_racoon": {"name": "幸運的追獵者", "desc": "擊敗稀有的金色浣熊。"},
	"level_30": {"name": "登峰造極", "desc": "單局達到 30 級。"},
	"scroll_all": {"name": "秘卷收藏家", "desc": "收集全部 9 卷秘卷。"},
	"lucky_cat": {"name": "招財貓", "desc": "在標題畫面發現招財貓的秘密。"},
	"no_hit_boss": {"name": "完美閃避", "desc": "不受傷擊敗任一關卡首領。"},
	"combo_100": {"name": "百人斬", "desc": "單局達成 100 連斬。"},
	"combo_500": {"name": "修羅之舞", "desc": "單局達成 500 連斬。"},
	"endless_15": {"name": "長夜不盡", "desc": "在無盡模式中存活 15 分鐘。"},
	"hard_clear": {"name": "修羅之道", "desc": "以修羅難度通關任一關卡。"},
	"all_chars": {"name": "八方忍眾", "desc": "解鎖最初的 8 名角色。"},
	"parade_full": {"name": "百鬼夜行", "desc": "一局中讓百鬼夜行隊伍排滿。"},
	"fusion": {"name": "大妖合體", "desc": "讓三隻同種夥伴合體成大妖。"},
	"infinite_5": {"name": "登城", "desc": "到達無限城第 5 層。"},
	"infinite_10": {"name": "十層之壁", "desc": "到達無限城第 10 層。"},
	"infinite_20": {"name": "天守閣", "desc": "到達無限城第 20 層。"},
	"weapon_10": {"name": "超越極限", "desc": "任一武器達到 Lv 10。"},
	"last_stand": {"name": "九死一生", "desc": "在九死一生的爆發中活下來。"},
	"rage_first": {"name": "鬼神降臨", "desc": "集滿殺氣，第一次進入鬼神化。"},
	"all_chars_14": {"name": "十四忍眾", "desc": "解鎖全部 14 名角色。"},
	"multi_100": {"name": "一瞬百斬", "desc": "1 秒內擊敗 100 隻妖怪。"},
}


func tex(path: String) -> Texture2D:
	return load(NA + path) as Texture2D
