extends Node2D
## 輕量粒子系統：氣泡、火花、波紋。全部在一個 _draw 裡畫，效能好。

var bubbles: Array = []
var sparks: Array = []
var ripples: Array = []
var dive: Node = null

func bubble(p: Vector2, v: Vector2) -> void:
	if bubbles.size() > 260:
		bubbles.pop_front()
	bubbles.append({"p": p, "v": v + Vector2(randf_range(-10, 10), randf_range(-30, -10)), "life": randf_range(0.8, 1.6), "max": 1.6, "r": randf_range(1.2, 3.2)})

func spark(p: Vector2, col: Color, n: int) -> void:
	for i in n:
		if sparks.size() > 300:
			sparks.pop_front()
		var v := Vector2.from_angle(randf() * TAU) * randf_range(60, 260)
		sparks.append({"p": p, "v": v, "life": randf_range(0.25, 0.6), "c": col})

func ripple(p: Vector2, r: float, col: Color) -> void:
	ripples.append({"p": p, "r": 0.0, "max": r, "c": col})

func _process(delta: float) -> void:
	for b in bubbles:
		b["life"] -= delta
		b["v"] = (b["v"] as Vector2).lerp(Vector2(0, -45), delta * 1.5)
		b["p"] += b["v"] * delta + Vector2(sin(b["life"] * 9.0) * 0.3, 0)
	bubbles = bubbles.filter(func(b): return b["life"] > 0.0)
	for s in sparks:
		s["life"] -= delta
		s["v"] *= 0.9
		s["p"] += s["v"] * delta
	sparks = sparks.filter(func(s): return s["life"] > 0.0)
	for r in ripples:
		r["r"] += delta * 420.0
	ripples = ripples.filter(func(r): return r["r"] < r["max"])
	queue_redraw()

func _draw() -> void:
	for b in bubbles:
		var a: float = clamp(b["life"] / b["max"], 0.0, 1.0)
		var vis := 0.35
		if dive:
			vis = max(vis, dive.light_at(b["p"]))
		draw_arc(b["p"], b["r"], 0, TAU, 8, Color(0.7, 0.95, 1.0, a * 0.7 * vis), 1.0)
	for s in sparks:
		var c: Color = s["c"]
		c.a = clamp(s["life"] * 2.5, 0.0, 1.0)
		draw_line(s["p"], s["p"] - (s["v"] as Vector2) * 0.04, c, 2.0)
	for r in ripples:
		var k: float = r["r"] / r["max"]
		var c2: Color = r["c"]
		c2.a = (1.0 - k) * 0.6
		draw_arc(r["p"], r["r"], 0, TAU, 32, c2, 1.5)
