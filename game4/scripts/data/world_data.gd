class_name WorldData
extends RefCounted
## 世界配置：浮空島、石柱、上升氣流、收集品。座標單位約等於公尺；北方是 -Z。

const CLOUD_SEA_Y := 0.0
const FALL_Y := -18.0
const WORLD_RADIUS := 2300.0
const CEILING := 900.0
const HUB_SPAWN := Vector3(-70, 168, 195)

# 區域（用於音樂、天氣、地圖標籤）
const REGIONS := [
	{"id": "dawn", "name": "晨風群島", "center": Vector3(0, 0, 0), "music": "dawn"},
	{"id": "windmill", "name": "風車高原", "center": Vector3(1150, 0, -50), "music": "windmill"},
	{"id": "canyon", "name": "石林峽谷", "center": Vector3(0, 0, -1250), "music": "canyon"},
	{"id": "storm", "name": "雷雲之境", "center": Vector3(-1250, 0, 0), "music": "storm"},
]

## kind：grass / rock / storm / hidden；deco：裝飾類型
const ISLANDS := [
	{"name": "雲海郵局", "pos": Vector3(0, 120, 0), "r": 120.0, "h": 8.0, "depth": 115.0, "kind": "grass", "deco": "hub", "seed": 11},
	{"name": "燈塔岬", "pos": Vector3(360, 150, -220), "r": 50.0, "h": 5.0, "depth": 75.0, "kind": "rock", "deco": "lighthouse", "seed": 12},
	{"name": "麥田島", "pos": Vector3(-320, 100, 240), "r": 80.0, "h": 6.0, "depth": 85.0, "kind": "grass", "deco": "farm", "seed": 13},
	{"name": "小石島", "pos": Vector3(230, 90, 280), "r": 34.0, "h": 6.0, "depth": 45.0, "kind": "grass", "deco": "trees", "seed": 14},
	{"name": "風鈴島", "pos": Vector3(-200, 170, -270), "r": 42.0, "h": 5.0, "depth": 55.0, "kind": "grass", "deco": "chimes", "seed": 15},
	{"name": "雲邊小島", "pos": Vector3(520, 110, 170), "r": 30.0, "h": 6.0, "depth": 40.0, "kind": "grass", "deco": "trees", "seed": 16},
	{"name": "風車高原", "pos": Vector3(1000, 200, -150), "r": 150.0, "h": 22.0, "depth": 140.0, "kind": "grass", "deco": "windmills", "seed": 21},
	{"name": "麵包鎮", "pos": Vector3(1150, 190, 260), "r": 115.0, "h": 6.0, "depth": 110.0, "kind": "grass", "deco": "town", "seed": 22},
	{"name": "東風台", "pos": Vector3(1480, 260, -40), "r": 60.0, "h": 8.0, "depth": 70.0, "kind": "grass", "deco": "windmills_small", "seed": 23},
	{"name": "蘋果島", "pos": Vector3(780, 150, 330), "r": 50.0, "h": 6.0, "depth": 55.0, "kind": "grass", "deco": "trees", "seed": 24},
	{"name": "北風車島", "pos": Vector3(1300, 230, -470), "r": 55.0, "h": 8.0, "depth": 60.0, "kind": "grass", "deco": "windmills_small", "seed": 25},
	{"name": "石林村", "pos": Vector3(0, 230, -1260), "r": 70.0, "h": 5.0, "depth": 240.0, "kind": "rock", "deco": "village", "seed": 31},
	{"name": "鷹巢", "pos": Vector3(380, 330, -1520), "r": 34.0, "h": 4.0, "depth": 340.0, "kind": "rock", "deco": "nest", "seed": 32},
	{"name": "苔石台", "pos": Vector3(-380, 200, -1060), "r": 40.0, "h": 4.0, "depth": 210.0, "kind": "rock", "deco": "trees", "seed": 33},
	{"name": "雷鳴島", "pos": Vector3(-1050, 280, 150), "r": 90.0, "h": 10.0, "depth": 100.0, "kind": "storm", "deco": "ruins", "seed": 41},
	{"name": "避雷塔", "pos": Vector3(-1300, 350, -260), "r": 50.0, "h": 6.0, "depth": 70.0, "kind": "storm", "deco": "tower", "seed": 42},
	{"name": "灰燼島", "pos": Vector3(-1480, 300, 320), "r": 45.0, "h": 6.0, "depth": 60.0, "kind": "storm", "deco": "ruins", "seed": 43},
	{"name": "雲下之島", "pos": Vector3(0, -260, 460), "r": 90.0, "h": 6.0, "depth": 80.0, "kind": "hidden", "deco": "hidden", "seed": 51},
]
const HUB := 0
const LIGHTHOUSE := 1
const HIDDEN_ISLAND := 17

# 天門：石林峽谷入口的天然石拱（兩根柱子＋橫樑）
const SKY_GATE := Vector3(0, 0, -900)
const SKY_GATE_TOP := 250.0       # 橫樑頂
const SKY_GATE_UNDER := 228.0     # 橫樑底（從下面穿過有驚喜）
const SKY_GATE_HALF := 42.0       # 柱距一半

# 雲渦（隱藏入口）
const VORTEX := Vector3(150, 0, 420)
const VORTEX_R := 55.0

# 雲海裡的巨大小黃鴨
const DUCK := Vector3(-760, 6, 880)

# 峽谷競速路線（石柱生成時避開）
const CANYON_PATH := [
	Vector3(0, 195, -800), Vector3(0, 200, -900), Vector3(-190, 185, -1060), Vector3(-270, 175, -1290),
	Vector3(-110, 200, -1460), Vector3(160, 235, -1580), Vector3(330, 250, -1360), Vector3(240, 225, -1110),
	Vector3(260, 205, -880),
]

# 上升氣流：x, z, 底, 頂, 半徑, 強度
const THERMALS := [
	[200, -60, 0, 420, 26, 24.0],
	[-160, 110, 0, 380, 24, 22.0],
	[430, 270, 0, 360, 26, 24.0],
	[620, -140, 0, 420, 28, 26.0],
	[900, 140, 0, 460, 28, 26.0],
	[1250, 40, 0, 480, 26, 26.0],
	[1180, -330, 0, 460, 26, 24.0],
	[160, -620, 0, 420, 26, 26.0],
	[-160, -1200, 0, 420, 24, 26.0],
	[200, -1300, 0, 480, 24, 28.0],
	[-600, 60, 0, 460, 28, 26.0],
	[-1180, -60, 0, 560, 26, 30.0],
	[-1350, 120, 0, 600, 28, 30.0],
	[-420, -300, 0, 380, 24, 22.0],
]

# 風能球（補充加速能量），被吃掉後一段時間重生
const WIND_ORBS := [
	Vector3(100, 170, 300), Vector3(-90, 160, -170), Vector3(300, 160, -60), Vector3(-260, 150, 60),
	Vector3(650, 200, 0), Vector3(820, 220, -60), Vector3(1080, 250, 80), Vector3(1250, 260, -250),
	Vector3(1400, 290, 150), Vector3(0, 220, -620), Vector3(-120, 210, -1000), Vector3(-240, 200, -1380),
	Vector3(250, 260, -1450), Vector3(300, 230, -1000), Vector3(-700, 300, 0), Vector3(-950, 330, -120),
	Vector3(-1200, 380, 100), Vector3(-1400, 420, -100), Vector3(400, 200, 450), Vector3(-450, 150, 400),
]

# 風羽（30 根）：散落在各處，常藏在島嶼下方、建築頂端、狹縫裡
const FEATHERS := [
	Vector3(0, 60, -100),         # 郵局島下方
	Vector3(360, 205, -220),      # 燈塔頂
	Vector3(-320, 40, 304),       # 麥田島下方
	Vector3(230, 30, 280),        # 小石島下方
	Vector3(-200, 200, -270),     # 風鈴島上空
	Vector3(520, 60, 170),        # 雲邊小島下方
	Vector3(0, 450, 0),           # 郵局正上方高空
	Vector3(-520, 25, -80),       # 雲海貼面
	Vector3(1000, 80, -30),       # 風車高原底下
	Vector3(1150, 230, 260),      # 麵包鎮廣場上
	Vector3(1480, 320, -40),      # 東風台風車上
	Vector3(780, 100, 370),       # 蘋果島下方
	Vector3(1300, 280, -470),     # 北風車島
	Vector3(1700, 120, 100),      # 世界東緣
	Vector3(1150, 30, 260),       # 麵包鎮底下貼雲
	Vector3(0, 214, -900),        # 天門橫樑下
	Vector3(0, 280, -1260),       # 石林村上空
	Vector3(380, 375, -1520),     # 鷹巢
	Vector3(-380, 60, -1028),     # 苔石台底部
	Vector3(-300, 120, -1550),    # 峽谷深處低空
	Vector3(450, 150, -1150),     # 峽谷東側
	Vector3(0, 100, -1700),       # 峽谷北端
	Vector3(-1050, 330, 150),     # 雷鳴島廢墟
	Vector3(-1300, 420, -260),    # 避雷塔頂
	Vector3(-1480, 240, 356),     # 灰燼島下方
	Vector3(-900, 40, -350),      # 雷雲之境低空
	Vector3(-1650, 500, 0),       # 世界西緣高空
	Vector3(-760, 60, 880),       # 小黃鴨上方
	Vector3(900, 600, -900),      # 東北高空
	Vector3(-600, 520, -800),     # 西北高空
]

# 失落的信（12 封）：青嵐二十年前沒送出去的信
const LETTERS := [
	Vector3(95, 70, -45),         # 郵局島邊緣下方
	Vector3(395, 170, -200),      # 燈塔旁
	Vector3(-380, 115, 300),      # 麥田邊緣
	Vector3(1060, 245, -120),     # 風車之間
	Vector3(1490, 130, -40),      # 東風台底下
	Vector3(1150, 140, 380),      # 麵包鎮南側崖下
	Vector3(-28, 150, -905),      # 天門柱旁低處
	Vector3(380, 300, -1480),     # 鷹巢下方
	Vector3(-270, 100, -1300),    # 峽谷谷底
	Vector3(-1050, 230, 230),     # 雷鳴島崖下
	Vector3(-1300, 470, -260),    # 避雷塔上方
	Vector3(-1550, 380, -500),    # 暴風邊緣
]
const LETTER_TEXTS := [
	["第一封信：給婆婆", "婆婆，今天我第一次一個人飛到燈塔岬。風好大，可是紙鳶號一點也不怕。我也是。——青嵐"],
	["第二封信：燈塔", "燈塔的阿光說，他每天晚上都看見一條很大很大的影子從雲上游過去。我猜那就是傳說裡的天鯨。"],
	["第三封信：麥田", "麥田島的麥子熟了。我偷偷撿了一把麥穗夾在信裡，可是信沒有送出去，麥穗大概也乾掉了吧。"],
	["第四封信：風車", "風車高原的風車會唱歌。只要風從東邊吹來，所有風車就一起發出嗚嗚的聲音，像在回答什麼。"],
	["第五封信：東風", "我發現上升氣流是看得見的：亮晶晶的小光點會一直往上飄。順著它飛，就能飛得比雲還高。"],
	["第六封信：麵包", "麥叔又塞給我一個剛出爐的圓麵包。我答應他，下次要把麵包送到世界上最遠的地方。"],
	["第七封信：天門", "石林峽谷的入口有一座天門。村裡的老人說，從天門底下穿過去的信差，一輩子都不會迷路。"],
	["第八封信：鷹巢", "鷹巢的老鷹把我的帽子叼走了。我追了牠三圈，最後是牠自己把帽子還給我的。我們算是朋友了吧？"],
	["第九封信：峽谷", "峽谷底下好暗，石柱像森林一樣。我在這裡聽到了鯨的歌，好像是從很深很深的雲下面傳來的。"],
	["第十封信：雷雲", "每年冬天，郵局都會收到一封沒有寄件人的信，收件人寫著「給天上的鯨」。我決定要親手把它送到。"],
	["第十一封信：避雷塔", "暴風雨越來越大了。如果我沒有回去，婆婆，請不要難過。我只是去送一封很重要的信。"],
	["第十二封信：最後", "我找到牠了。天鯨的背上好安靜。牠帶我到雲的下面——那裡有一座小島，還有一座需要人看守的燈塔。"],
]

# ── 島嶼高度（網格、碰撞與測試共用） ─────────────────
static var _noises := {}

static func _noise(seed: int) -> FastNoiseLite:
	if _noises.has(seed):
		return _noises[seed]
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.02
	n.fractal_octaves = 3
	_noises[seed] = n
	return n

## 島嶼邊緣半徑會隨角度起伏，讓形狀不是正圓。
static func edge_radius(i: int, angle: float) -> float:
	var isl: Dictionary = ISLANDS[i]
	var n := _noise(int(isl["seed"]) + 1000)
	var r: float = isl["r"]
	return r * (0.88 + 0.14 * n.get_noise_2d(cos(angle) * 40.0, sin(angle) * 40.0))

## 島頂相對高度（以島中心為原點的 x、z）。
static func top_height(i: int, lx: float, lz: float) -> float:
	var isl: Dictionary = ISLANDS[i]
	var n := _noise(int(isl["seed"]))
	var r: float = isl["r"]
	var d := sqrt(lx * lx + lz * lz) / r
	var hill := n.get_noise_2d(lx, lz) * 0.5 + 0.5
	var dome := 1.0 - clampf(d, 0.0, 1.0) ** 2
	var center_flat := 1.0
	# 中央保留平地給建築
	if d < 0.35:
		center_flat = lerpf(0.25, 1.0, d / 0.35)
	return float(isl["h"]) * hill * dome * center_flat + 2.0 * dome

## 世界座標點是否在某座島的實體內（含安全距離），測試與生成用。
static func point_blocked(p: Vector3, margin: float = 6.0) -> bool:
	for i in ISLANDS.size():
		var isl: Dictionary = ISLANDS[i]
		var c: Vector3 = isl["pos"]
		var lx := p.x - c.x
		var lz := p.z - c.z
		var dist := sqrt(lx * lx + lz * lz)
		var er := edge_radius(i, atan2(lz, lx))
		if dist > er + margin:
			continue
		var top := c.y + top_height(i, lx, lz) + margin
		# 島底是倒錐形
		var frac := clampf(dist / max(er, 1.0), 0.0, 1.0)
		var bottom := c.y - float(isl["depth"]) * (1.0 - frac * frac) - 4.0 - margin
		if p.y < top and p.y > bottom:
			return true
	for pl in pillars():
		var dx: float = p.x - pl.x
		var dz: float = p.z - pl.z
		if dx * dx + dz * dz < (pl.w + margin) ** 2 and p.y < pl.y + margin:
			return true
	return false

## 島嶼頂部（含建築的大致高度），用來判斷安全高度。
static func ground_height_at(x: float, z: float) -> float:
	var best := -INF
	for i in ISLANDS.size():
		var c: Vector3 = ISLANDS[i]["pos"]
		var lx := x - c.x
		var lz := z - c.z
		if sqrt(lx * lx + lz * lz) <= edge_radius(i, atan2(lz, lx)):
			best = max(best, c.y + top_height(i, lx, lz))
	return best

# ── 石林：以固定種子產生，避開競速路線與島嶼 ─────────
static var _pillars: Array = []

## 回傳 Vector4(x, 頂端 y, z, 半徑)
static func pillars() -> Array:
	if not _pillars.is_empty():
		return _pillars
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var out: Array = []
	# 天門兩柱
	out.append(Vector4(SKY_GATE.x - SKY_GATE_HALF - 14.0, SKY_GATE_TOP, SKY_GATE.z, 16.0))
	out.append(Vector4(SKY_GATE.x + SKY_GATE_HALF + 14.0, SKY_GATE_TOP, SKY_GATE.z, 16.0))
	var tries := 0
	while out.size() < 64 and tries < 4000:
		tries += 1
		var x := rng.randf_range(-560, 560)
		var z := rng.randf_range(-1720, -820)
		var r := rng.randf_range(14, 34)
		var top := rng.randf_range(140, 330)
		var p := Vector2(x, z)
		var ok := true
		for i in range(CANYON_PATH.size() - 1):
			var a := Vector2(CANYON_PATH[i].x, CANYON_PATH[i].z)
			var b := Vector2(CANYON_PATH[i + 1].x, CANYON_PATH[i + 1].z)
			if _seg_dist(p, a, b) < r + 48.0:
				ok = false
				break
		if not ok:
			continue
		for isl in ISLANDS:
			var c: Vector3 = isl["pos"]
			if Vector2(c.x, c.z).distance_to(p) < float(isl["r"]) + r + 25.0:
				ok = false
				break
		if not ok:
			continue
		for q in out:
			if Vector2(q.x, q.z).distance_to(p) < q.w + r + 22.0:
				ok = false
				break
		if not ok:
			continue
		for t in THERMALS:
			if Vector2(t[0], t[1]).distance_to(p) < r + float(t[4]) + 10.0:
				ok = false
				break
		if ok:
			out.append(Vector4(x, top, z, r))
	_pillars = out
	return out

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / max(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

static func seg_point_dist(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / max(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

static func region_at(p: Vector3) -> int:
	var best := 0
	var bd := INF
	for i in REGIONS.size():
		var c: Vector3 = REGIONS[i]["center"]
		var d := Vector2(p.x - c.x, p.z - c.z).length()
		if i == 0:
			d += 250.0   # 中央區域範圍較小
		if d < bd:
			bd = d
			best = i
	return best

## 0~1：雷雲之境的天氣強度
static func storm_factor(p: Vector3) -> float:
	var d := Vector2(p.x + 1250.0, p.z).length()
	return clampf(1.0 - (d - 350.0) / 450.0, 0.0, 1.0)
