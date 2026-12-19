class_name ItemDB
extends RefCounted
## 物品資料庫：名稱、類別、顏色、說明、堆疊上限、使用方式。

const CATS := ["食物", "植物", "木材", "石頭", "礦物", "工具", "收藏品", "建造材料", "任務道具"]
const CAT_COLORS := {"食物": Color("#d9822b"), "植物": Color("#5fa84a"), "木材": Color("#a8794a"), "石頭": Color("#8a8d92"), "礦物": Color("#5ab0d6"), "工具": Color("#c9c9c9"), "收藏品": Color("#d9b84a"), "建造材料": Color("#b5651d"), "任務道具": Color("#c05cd6")}

# use: heal(回復生命) hunger(回復飽食) tool(工具) place(可放置) key(任務)
const ITEMS := {
	# 食物
	"apple": {"name": "蘋果", "cat": "食物", "color": Color("#d9352b"), "shape": "apple", "desc": "清脆多汁的蘋果，恢復少量飽食度。", "stack": 20, "hunger": 12, "heal": 3},
	"bread": {"name": "麵包", "cat": "食物", "color": Color("#d9a35a"), "shape": "bread", "desc": "剛烤好的麵包，恢復飽食度。", "stack": 20, "hunger": 28},
	"water": {"name": "礦泉水", "cat": "食物", "color": Color("#7ec8e8"), "shape": "bottle", "desc": "清涼的飲用水。", "stack": 20, "hunger": 6, "heal": 5},
	"canned": {"name": "罐頭食品", "cat": "食物", "color": Color("#b8864a"), "shape": "can", "desc": "耐放的罐頭，飽足感十足。", "stack": 20, "hunger": 40},
	"fish_cooked": {"name": "烤魚", "cat": "食物", "color": Color("#e0a060"), "shape": "fish", "desc": "營火烤好的魚，營養豐富。", "stack": 10, "hunger": 35, "heal": 15},
	"mushroom_food": {"name": "野生蘑菇", "cat": "食物", "color": Color("#c0392b"), "shape": "mushroom", "desc": "森林裡採到的蘑菇，煮熟可食。", "stack": 20, "hunger": 10, "heal": 4},
	"berries": {"name": "野莓", "cat": "食物", "color": Color("#8a2a6a"), "shape": "berry", "desc": "酸甜的野莓。", "stack": 30, "hunger": 8, "heal": 2},
	"grain": {"name": "麥穗", "cat": "食物", "color": Color("#e0c060"), "shape": "grain", "desc": "鄉村農田的金黃麥穗。", "stack": 30, "hunger": 5},
	"fish_raw": {"name": "鮮魚", "cat": "食物", "color": Color("#6a9ab8"), "shape": "fish", "desc": "剛釣起來的魚。可在營火旁烹煮。", "stack": 10, "hunger": 10},
	# 植物
	"rose_item": {"name": "紅玫瑰", "cat": "植物", "color": Color("#c0152b"), "shape": "flower_rose", "desc": "鮮豔的紅玫瑰。", "stack": 30},
	"sunflower_item": {"name": "向日葵", "cat": "植物", "color": Color("#f0b41c"), "shape": "flower_sunflower", "desc": "朝著太陽的黃色花朵。", "stack": 30},
	"lavender_item": {"name": "薰衣草", "cat": "植物", "color": Color("#8a63d2"), "shape": "flower_lavender", "desc": "芬芳的紫色薰衣草，可入藥。", "stack": 30, "heal": 6},
	"daisy_item": {"name": "白雛菊", "cat": "植物", "color": Color("#f5f5f0"), "shape": "flower_daisy", "desc": "純白的小雛菊。", "stack": 30},
	"herb": {"name": "草藥", "cat": "植物", "color": Color("#4a9a4a"), "shape": "leaf", "desc": "山野中的草藥，可恢復生命。", "stack": 30, "heal": 18},
	"fern_item": {"name": "蕨葉", "cat": "植物", "color": Color("#3a8a40"), "shape": "leaf", "desc": "森林地面的蕨類植物。", "stack": 30},
	# 木材
	"log": {"name": "原木", "cat": "木材", "color": Color("#8a5a30"), "shape": "log", "desc": "砍伐而來的原木。", "stack": 50},
	"plank": {"name": "木板", "cat": "木材", "color": Color("#c89a60"), "shape": "plank", "desc": "加工後的木板，建造用。", "stack": 99},
	"stick": {"name": "樹枝", "cat": "木材", "color": Color("#7a5230"), "shape": "stick", "desc": "乾燥的樹枝。", "stack": 50},
	# 石頭
	"stone": {"name": "石頭", "cat": "石頭", "color": Color("#8a8d92"), "shape": "rock", "desc": "堅硬的石頭。", "stack": 50},
	"pebble": {"name": "鵝卵石", "cat": "石頭", "color": Color("#a8a49a"), "shape": "rock", "desc": "河床上圓滑的小石。", "stack": 50},
	"brick": {"name": "磚塊", "cat": "石頭", "color": Color("#b5502d"), "shape": "brick", "desc": "燒製的紅磚。", "stack": 99},
	# 礦物
	"iron_ore": {"name": "鐵礦", "cat": "礦物", "color": Color("#7a5a4a"), "shape": "ore", "desc": "含鐵的礦石。", "stack": 50},
	"coal": {"name": "煤炭", "cat": "礦物", "color": Color("#2a2a2c"), "shape": "ore", "desc": "可作為燃料。", "stack": 50},
	"gold": {"name": "金塊", "cat": "礦物", "color": Color("#f0c030"), "shape": "ore", "desc": "閃閃發亮的金塊，可賣個好價錢。", "stack": 50, "value": 60},
	"crystal": {"name": "水晶", "cat": "礦物", "color": Color("#6ad0f0"), "shape": "gem", "desc": "山中結晶出的藍水晶。", "stack": 20, "value": 40},
	"metal_scrap": {"name": "廢金屬", "cat": "建造材料", "color": Color("#8a8e94"), "shape": "scrap", "desc": "拆自廢棄設施的金屬。", "stack": 99},
	# 工具
	"axe": {"name": "斧頭", "cat": "工具", "color": Color("#9a9a9a"), "shape": "axe", "desc": "可以砍伐樹木取得原木。", "stack": 1, "tool": "axe"},
	"pickaxe": {"name": "鎬", "cat": "工具", "color": Color("#9a9a9a"), "shape": "pickaxe", "desc": "可以敲開岩石取得礦物。", "stack": 1, "tool": "pickaxe"},
	"flashlight": {"name": "手電筒", "cat": "工具", "color": Color("#e8d060"), "shape": "flashlight", "desc": "按 F 切換手電筒。", "stack": 1, "tool": "flashlight"},
	"fishing_rod": {"name": "釣竿", "cat": "工具", "color": Color("#7a5230"), "shape": "rod", "desc": "在水邊按 E 釣魚。", "stack": 1, "tool": "rod"},
	"binoculars": {"name": "望遠鏡", "cat": "工具", "color": Color("#3a3a40"), "shape": "binoc", "desc": "觀察遠方的動物與地標。", "stack": 1, "tool": "binoculars"},
	# 收藏品
	"seashell": {"name": "海螺殼", "cat": "收藏品", "color": Color("#f0c8b0"), "shape": "shell", "desc": "海邊撿到的漂亮貝殼。", "stack": 20, "value": 15, "collect": true},
	"old_coin": {"name": "古老銅幣", "cat": "收藏品", "color": Color("#b8864a"), "shape": "coin", "desc": "刻有不明花紋的舊銅幣。", "stack": 20, "value": 25, "collect": true},
	"old_photo": {"name": "泛黃老照片", "cat": "收藏品", "color": Color("#d8c8a0"), "shape": "photo", "desc": "記錄著這座城市舊時光。", "stack": 20, "value": 20, "collect": true},
	"pearl": {"name": "珍珠", "cat": "收藏品", "color": Color("#f4f0f4"), "shape": "pearl", "desc": "湖底的天然珍珠。", "stack": 20, "value": 50, "collect": true},
	"amber": {"name": "琥珀", "cat": "收藏品", "color": Color("#e09a20"), "shape": "gem", "desc": "封存著遠古氣息的琥珀。", "stack": 20, "value": 45, "collect": true},
	"gear": {"name": "老齒輪", "cat": "收藏品", "color": Color("#8a7a6a"), "shape": "gear", "desc": "廢棄工廠遺留的黃銅齒輪。", "stack": 20, "value": 30, "collect": true},
	"feather": {"name": "彩色羽毛", "cat": "收藏品", "color": Color("#4a8ad0"), "shape": "feather", "desc": "鳥兒掉落的羽毛。", "stack": 20, "value": 10, "collect": true},
	"antler": {"name": "鹿角碎片", "cat": "收藏品", "color": Color("#d8c4a0"), "shape": "stick", "desc": "森林中的鹿角。", "stack": 20, "value": 25, "collect": true},
	# 建造材料
	"glass": {"name": "玻璃", "cat": "建造材料", "color": Color("#a8d8e8"), "shape": "pane", "desc": "窗戶用的玻璃板。", "stack": 99},
	"nails": {"name": "鐵釘", "cat": "建造材料", "color": Color("#9a9a9a"), "shape": "nails", "desc": "一盒鐵釘。", "stack": 99},
	"cloth": {"name": "布料", "cat": "建造材料", "color": Color("#d8c8b0"), "shape": "cloth", "desc": "可用於家具。", "stack": 99},
	# 任務道具
	"letter": {"name": "村長的信", "cat": "任務道具", "color": Color("#f0e8d0"), "shape": "letter", "desc": "要交給城市郵差的信件。", "stack": 1, "quest": true},
	"medicine": {"name": "藥品包", "cat": "任務道具", "color": Color("#d9352b"), "shape": "box", "desc": "急需送往山區小屋的藥品。", "stack": 1, "quest": true},
	"factory_key": {"name": "工廠鑰匙", "cat": "任務道具", "color": Color("#c8a040"), "shape": "key", "desc": "舊廢棄工廠的鑰匙。", "stack": 1, "quest": true},
	"toolbox": {"name": "工具箱", "cat": "任務道具", "color": Color("#d9622b"), "shape": "box", "desc": "技師遺失的工具箱。", "stack": 1, "quest": true},
	"lost_cat_tag": {"name": "貓咪項圈", "cat": "任務道具", "color": Color("#4a90d9"), "shape": "coin", "desc": "寫著「小橘」的項圈。", "stack": 1, "quest": true},
}

static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {"name": id, "cat": "食物", "color": Color.WHITE, "shape": "box", "desc": "", "stack": 1})

static func item_name(id: String) -> String:
	return get_item(id).get("name", id)

static func ids_in_cat(cat: String) -> Array:
	var r: Array = []
	for k in ITEMS:
		if ITEMS[k]["cat"] == cat:
			r.append(k)
	return r

static func usable(id: String) -> bool:
	var it := get_item(id)
	return it.has("hunger") or it.has("heal") or it.has("tool")

static func use_text(id: String) -> String:
	var it := get_item(id)
	if it.has("tool"):
		return "裝備／使用"
	if it.has("hunger") or it.has("heal"):
		return "食用／使用"
	return ""
