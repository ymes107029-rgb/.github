class_name QuestDB
extends RefCounted
## 任務資料。type: discover / collect / deliver / fetch / catch / regions / build / diff_collect
## npc 欄位為任務發布者；turn_in 為交付對象（預設同發布者）。

const QUESTS := {
	"q_welcome": {"name": "歡迎來到 MODERN WORLD", "giver": "mayor", "type": "discover", "target": "park", "count": 1,
		"desc": "前往市中心的市民公園，看看那座噴泉。", "reward": {"money": 100, "items": {"apple": 3, "water": 2}}, "category": "探索"},
	"q_flowers": {"name": "花束訂單", "giver": "florist", "type": "collect", "items": {"rose_item": 4, "daisy_item": 3}, "count": 1,
		"desc": "花店需要 4 朵紅玫瑰與 3 朵白雛菊。花朵可在公園、鄉村與森林採集（靠近花朵按 E）。", "reward": {"money": 120, "items": {"water": 2, "lavender_item": 2}}, "category": "收集"},
	"q_letter": {"name": "村長的信", "giver": "elder", "type": "deliver", "item": "letter", "turn_in": "postman", "count": 1,
		"desc": "把村長的信送到城市的郵差手上。", "reward": {"money": 150}, "give_on_accept": {"letter": 1}, "category": "幫助 NPC"},
	"q_wheat": {"name": "豐收時節", "giver": "farmer", "type": "collect", "items": {"grain": 8}, "count": 1,
		"desc": "幫農夫收集 8 束麥穗（鄉村田地的金黃作物）。", "reward": {"money": 80, "items": {"bread": 5}}, "category": "收集"},
	"q_cat": {"name": "走失的小橘", "giver": "girl", "type": "fetch", "item": "lost_cat_tag", "count": 1,
		"desc": "小美的貓咪走失了，據說牠往森林小屋的方向跑去。找到牠的項圈帶回來。", "reward": {"money": 130, "items": {"berries": 5}}, "category": "尋找物品"},
	"q_wood": {"name": "林務員的木料", "giver": "ranger", "type": "collect", "items": {"log": 8}, "count": 1,
		"desc": "用斧頭砍伐樹木（站在樹旁按 E）取得 8 根原木。", "reward": {"money": 100, "items": {"nails": 20, "plank": 6}}, "category": "收集"},
	"q_mushroom": {"name": "森林食材", "giver": "forager", "type": "collect", "items": {"mushroom_food": 5}, "count": 1,
		"desc": "在森林中採集 5 朵野生蘑菇。", "reward": {"money": 90, "items": {"herb": 3}}, "category": "收集"},
	"q_medicine": {"name": "山上的藥品", "giver": "pharmacist", "type": "deliver", "item": "medicine", "turn_in": "hunter", "count": 1,
		"desc": "把藥品包送到山區小屋的獵人手上。山路從城市北方出發。", "reward": {"money": 200, "items": {"crystal": 1}}, "give_on_accept": {"medicine": 1}, "category": "幫助 NPC"},
	"q_summit": {"name": "登頂挑戰", "giver": "hiker", "type": "discover", "target": "summit", "count": 1,
		"desc": "沿著山路登上山巔瞭望點。", "reward": {"money": 150, "items": {"binoculars": 1}}, "category": "特殊挑戰"},
	"q_fish": {"name": "今晚的魚", "giver": "fisher", "type": "catch", "count": 3,
		"desc": "裝備釣竿，在水邊（海邊或湖邊）按 E 釣到 3 條魚。", "reward": {"money": 120, "items": {"pearl": 1}}, "give_on_accept": {"fishing_rod": 1}, "category": "特殊挑戰"},
	"q_lighthouse": {"name": "孤島燈塔", "giver": "fisher", "type": "discover", "target": "lighthouse", "count": 1, "prereq": "q_fish",
		"desc": "乘船前往東方島嶼上的燈塔。船停在海邊碼頭。", "reward": {"money": 180, "items": {"seashell": 2}}, "category": "探索"},
	"q_toolbox": {"name": "遺失的工具箱", "giver": "mechanic", "type": "fetch", "item": "toolbox", "count": 1,
		"desc": "技師的工具箱落在西北方的廢棄工廠裡。小心行事。", "reward": {"money": 220, "items": {"gear": 2}}, "category": "尋找物品"},
	"q_scrap": {"name": "廢鐵回收", "giver": "scavenger", "type": "collect", "items": {"metal_scrap": 6}, "count": 1,
		"desc": "在廢棄設施拾取或敲取 6 塊廢金屬。", "reward": {"money": 180, "items": {"gold": 2}}, "category": "收集"},
	"q_collector": {"name": "博物館展品", "giver": "curator", "type": "diff_collect", "count": 5,
		"desc": "收集 5 種不同的收藏品（海螺殼、古老銅幣、老照片、珍珠、琥珀、老齒輪、羽毛等）後帶給館長。", "reward": {"money": 400}, "category": "收集"},
	"q_explorer": {"name": "環島探索家", "giver": "mayor", "type": "regions", "count": 6, "prereq": "q_welcome",
		"desc": "親自走訪全部六個區域：城市、森林、海岸、山區、廢棄設施與鄉村。", "reward": {"money": 300, "items": {"canned": 3}}, "category": "探索"},
	"q_build": {"name": "打造自己的家", "giver": "architect", "type": "build", "count": 6,
		"desc": "按 B 開啟建造模式，放置至少 6 個建築零件（地板、牆壁、門等）。材料可靠砍樹與採石取得。", "reward": {"money": 250, "items": {"plank": 10, "glass": 4}}, "category": "建造"},
}

static func get_q(id: String) -> Dictionary:
	return QUESTS.get(id, {})
