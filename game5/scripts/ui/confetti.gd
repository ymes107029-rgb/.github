extends Control
## 彩帶與花瓣灑落（勝利、結局、標題閃光用）。

var bits: Array = []
var t := 0.0
var mode := "confetti"   # confetti / sparkle
var area := Rect2(0, 0, 1280, 720)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(self)
	if mode == "confetti":
		for i in 140:
			bits.append(_bit(true))


func _bit(burst := false) -> Dictionary:
	var cols := [Color("f78fb3"), Color("ffe066"), Color("7ec850"), Color("7ec8f0"), Color("f2a33a"), Color("c9a0ff")]
	var p := Vector2(randf() * 1280, -20.0)
	var v := Vector2(randf_range(-40, 40), randf_range(80, 200))
	if burst:
		p = Vector2(640 + randf_range(-60, 60), 330)
		v = Vector2.from_angle(randf_range(-PI * 0.95, -PI * 0.05)) * randf_range(250, 650)
	return {"p": p, "v": v, "c": cols[randi() % cols.size()], "r": randf() * TAU, "vr": randf_range(-10, 10), "s": randf_range(4, 8), "ph": randf() * TAU}


func _process(delta: float) -> void:
	t += delta
	if mode == "confetti":
		for b in bits:
			b.v.y += 260.0 * delta
			b.v.x *= 1.0 - 1.2 * delta
			b.v.y = minf(b.v.y, 160.0)
			b.p += b.v * delta + Vector2(sin(t * 3.0 + b.ph) * 30.0 * delta, 0)
			b.r += b.vr * delta
		if t < 6.0 and bits.size() < 220 and randf() < 0.5:
			bits.append(_bit())
		bits = bits.filter(func(b: Dictionary) -> bool: return b.p.y < 760)
	queue_redraw()


func _draw() -> void:
	if mode == "sparkle":
		for i in 14:
			var ph := t * 1.3 + i * 1.7
			var k := fmod(ph, 2.0) / 2.0
			var a := sin(k * PI)
			var p := area.position + Vector2(fmod(i * 137.0, area.size.x), fmod(i * 59.0, area.size.y))
			Art.star(self, p, 3.0 + 7.0 * a, Color(1, 0.98, 0.8, a), ph)
		return
	for b in bits:
		var sq := absf(cos(b.r))
		draw_set_transform(b.p, b.r * 0.3, Vector2(1.0, maxf(0.15, sq)))
		draw_rect(Rect2(-b.s, -b.s * 0.5, b.s * 2, b.s), b.c)
		draw_set_transform(Vector2.ZERO)
