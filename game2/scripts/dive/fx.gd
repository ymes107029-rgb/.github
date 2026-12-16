extends Node2D
## 粒子系統（加法混合發光）：氣泡、火花、波紋、光暈、衝擊波、傷害數字、殘影。
## 全部在一個 _draw 裡畫，效能好。

var bubbles: Array = []
var sparks: Array = []
var ripples: Array = []
var glows: Array = []
var waves: Array = []
var texts: Array = []
var ghosts: Array = []
var dive: Node = null
static var glow_tex: Texture2D

static func soft_texture() -> Texture2D:
	if glow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.45))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		glow_tex = gt
	return glow_tex

func _ready() -> void:
	soft_texture()

func bubble(p: Vector2, v: Vector2) -> void:
	if bubbles.size() > 300:
		bubbles.pop_front()
	bubbles.append({"p": p, "v": v + Vector2(randf_range(-10, 10), randf_range(-30, -10)), "life": randf_range(0.8, 1.6), "max": 1.6, "r": randf_range(1.2, 3.2)})

func spark(p: Vector2, col: Color, n: int, speed: float = 1.0) -> void:
	for i in n:
		if sparks.size() > 400:
			sparks.pop_front()
		var v := Vector2.from_angle(randf() * TAU) * randf_range(60, 280) * speed
		sparks.append({"p": p, "v": v, "life": randf_range(0.25, 0.7), "c": col, "w": randf_range(1.5, 3.0)})

func ripple(p: Vector2, r: float, col: Color) -> void:
	ripples.append({"p": p, "r": 0.0, "max": r, "c": col})

## 一閃即逝的柔和光暈。
func glow(p: Vector2, r: float, col: Color, life: float = 0.4) -> void:
	if glows.size() > 80:
		glows.pop_front()
	glows.append({"p": p, "r": r, "c": col, "life": life, "max": life})

## 衝擊波：快速擴散的粗環。
func shockwave(p: Vector2, r: float, col: Color, life: float = 0.45) -> void:
	waves.append({"p": p, "max": r, "c": col, "life": life, "dur": life})

## 漂浮文字（傷害數字、+共鳴晶）。
func text(p: Vector2, s: String, col: Color, size: int = 18) -> void:
	if texts.size() > 40:
		texts.pop_front()
	texts.append({"p": p + Vector2(randf_range(-6, 6), 0), "s": s, "c": col, "life": 0.9, "size": size})

## 殘影（衝刺時）。
func ghost(p: Vector2, ang: float) -> void:
	ghosts.append({"p": p, "a": ang, "life": 0.35})

## 爆散：光暈＋衝擊波＋火花＋氣泡，一次給足。
func burst(p: Vector2, col: Color, size: float = 1.0) -> void:
	glow(p, 70.0 * size, col, 0.5)
	shockwave(p, 90.0 * size, col, 0.5)
	spark(p, col, int(18 * size), 1.2)
	for i in int(8 * size):
		bubble(p + Vector2(randf_range(-10, 10), randf_range(-10, 10)), Vector2.from_angle(randf() * TAU) * 80.0)

func _process(delta: float) -> void:
	for b in bubbles:
		b["life"] -= delta
		b["v"] = (b["v"] as Vector2).lerp(Vector2(0, -45), delta * 1.5)
		b["p"] += b["v"] * delta + Vector2(sin(b["life"] * 9.0) * 0.3, 0)
	bubbles = bubbles.filter(func(b): return b["life"] > 0.0)
	for s in sparks:
		s["life"] -= delta
		s["v"] *= pow(0.02, delta)
		s["p"] += s["v"] * delta
	sparks = sparks.filter(func(s): return s["life"] > 0.0)
	for r in ripples:
		r["r"] += delta * 420.0
	ripples = ripples.filter(func(r): return r["r"] < r["max"])
	for g in glows:
		g["life"] -= delta
	glows = glows.filter(func(g): return g["life"] > 0.0)
	for w in waves:
		w["life"] -= delta
	waves = waves.filter(func(w): return w["life"] > 0.0)
	for tx in texts:
		tx["life"] -= delta
		tx["p"] += Vector2(0, -40.0 * delta)
	texts = texts.filter(func(tx): return tx["life"] > 0.0)
	for gh in ghosts:
		gh["life"] -= delta
	ghosts = ghosts.filter(func(gh): return gh["life"] > 0.0)
	queue_redraw()

func _draw() -> void:
	var tex := soft_texture()
	for g in glows:
		var k: float = g["life"] / g["max"]
		var c: Color = g["c"]
		c.a = k * 0.8
		var r: float = g["r"] * (1.4 - 0.4 * k)
		draw_texture_rect(tex, Rect2(g["p"] - Vector2(r, r), Vector2(r, r) * 2.0), false, c)
	for w in waves:
		var k2: float = 1.0 - w["life"] / w["dur"]
		var e := 1.0 - pow(1.0 - k2, 3.0)
		var c3: Color = w["c"]
		c3.a = (1.0 - k2) * 0.8
		draw_arc(w["p"], w["max"] * e, 0, TAU, 48, c3, 6.0 * (1.0 - k2) + 1.0, true)
	for gh in ghosts:
		var a2: float = gh["life"] / 0.35
		draw_set_transform(gh["p"], gh["a"], Vector2.ONE)
		var pts := PackedVector2Array()
		for i in 16:
			var an := TAU * i / 16.0
			var rr := 13.0 + 3.0 * cos(an)
			pts.append(Vector2(cos(an) * rr * 1.05 - 1.0, sin(an) * rr * 0.78))
		draw_colored_polygon(pts, Color(0.4, 0.9, 1.0, a2 * 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for b in bubbles:
		var a: float = clamp(b["life"] / b["max"], 0.0, 1.0)
		var vis := 0.35
		if dive:
			vis = max(vis, dive.light_at(b["p"]))
		draw_arc(b["p"], b["r"], 0, TAU, 8, Color(0.7, 0.95, 1.0, a * 0.7 * vis), 1.0)
	for s in sparks:
		var c: Color = s["c"]
		c.a = clamp(s["life"] * 2.5, 0.0, 1.0)
		draw_line(s["p"], s["p"] - (s["v"] as Vector2) * 0.05, c, s["w"])
	for r in ripples:
		var k: float = r["r"] / r["max"]
		var c2: Color = r["c"]
		c2.a = (1.0 - k) * 0.6
		draw_arc(r["p"], r["r"], 0, TAU, 32, c2, 1.5)
	for tx in texts:
		var c4: Color = tx["c"]
		c4.a = clamp(tx["life"] * 2.0, 0.0, 1.0)
		draw_string(Game.font, tx["p"] - Vector2(30, 0), tx["s"], HORIZONTAL_ALIGNMENT_CENTER, 60, tx["size"], c4)
