extends Node
## 資料層：載入 data/*.json、提供查詢與貼圖快取

const T := 32

var items := {}          # id -> dict
var item_list := []
var cats := {}
var crops := {}
var fish := {}
var fish_list := []
var recipes := {}
var recipe_list := []
var quests := {}
var quest_list := []
var achievements := []
var shops := {}
var npcs := {}
var npc_list := []
var animals := {}
var pets := {}
var animal_cap := {}
var animal_price := []
var furn := {}
var wallpapers := []
var floors := []
var world := {}
var house_tiers := []
var house_expand := []
var farm_levels := []
var forage := {}
var treasures := []
var tools := []
var tool_levels := []
var tool_prices := []
var season_names := []
var sell_cats := []
var gifts := {}
var anim_char := {}
var anim_npc := {}
var anim_animal := {}

var _tex := {}
var _frames := {}

func _ready() -> void:
	var base: Font = load("res://assets/fonts/NotoSansTC.ttf")
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {2003265652: 520}
	ThemeDB.fallback_font = fv
	_load_all()

func _ints(a: Array) -> Array:
	var out := []
	for v in a: out.append(int(v))
	return out

func _read(path: String):
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("無法讀取 " + path)
		return null
	var j = JSON.parse_string(f.get_as_text())
	return j

func _load_all() -> void:
	item_list = _read("res://data/items/items.json")
	for it in item_list:
		items[it.id] = it
	cats = _read("res://data/items/categories.json")
	for c in _read("res://data/crops/crops.json"):
		c.seasons = _ints(c.seasons)
		c.days = int(c.days)
		c.regrow = int(c.regrow)
		crops[c.id] = c
	fish_list = _read("res://data/crops/fish.json")
	for f in fish_list:
		if f.seasons != null: f.seasons = _ints(f.seasons)
		f.rarity = int(f.rarity)
		fish[f.id] = f
	recipe_list = _read("res://data/recipes/recipes.json")
	for r in recipe_list:
		recipes[r.id] = r
	quest_list = _read("res://data/quests/quests.json")
	for q in quest_list:
		quests[q.id] = q
	achievements = _read("res://data/quests/achievements.json")
	shops = _read("res://data/shops/shops.json")
	npc_list = _read("res://data/npc/npcs.json")
	for n in npc_list:
		npcs[n.id] = n
	gifts = _read("res://data/npc/gifts.json")
	var a = _read("res://data/animals/animals.json")
	animals = a.animals
	pets = a.pets
	animal_cap = a.cap
	animal_price = a.price
	var fu = _read("res://data/items/furniture.json")
	furn = fu.defs
	wallpapers = fu.wallpapers
	floors = fu.floors
	var w = _read("res://data/world.json")
	world = w.world
	house_tiers = w.house_tiers
	house_expand = w.house_expand
	farm_levels = w.farm_levels
	forage = w.forage
	for biome in forage:
		for e in forage[biome]:
			e[1] = _ints(e[1])
	treasures = w.treasures
	tools = w.tools
	tool_levels = w.tool_levels
	tool_prices = w.tool_prices
	season_names = w.season_names
	sell_cats = w.sell_cats
	anim_char = _read("res://data/anims_character.json")
	anim_npc = _read("res://data/anims_npc.json")
	anim_animal = _read("res://data/anims_animal.json")

# ---------- 貼圖 ----------
func tex(path: String) -> Texture2D:
	if _tex.has(path):
		return _tex[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	if t == null:
		push_warning("缺少貼圖 " + path)
	_tex[path] = t
	return t

func icon(item_id: String) -> Texture2D:
	return tex("res://assets/icons/%s.png" % item_id)

func ui_icon(name: String) -> Texture2D:
	return tex("res://assets/ui/icons/%s.png" % name)

## 把水平排列的精靈表切成 AtlasTexture 陣列
func strip(path: String, fw: int, fh: int, row := 0, count := -1) -> Array:
	var key := "%s|%d|%d|%d|%d" % [path, fw, fh, row, count]
	if _frames.has(key):
		return _frames[key]
	var t := tex(path)
	var arr := []
	if t:
		var n: int = int(t.get_width() / fw) if count < 0 else count
		for i in n:
			var at := AtlasTexture.new()
			at.atlas = t
			at.region = Rect2(i * fw, row * fh, fw, fh)
			arr.append(at)
	_frames[key] = arr
	return arr

func item(id: String) -> Dictionary:
	return items.get(id, {})

func item_name(id: String) -> String:
	return items.get(id, {}).get("name", id)

func sell_price(id: String) -> int:
	var it = items.get(id, {})
	if it.is_empty():
		return 0
	if it.get("sell", null) != null:
		return int(it.sell)
	return int(it.get("price", 0))

func is_sellable(id: String) -> bool:
	var it = items.get(id, {})
	return not it.is_empty() and it.cat in sell_cats and int(it.get("price", 0)) > 0

func in_rect(c: Vector2i, r: Array) -> bool:
	return c.x >= r[0] and c.x <= r[2] and c.y >= r[1] and c.y <= r[3]
