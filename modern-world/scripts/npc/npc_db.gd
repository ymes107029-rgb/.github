class_name NpcDB
extends RefCounted
## NPC 資料：名稱、位置、外觀、任務與閒聊。

const NPCS := {
	"mayor": {"name": "陳市長", "pos": Vector2(-9, 41), "style": {"shirt": Color("#2f3b52"), "pants": Color("#23262e"), "hair": Color("#8a8a8a"), "hair_style": 0, "skin": Color("#e0ac84")},
		"quests": ["q_welcome", "q_explorer"], "chat": ["MODERN WORLD 是一座兼具城市、森林、海岸與山野的島嶼，慢慢探索吧。", "市政府歡迎每一位旅人。"]},
	"florist": {"name": "林小姐", "pos": Vector2(22, 8), "style": {"shirt": Color("#d9748f"), "pants": Color("#4a4a58"), "hair": Color("#6b4423"), "hair_style": 1, "female": true},
		"quests": ["q_flowers"], "chat": ["花朵是最好的禮物。", "鄉村的向日葵開得最漂亮喔。"]},
	"postman": {"name": "郵差阿明", "pos": Vector2(-20, 12), "style": {"shirt": Color("#3a7a4a"), "pants": Color("#2a3a2e"), "hair": Color("#1a1a1a"), "hair_style": 0},
		"quests": [], "chat": ["我負責城市與各村落的信件。", "最近鄉村那邊的信越來越多了。"]},
	"curator": {"name": "周館長", "pos": Vector2(6, -24), "style": {"shirt": Color("#7a5a3a"), "pants": Color("#3a3a3a"), "hair": Color("#dddddd"), "hair_style": 0, "skin": Color("#f1c9a5")},
		"quests": ["q_collector"], "chat": ["每一件收藏品都有它的故事。", "你可以在背包裡查看收藏圖鑑。"]},
	"architect": {"name": "老張建築師", "pos": Vector2(-14, -20), "style": {"shirt": Color("#e8e4d8"), "pants": Color("#4a4034"), "hair": Color("#2a1b12"), "hair_style": 2},
		"quests": ["q_build"], "chat": ["按 B 進入建造模式，用 R 旋轉、左鍵放置、右鍵拆除。", "好的基地要選平坦的地方。"]},
	"pharmacist": {"name": "藥師小安", "pos": Vector2(30, -8), "style": {"shirt": Color("#f2f2f2"), "pants": Color("#3a5a7a"), "hair": Color("#a63a22"), "hair_style": 1, "female": true},
		"quests": ["q_medicine"], "chat": ["多帶些草藥在身上總是好的。", "山上氣候變化很快，要注意保暖。"]},
	"mechanic": {"name": "技師阿鐵", "pos": Vector2(-30, -6), "style": {"shirt": Color("#c9732b"), "pants": Color("#2f3a4a"), "hair": Color("#1a1a1a"), "hair_style": 2},
		"quests": ["q_toolbox"], "chat": ["汽車開起來不順就是我的工作。", "越野車最適合走山路。"]},
	"elder": {"name": "王村長", "pos": Vector2(-6, 476), "style": {"shirt": Color("#8a6a4a"), "pants": Color("#4a4034"), "hair": Color("#dddddd"), "hair_style": 0, "skin": Color("#c68863")},
		"quests": ["q_letter"], "chat": ["我們村子雖小，但四季都很美。", "風車是祖先留下的寶物。"]},
	"farmer": {"name": "農夫阿土", "pos": Vector2(62, 500), "style": {"shirt": Color("#7a9a4a"), "pants": Color("#4a4a58"), "hair": Color("#6b4423"), "hair_style": 0, "skin": Color("#c68863")},
		"quests": ["q_wheat"], "chat": ["今年的麥子長得特別好。", "田裡有時候也會出現兔子。"]},
	"girl": {"name": "小美", "pos": Vector2(-22, 470), "style": {"shirt": Color("#f0a0c0"), "pants": Color("#4a6a9a"), "hair": Color("#2a1b12"), "hair_style": 1, "female": true, "scale": 0.82},
		"quests": ["q_cat"], "chat": ["我的小橘到底跑去哪了…"]},
	"fisher": {"name": "漁夫老海", "pos": Vector2(446, -6), "style": {"shirt": Color("#3a6a8a"), "pants": Color("#4a4a3a"), "hair": Color("#8a8a8a"), "hair_style": 0, "skin": Color("#a87050")},
		"quests": ["q_fish", "q_lighthouse"], "chat": ["海邊的風最舒服了。", "碼頭上的船可以開去外島。"]},
	"ranger": {"name": "林務員阿森", "pos": Vector2(-422, -28), "style": {"shirt": Color("#4a6a3a"), "pants": Color("#3a3a2a"), "hair": Color("#2a1b12"), "hair_style": 2},
		"quests": ["q_wood"], "chat": ["森林需要保護，也需要適度的砍伐。", "夜晚的森林請帶手電筒。"]},
	"forager": {"name": "採集者小雨", "pos": Vector2(-452, 68), "style": {"shirt": Color("#c9a64a"), "pants": Color("#3a4a3a"), "hair": Color("#c9a45a"), "hair_style": 1, "female": true},
		"quests": ["q_mushroom"], "chat": ["紅色的蘑菇很漂亮，不過我只挑能吃的。", "湖邊的蘆葦裡有很多小魚。"]},
	"hiker": {"name": "登山客阿峰", "pos": Vector2(26, -436), "style": {"shirt": Color("#d9352b"), "pants": Color("#2f3a4a"), "hair": Color("#1a1a1a"), "hair_style": 0},
		"quests": ["q_summit"], "chat": ["山頂的風景值得每一步。", "雪線以上要小心，路很滑。"]},
	"hunter": {"name": "獵人老鷹", "pos": Vector2(46, -401), "style": {"shirt": Color("#6a5a3a"), "pants": Color("#3a3a2a"), "hair": Color("#6b4423"), "hair_style": 2, "skin": Color("#a87050")},
		"quests": [], "chat": ["山裡的鹿很機靈，要保持距離觀察。", "這裡的小屋隨時歡迎旅人。"]},
	"scavenger": {"name": "拾荒者老K", "pos": Vector2(-506, -452), "style": {"shirt": Color("#6a6a60"), "pants": Color("#4a4034"), "hair": Color("#2a2a2a"), "hair_style": 2},
		"quests": ["q_scrap"], "chat": ["別走太靠近鏽蝕的管線。", "工廠裡說不定還有值錢的東西。"]},
}

const AMBIENT_LINES := ["今天天氣真不錯。", "你是第一次來這座島嗎？", "聽說山上有很美的風景。", "城市的夜晚很漂亮。", "最近好像要變天了。", "海邊的夕陽值得一看。", "你有試過騎腳踏車嗎？", "早安！", "要不要去公園走走？"]

static func get_npc(id: String) -> Dictionary:
	return NPCS.get(id, {})
