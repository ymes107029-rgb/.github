extends Node
## 靜態遊戲資料：植物（防禦塔）、害蟲（敵人）、季節、關卡與天賦。

const TILE := 64
const COLS := 17
const ROWS := 10
const MAP_ORIGIN := Vector2(0, 80)

const SEASON_SPRING := 0
const SEASON_SUMMER := 1
const SEASON_AUTUMN := 2
const SEASON_WINTER := 3

const SEASONS := [
	{"name": "春", "full": "春日", "desc": "植物成長加倍，每次擊倒多得 1 花蜜。", "color": Color("8fd16a")},
	{"name": "夏", "full": "盛夏", "desc": "害蟲移動加快 15%，辣椒火炬威力 +50%。", "color": Color("f2b33d")},
	{"name": "秋", "full": "金秋", "desc": "擊倒獎勵 +50%，蘑菇炮威力 +40%。", "color": Color("e07a3a")},
	{"name": "冬", "full": "寒冬", "desc": "池塘結冰變成通道！害蟲減速 15%，霜鈴花威力加倍。", "color": Color("9cc9e8")},
]

# kind: wall / shot / pulse / slow / flame / bee / mortar / trap / beam
const TOWERS := {
	"hedge": {"name": "刺籬", "cost": 10, "kind": "wall", "range": 0.0, "rate": 0.0, "dmg": 0.0,
		"air": false, "ground": false, "color": Color("5c8a3a"),
		"desc": "便宜的圍籬，不會攻擊，但能擋路。用它把害蟲引進你設計的迷宮！"},
	"pine": {"name": "松果投手", "cost": 40, "kind": "shot", "range": 150.0, "rate": 1.25, "dmg": 10.0,
		"air": true, "ground": true, "color": Color("a0673a"),
		"desc": "投擲松果攻擊單一目標，可打地面與空中，萬用的基本植物。"},
	"cactus": {"name": "仙人掌", "cost": 55, "kind": "pulse", "range": 92.0, "rate": 0.8, "dmg": 14.0,
		"air": false, "ground": true, "color": Color("4fae6a"),
		"desc": "向四周射出尖刺，傷害範圍內所有地面害蟲。放在迷宮轉角最有效。"},
	"frost": {"name": "霜鈴花", "cost": 50, "kind": "slow", "range": 110.0, "rate": 1.0, "dmg": 2.0,
		"air": true, "ground": true, "color": Color("7ec8f0"), "boost": SEASON_WINTER,
		"desc": "搖響冰鈴，使範圍內害蟲減速 40%。冬季效果加倍。"},
	"chili": {"name": "辣椒火炬", "cost": 80, "kind": "flame", "range": 105.0, "rate": 4.0, "dmg": 3.0,
		"air": false, "ground": true, "color": Color("e5483b"), "boost": SEASON_SUMMER,
		"desc": "噴出火焰並使害蟲燃燒。夏季威力 +50%。"},
	"bee": {"name": "蜜蜂花", "cost": 90, "kind": "bee", "range": 170.0, "rate": 0.5, "dmg": 6.0,
		"air": true, "ground": true, "color": Color("f5c842"), "boost": SEASON_SPRING,
		"desc": "孕育小蜜蜂追擊害蟲；相鄰的其他植物攻速 +15%（授粉加成）。春季蜜蜂數 +2。"},
	"mushroom": {"name": "蘑菇炮", "cost": 100, "kind": "mortar", "range": 270.0, "rate": 0.45, "dmg": 32.0,
		"air": false, "ground": true, "color": Color("c94f6d"), "boost": SEASON_AUTUMN,
		"desc": "遠距離拋射孢子彈，造成範圍傷害。太近的目標打不到。秋季威力 +40%。"},
	"flytrap": {"name": "捕蠅草", "cost": 120, "kind": "trap", "range": 82.0, "rate": 0.125, "dmg": 160.0,
		"air": false, "ground": true, "color": Color("6dbb3c"),
		"desc": "一口吞下非頭目害蟲（對頭目造成大量傷害），被吞的害蟲獎勵加倍。冷卻 8 秒。"},
	"moon": {"name": "月光曇花", "cost": 150, "kind": "beam", "range": 230.0, "rate": 0.7, "dmg": 26.0,
		"air": true, "ground": true, "color": Color("e8e4ff"), "secret": true,
		"desc": "傳說中的植物。射出貫穿月光，可擊中空中與地底的害蟲。"},
}

const TOWER_ORDER := ["hedge", "pine", "cactus", "frost", "chili", "bee", "mushroom", "flytrap", "moon"]
const UPGRADE_COST_MULT := [0.0, 0.8, 1.3]   # 升到 Lv2、Lv3 的費用倍率（相對建造費）
const LEVEL_DMG_MULT := [1.0, 1.65, 2.6]
const LEVEL_RANGE_MULT := [1.0, 1.1, 1.22]

const ENEMIES := {
	"aphid": {"name": "蚜蟲", "hp": 18.0, "speed": 62.0, "armor": 0.0, "reward": 3, "damage": 1,
		"color": Color("8bc34a"), "size": 11.0, "desc": "成群結隊的小害蟲。弱小，但數量很多。"},
	"ant": {"name": "行軍蟻", "hp": 11.0, "speed": 88.0, "armor": 0.0, "reward": 2, "damage": 1,
		"color": Color("6b3a2a"), "size": 9.0, "desc": "速度飛快的螞蟻大隊，常常一次湧來幾十隻。"},
	"snail": {"name": "蝸牛", "hp": 75.0, "speed": 30.0, "armor": 3.0, "reward": 7, "damage": 2,
		"color": Color("d9a066"), "size": 15.0, "desc": "背著硬殼，每次受到的傷害減少 3 點。慢吞吞但很耐打。"},
	"beetle": {"name": "獨角仙", "hp": 150.0, "speed": 40.0, "armor": 6.0, "reward": 12, "damage": 3,
		"color": Color("3d2b5c"), "size": 17.0, "desc": "厚重甲殼減少 6 點傷害。用高傷害的植物對付牠。"},
	"moth": {"name": "夜蛾", "hp": 30.0, "speed": 55.0, "armor": 0.0, "reward": 6, "damage": 1,
		"color": Color("b49ad6"), "size": 13.0, "flying": true,
		"desc": "會飛！無視迷宮直線飛向稻草人。只有能打空中的植物才攻擊得到。"},
	"mole": {"name": "鼴鼠", "hp": 95.0, "speed": 44.0, "armor": 1.0, "reward": 10, "damage": 2,
		"color": Color("7a6a5c"), "size": 15.0, "burrow": true,
		"desc": "大部分時間躲在地底，只有探出頭時才能被攻擊（月光例外）。"},
	"caterpillar": {"name": "毛毛蟲", "hp": 55.0, "speed": 38.0, "armor": 0.0, "reward": 6, "damage": 2,
		"color": Color("9ccc3c"), "size": 14.0, "split": "butterfly",
		"desc": "被打倒後會破繭成為兩隻蝴蝶，從空中繼續前進！"},
	"butterfly": {"name": "粉蝶", "hp": 14.0, "speed": 70.0, "armor": 0.0, "reward": 2, "damage": 1,
		"color": Color("f7a8c4"), "size": 10.0, "flying": true, "desc": "毛毛蟲破繭而出的蝴蝶，輕盈又快速。"},
	"locust_king": {"name": "蝗蟲王", "hp": 2400.0, "speed": 24.0, "armor": 5.0, "reward": 250, "damage": 15,
		"color": Color("8a7a2a"), "size": 30.0, "boss": true, "summon": "ant",
		"desc": "蝗災的元凶。每隔幾秒召喚行軍蟻，碰到稻草人會造成巨大損傷。"},
	"moth_queen": {"name": "月蝕蛾后", "hp": 3200.0, "speed": 22.0, "armor": 4.0, "reward": 300, "damage": 15,
		"color": Color("4a3a7a"), "size": 32.0, "boss": true, "flying": true, "summon": "moth",
		"desc": "隱藏在月夜中的女王，會不斷召喚夜蛾。"},
}

const ENEMY_ORDER := ["aphid", "ant", "snail", "moth", "caterpillar", "butterfly", "beetle", "mole", "locust_king", "moth_queen"]

# 地圖符號： . 草地  # 岩石  T 樹  ~ 池塘(冬季結冰可走)  = 橋/泥土路(可走不可種)
#           S 出生點  B 稻草人  F 花叢(可種)  ? 會發光的石頭(隱藏)
const LEVELS := [
	{
		"name": "春芽小徑", "desc": "在溫暖的春天學會基本的守園方法。",
		"nectar": 130, "lives": 20, "start_season": SEASON_SPRING, "season_len": 2, "hp_mult": 1.0,
		"plants": ["hedge", "pine", "cactus"], "tutorial": true,
		"map": [
			".................",
			"..T..........#...",
			".................",
			".....##..........",
			"S...............B",
			".......#.........",
			"..........~~.....",
			"...T......~~.....",
			".................",
			".....F.......T...",
		],
		"waves": [
			"aphid*6@1.3",
			"aphid*10@0.9",
			"ant*12@0.55",
			"aphid*10@0.8,ant*8@0.5~5",
			"aphid*16@0.6",
			"ant*20@0.38,aphid*10@0.8~3",
		],
	},
	{
		"name": "溪畔菜園", "desc": "小溪穿過菜園。冬天到來時，溪面會結冰……",
		"nectar": 150, "lives": 20, "start_season": SEASON_SPRING, "season_len": 2, "hp_mult": 1.1,
		"plants": ["hedge", "pine", "cactus", "frost"],
		"map": [
			"......~~.........",
			"..S...~~....T....",
			"......~~.........",
			"..........#......",
			"......==.........",
			"......~~.......B.",
			"...#..~~.........",
			"......~~...?#....",
			"......==.........",
			"......~~....T....",
		],
		"waves": [
			"aphid*10@0.9",
			"snail*4@2.0,aphid*6@1~4",
			"moth*6@1.2",
			"ant*16@0.4,snail*3@2~3",
			"aphid*14@0.6,moth*6@1~4",
			"snail*8@1.4",
			"ant*24@0.3,moth*8@0.9~2",
			"snail*6@1.2,aphid*16@0.5~2,moth*8@1~6",
		],
	},
	{
		"name": "向陽坡", "desc": "兩路害蟲同時進攻，善用迷宮讓牠們會合。",
		"nectar": 230, "lives": 20, "start_season": SEASON_SUMMER, "season_len": 2, "hp_mult": 1.1,
		"plants": ["hedge", "pine", "cactus", "frost", "chili", "bee"],
		"map": [
			"S......#.........",
			"..........T......",
			"...##............",
			".........#.......",
			"..............#.B",
			"......F..........",
			"...##.....#......",
			"............T....",
			"..T..............",
			"S.......#........",
		],
		"waves": [
			"aphid*10@0.9",
			"caterpillar*5@1.8",
			"beetle*3@2.5,ant*12@0.4~2",
			"moth*10@0.8",
			"caterpillar*8@1.2,aphid*10@0.6~3",
			"beetle*6@1.8",
			"snail*8@1,moth*10@0.8~4",
			"ant*30@0.25",
			"caterpillar*10@1,beetle*5@2~5",
			"beetle*8@1.4,moth*12@0.6~3,ant*20@0.3~8",
		],
	},
	{
		"name": "蘑菇林", "desc": "林間落葉沙沙作響，地底似乎有東西在挖洞。",
		"nectar": 250, "lives": 20, "start_season": SEASON_AUTUMN, "season_len": 3, "hp_mult": 1.2,
		"plants": ["hedge", "pine", "cactus", "frost", "chili", "bee", "mushroom"],
		"map": [
			"TT.......TT......",
			"T.........T...?#.",
			"S.....T..........",
			"T....TT.....T....",
			"...........TT....",
			"....T...........B",
			"T...TT.....T.....",
			"S..........TT....",
			"T.....T.........T",
			"TT.........T...TT",
		],
		"waves": [
			"mole*4@2",
			"aphid*14@0.5,mole*3@2~5",
			"snail*8@1.2",
			"moth*12@0.7,mole*4@1.5~3",
			"caterpillar*10@1",
			"beetle*6@1.6,mole*6@1.2~4",
			"ant*30@0.25,moth*10@0.8~3",
			"mole*12@0.9",
			"beetle*10@1.2,caterpillar*8@1~4",
			"mole*10@1,beetle*8@1.3~3,moth*14@0.6~6",
		],
	},
	{
		"name": "結霜池塘", "desc": "大池塘在冬天結冰，空中的夜蛾也越來越多。",
		"nectar": 270, "lives": 20, "start_season": SEASON_WINTER, "season_len": 3, "hp_mult": 1.2,
		"plants": ["hedge", "pine", "cactus", "frost", "chili", "bee", "mushroom", "flytrap"],
		"map": [
			"S................",
			"...........#.....",
			"....~~~~~~~......",
			"...~~~~~~~~~.....",
			"...~~~~~~~~~....B",
			"...~~~~~~~~~.....",
			"....~~~~~~~......",
			".#...........?#..",
			".................",
			"S........T.......",
		],
		"waves": [
			"moth*8@1.0",
			"aphid*14@0.55,snail*4@1.5~4",
			"caterpillar*10@0.9",
			"beetle*6@1.5,moth*10@0.7~3",
			"mole*8@1.1,ant*20@0.3~2",
			"moth*20@0.5",
			"snail*12@0.9",
			"caterpillar*14@0.8,mole*6@1.2~4",
			"beetle*10@1.1,ant*24@0.3~3",
			"moth*24@0.4,beetle*6@1.5~4",
			"caterpillar*12@0.7,mole*10@0.9~2",
			"beetle*12@1,moth*20@0.5~3,ant*30@0.2~8",
		],
	},
	{
		"name": "蝗災麥田", "desc": "金色麥田的盡頭，蝗蟲王正率領大軍而來。",
		"nectar": 320, "lives": 20, "start_season": SEASON_SUMMER, "season_len": 3, "hp_mult": 1.3,
		"plants": ["hedge", "pine", "cactus", "frost", "chili", "bee", "mushroom", "flytrap"],
		"map": [
			"S........#.......",
			"....F............",
			"..........~~.....",
			"..#.......~~.....",
			"S...............B",
			".........#.......",
			"....##...........",
			"............F....",
			"..T.....~~.......",
			"S.......~~.......",
		],
		"waves": [
			"aphid*20@0.4",
			"snail*8@1.2,moth*8@1~3",
			"caterpillar*12@0.9",
			"beetle*8@1.3",
			"mole*10@1,ant*24@0.3~3",
			"moth*24@0.45,caterpillar*8@1~4",
			"beetle*12@1",
			"snail*14@0.8,mole*8@1~3",
			"caterpillar*16@0.6,moth*16@0.6~4",
			"beetle*14@0.9,ant*40@0.2~5",
			"mole*14@0.8,beetle*10@1~4,moth*20@0.5~6",
			"locust_king*1@1,ant*20@0.7~3,moth*12@1~8,beetle*6@2~12",
		],
	},
	{
		"name": "月下花園", "desc": "只有找到三顆幽光種子的人才能來到這裡。月夜裡，一切都不一樣了。",
		"nectar": 380, "lives": 20, "start_season": SEASON_WINTER, "season_len": 3, "hp_mult": 1.4,
		"plants": ["hedge", "pine", "cactus", "frost", "chili", "bee", "mushroom", "flytrap", "moon"],
		"secret": true, "night": true,
		"map": [
			"......T.T........",
			"S................",
			"......~~~~.......",
			"..F..~~~~~~......",
			"S....~~~~~~.....B",
			".....~~~~~~......",
			"......~~~~....F..",
			"S................",
			"..T.........#....",
			"......T.T........",
		],
		"waves": [
			"moth*10@0.9",
			"mole*10@0.9,aphid*20@0.4~2",
			"caterpillar*14@0.7",
			"beetle*12@1,moth*14@0.6~3",
			"butterfly*30@0.25,snail*10@1~2",
			"mole*16@0.7",
			"beetle*16@0.8,caterpillar*10@0.9~4",
			"moth*36@0.3,ant*30@0.25~2",
			"mole*12@0.8,beetle*14@0.9~3,moth*20@0.5~6",
			"moth_queen*1@1,moth*24@0.8~3,mole*10@1.2~8",
		],
	},
]

const TALENTS := {
	"soil": {"name": "肥沃土壤", "desc": "每關初始花蜜 +25。", "max": 3},
	"scarecrow": {"name": "堅固稻草人", "desc": "稻草人生命 +3。", "max": 3},
	"harvest": {"name": "豐收祝福", "desc": "擊倒害蟲的花蜜獎勵 +10%。", "max": 3},
	"roots": {"name": "根系強化", "desc": "所有植物傷害 +6%。", "max": 3},
	"watering": {"name": "靈巧水壺", "desc": "「澆水」技能冷卻 -15%。", "max": 3},
	"gardener": {"name": "老練園丁", "desc": "移除植物時多退還 10% 花蜜。", "max": 3},
}
const TALENT_ORDER := ["soil", "scarecrow", "harvest", "roots", "watering", "gardener"]

const SECRET_SEED_LEVELS := [1, 3, 4]   # 第 2、4、5 關藏有幽光種子（索引從 0 起）


func parse_wave(text: String) -> Array:
	## 解析波次字串，例如 "aphid*8@0.8,ant*10@0.4~3"
	## 回傳 [{type, count, interval, delay}]
	var groups: Array = []
	for part in text.split(",", false):
		var p := part.strip_edges()
		var delay := 0.0
		if p.contains("~"):
			var dsplit := p.split("~")
			p = dsplit[0]
			delay = float(dsplit[1])
		var interval := 1.0
		if p.contains("@"):
			var isplit := p.split("@")
			p = isplit[0]
			interval = float(isplit[1])
		var count := 1
		if p.contains("*"):
			var csplit := p.split("*")
			p = csplit[0]
			count = int(csplit[1])
		groups.append({"type": p, "count": count, "interval": interval, "delay": delay})
	return groups


func season_for_wave(level_index: int, wave_index: int) -> int:
	var lv: Dictionary = LEVELS[level_index]
	return (int(lv.start_season) + int(wave_index / int(lv.season_len))) % 4


func upgrade_cost(tower_id: String, current_level: int) -> int:
	## current_level 為 1 或 2，回傳升到下一級的花費；已滿級回傳 -1
	if current_level >= 3 or tower_id == "hedge":
		return -1
	return int(round(TOWERS[tower_id].cost * UPGRADE_COST_MULT[current_level]))
