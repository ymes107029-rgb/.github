class_name Art
extends RefCounted
## 所有角色的向量繪圖（植物、害蟲、稻草人、刺蝟），全部用程式即時繪製並帶動畫。

const OUTLINE := Color("3b2c1e")

static var _glow_tex: Texture2D


static func glow_texture() -> Texture2D:
	## 柔和的放射狀光暈貼圖（白色中心→透明），供光影與粒子使用
	if _glow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_glow_tex = gt
	return _glow_tex


static func glow(ci: CanvasItem, pos: Vector2, radius: float, color: Color) -> void:
	ci.draw_texture_rect(glow_texture(), Rect2(pos - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


static func star(ci: CanvasItem, pos: Vector2, r: float, color: Color, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(pos + Vector2.from_angle(rot + TAU * i / 10.0 - PI / 2) * rr)
	ci.draw_colored_polygon(pts, color)


static func _eyes(ci: CanvasItem, p: Vector2, gap := 6.0, r := 3.2, look := Vector2.ZERO, blink := false) -> void:
	for sx in [-1.0, 1.0]:
		var e := p + Vector2(gap * sx, 0)
		if blink:
			ci.draw_line(e + Vector2(-r, 0), e + Vector2(r, 0), OUTLINE, 2.0)
		else:
			ci.draw_circle(e, r + 1.2, Color.WHITE)
			ci.draw_circle(e + look * 1.2, r * 0.75, OUTLINE)
			ci.draw_circle(e + look * 1.2 + Vector2(-0.8, -1.0), r * 0.3, Color.WHITE)


static func _blob(ci: CanvasItem, center: Vector2, radii: Vector2, color: Color, segs := 20, wobble := 0.0, t := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in segs:
		var a := TAU * i / segs
		var w := 1.0 + wobble * sin(a * 3.0 + t * 3.0)
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y) * w)
	ci.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	ci.draw_polyline(pts, OUTLINE, 2.0, true)


static func _pot(ci: CanvasItem, y := 10.0, color := Color("c8714a")) -> void:
	var pts := PackedVector2Array([Vector2(-15, y), Vector2(15, y), Vector2(11, y + 16), Vector2(-11, y + 16)])
	ci.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	ci.draw_polyline(pts, OUTLINE, 2.0)
	ci.draw_rect(Rect2(-17, y - 4, 34, 6), color.lightened(0.12))
	ci.draw_rect(Rect2(-17, y - 4, 34, 6), OUTLINE, false, 2.0)


static func _leaf(ci: CanvasItem, base: Vector2, dir: float, length: float, color: Color) -> void:
	var tip := base + Vector2.from_angle(dir) * length
	var side := Vector2.from_angle(dir + PI / 2) * length * 0.32
	var mid := (base + tip) / 2
	var pts := PackedVector2Array([base, mid + side, tip, mid - side])
	ci.draw_colored_polygon(pts, color)
	pts.append(base)
	ci.draw_polyline(pts, OUTLINE, 1.6)


static func level_marks(ci: CanvasItem, level: int) -> void:
	for i in level - 1:
		var x := -6.0 * (level - 2) + i * 12.0
		ci.draw_circle(Vector2(x, 30), 4.5, Color("f2c14e"))
		ci.draw_arc(Vector2(x, 30), 4.5, 0, TAU, 12, OUTLINE, 1.5)


# ------------------------------------------------------------------ 植物

static func draw_plant(ci: CanvasItem, id: String, pos: Vector2, t: float, level := 1, anim := 0.0, s := 1.0) -> void:
	## anim：0~1 的攻擊動作強度
	var grow := s * (1.0 + 0.07 * (level - 1))
	ci.draw_set_transform(pos, 0.0, Vector2(grow, grow))
	var sway := sin(t * 2.0 + pos.x * 0.05) * 0.06
	var blink := fmod(t + pos.x * 0.13, 4.0) < 0.12
	match id:
		"hedge":
			var c := Color("4f8a34")
			_blob(ci, Vector2(0, 6), Vector2(28, 22), c.darkened(0.15))
			_blob(ci, Vector2(-12, -2), Vector2(16, 14), c)
			_blob(ci, Vector2(12, -4), Vector2(16, 15), c.lightened(0.08))
			_blob(ci, Vector2(0, -10), Vector2(15, 13), c.lightened(0.15))
			for i in 7:
				var a := TAU * i / 7.0 + 0.3
				var p := Vector2(cos(a) * 22, sin(a) * 16 + 2)
				ci.draw_line(p, p * 1.18, Color("2e5420"), 2.0)
			ci.draw_circle(Vector2(-8, -6), 3.0, Color("d9534f"))
			ci.draw_circle(Vector2(9, 4), 3.0, Color("d9534f"))
		"pine":
			_pot(ci)
			ci.draw_line(Vector2(0, 8), Vector2(0, -2), Color("4f8a34"), 4.0)
			_leaf(ci, Vector2(0, 4), PI + 0.4 + sway, 14, Color("6aa84f"))
			_leaf(ci, Vector2(0, 4), -0.4 + sway, 14, Color("6aa84f"))
			var lean := -anim * 5.0
			var hc := Vector2(lean, -14)
			_blob(ci, hc, Vector2(13, 16), Color("a0673a"))
			for row in 3:
				for col in 3:
					var p := hc + Vector2(-7 + col * 7 + (row % 2) * 3.5, -9 + row * 7)
					ci.draw_arc(p, 4.0, 0.2, PI - 0.2, 6, Color("6e4423"), 1.6)
			_eyes(ci, hc + Vector2(0, 2), 5.0, 3.0, Vector2(0.6, 0), blink)
			ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-4, -16), hc + Vector2(4, -16), hc + Vector2(0, -24)]), Color("6aa84f"))
		"cactus":
			_pot(ci, 10.0, Color("d6894f"))
			var spike := 3.0 + anim * 6.0
			var body := Color("4fae6a")
			ci.draw_set_transform(pos, 0.0, Vector2(grow * (1.0 + anim * 0.1), grow * (1.0 - anim * 0.08)))
			_blob(ci, Vector2(0, -8), Vector2(13, 20), body)
			_blob(ci, Vector2(-16, -8), Vector2(5, 9), body.darkened(0.05))
			_blob(ci, Vector2(16, -12), Vector2(5, 9), body.darkened(0.05))
			ci.draw_line(Vector2(0, -26), Vector2(0, 10), body.darkened(0.25), 1.5)
			for i in 10:
				var a := TAU * i / 10.0
				var p := Vector2(0, -8) + Vector2(cos(a) * 13, sin(a) * 20)
				ci.draw_line(p, p + Vector2(cos(a), sin(a)) * spike, Color("f4efd6"), 1.6)
			_eyes(ci, Vector2(0, -10), 5.0, 2.8, Vector2.ZERO, blink)
			for k in 5:
				var a2 := TAU * k / 5.0 + t
				ci.draw_circle(Vector2(0, -28) + Vector2(cos(a2), sin(a2)) * 4.5, 3.2, Color("f78fb3"))
			ci.draw_circle(Vector2(0, -28), 2.5, Color("f2c14e"))
		"frost":
			_pot(ci, 10.0, Color("8aa3b8"))
			ci.draw_line(Vector2(0, 8), Vector2(0, -18), Color("4f8a34"), 3.0)
			_leaf(ci, Vector2(0, 2), PI + 0.5, 12, Color("6aa84f"))
			_leaf(ci, Vector2(0, -6), -0.5, 12, Color("6aa84f"))
			var ring := sin(t * 3.0) * 0.25 + anim * sin(t * 30.0) * 0.5
			for b in [-1.0, 1.0]:
				var hang := Vector2(0, -18) + Vector2(b * 10, 2)
				ci.draw_line(Vector2(0, -18), hang, Color("4f8a34"), 2.0)
				ci.draw_set_transform(pos + hang * grow, ring * b, Vector2(grow, grow))
				var bell := PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(9, 14), Vector2(-9, 14)])
				ci.draw_colored_polygon(bell, Color("a8dcf7"))
				bell.append(bell[0])
				ci.draw_polyline(bell, OUTLINE, 1.6)
				ci.draw_circle(Vector2(0, 15), 2.5, Color("e8f6ff"))
				ci.draw_set_transform(pos, 0.0, Vector2(grow, grow))
			_blob(ci, Vector2(0, -24), Vector2(9, 8), Color("cfeeff"))
			_eyes(ci, Vector2(0, -24), 4.0, 2.4, Vector2.ZERO, blink)
		"chili":
			_pot(ci)
			var squash := 1.0 + anim * 0.15
			ci.draw_set_transform(pos, sway * 0.5, Vector2(grow / squash, grow * squash))
			var pts := PackedVector2Array()
			for i in 16:
				var a := TAU * i / 16.0
				var r := Vector2(11, 22)
				var p := Vector2(cos(a) * r.x, sin(a) * r.y - 8)
				if p.y > 4:
					p.x *= 0.6
				pts.append(p)
			ci.draw_colored_polygon(pts, Color("e5483b"))
			pts.append(pts[0])
			ci.draw_polyline(pts, OUTLINE, 2.0)
			ci.draw_line(Vector2(-5, -22), Vector2(-6, -4), Color(1, 1, 1, 0.5), 2.5)
			_leaf(ci, Vector2(0, -28), PI + 0.6, 9, Color("4f8a34"))
			_leaf(ci, Vector2(0, -28), -0.6, 9, Color("4f8a34"))
			var fl := 1.0 + sin(t * 12.0) * 0.15 + anim * 0.6
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-6, -30), Vector2(6, -30), Vector2(0, -30 - 14 * fl)]), Color("f2a33a"))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-3, -30), Vector2(3, -30), Vector2(0, -30 - 8 * fl)]), Color("ffe066"))
			# 生氣的眉毛
			ci.draw_line(Vector2(-9, -15), Vector2(-3, -12), OUTLINE, 2.0)
			ci.draw_line(Vector2(9, -15), Vector2(3, -12), OUTLINE, 2.0)
			_eyes(ci, Vector2(0, -9), 5.0, 2.6, Vector2.ZERO, blink)
		"bee":
			_pot(ci, 10.0, Color("e0a84a"))
			ci.draw_line(Vector2(0, 8), Vector2(0, -10), Color("4f8a34"), 3.0)
			_leaf(ci, Vector2(0, 2), PI + 0.3 + sway, 13, Color("6aa84f"))
			var spin := t * 0.4
			for i in 8:
				var a := TAU * i / 8.0 + spin
				var pc := Vector2(0, -16) + Vector2(cos(a), sin(a)) * 11
				_blob(ci, pc, Vector2(7, 7), Color("f5c842"), 10)
			ci.draw_circle(Vector2(0, -16), 9.0, Color("8a5a2b"))
			ci.draw_arc(Vector2(0, -16), 9.0, 0, TAU, 16, OUTLINE, 2.0)
			_eyes(ci, Vector2(0, -17), 4.0, 2.4, Vector2.ZERO, blink)
		"mushroom":
			var rec := anim * 4.0
			ci.draw_rect(Rect2(-9, -6 + rec, 18, 26), Color("f4ead2"))
			ci.draw_rect(Rect2(-9, -6 + rec, 18, 26), OUTLINE, false, 2.0)
			var cap := PackedVector2Array()
			for i in 17:
				var a := PI + PI * i / 16.0
				cap.append(Vector2(cos(a) * 26, sin(a) * 22 - 4 + rec))
			cap.append(Vector2(26, 2 + rec))
			cap.append(Vector2(-26, 2 + rec))
			ci.draw_colored_polygon(cap, Color("c94f6d"))
			cap.append(cap[0])
			ci.draw_polyline(cap, OUTLINE, 2.0)
			for d in [Vector2(-12, -12), Vector2(6, -18), Vector2(14, -6), Vector2(-2, -6)]:
				ci.draw_circle(d + Vector2(0, rec), 4.0, Color("fff4e6"))
			ci.draw_circle(Vector2(0, -24 + rec), 4.0, Color("6b2a3a"))
			_eyes(ci, Vector2(0, 8 + rec), 4.0, 2.4, Vector2.ZERO, blink)
		"flytrap":
			_pot(ci, 10.0, Color("7a8a5a"))
			ci.draw_line(Vector2(0, 8), Vector2(0, -6), Color("4f8a34"), 4.0)
			_leaf(ci, Vector2(0, 4), PI + 0.3, 14, Color("6dbb3c"))
			_leaf(ci, Vector2(0, 4), -0.3, 14, Color("6dbb3c"))
			var open := 0.55 + sin(t * 1.5) * 0.1 - anim * 0.5
			for sgn in [-1.0, 1.0]:
				var ang: float = -PI / 2 + sgn * open
				ci.draw_set_transform(pos + Vector2(0, -6) * grow, ang + PI / 2, Vector2(grow, grow))
				var jaw := PackedVector2Array()
				for i in 9:
					var a := PI * i / 8.0
					jaw.append(Vector2(sgn * sin(a) * 15, -cos(a) * 12 - 12))
				ci.draw_colored_polygon(jaw, Color("6dbb3c"))
				ci.draw_colored_polygon(PackedVector2Array([jaw[1] * 0.8, jaw[4] * 0.7, jaw[7] * 0.8, Vector2(0, -12)]), Color("e86a8a"))
				jaw.append(jaw[0])
				ci.draw_polyline(jaw, OUTLINE, 2.0)
				for i in 5:
					var a := PI * (i + 0.5) / 5.0
					var p := Vector2(sgn * sin(a) * 15, -cos(a) * 12 - 12)
					ci.draw_line(p, p + Vector2(sgn * 5, 0), Color("fffbe8"), 2.0)
			ci.draw_set_transform(pos, 0.0, Vector2(grow, grow))
		"moon":
			var glow := 0.5 + 0.5 * sin(t * 2.0)
			ci.draw_circle(Vector2(0, -12), 30.0, Color(0.85, 0.82, 1.0, 0.12 + glow * 0.1))
			_pot(ci, 10.0, Color("5a5a8a"))
			ci.draw_line(Vector2(0, 8), Vector2(0, -8), Color("4f8a34"), 3.0)
			for i in 10:
				var a := TAU * i / 10.0 + t * 0.2
				var tip := Vector2(0, -14) + Vector2(cos(a), sin(a)) * (18 + anim * 4)
				_leaf(ci, Vector2(0, -14), a, 18 + anim * 4, Color("f4f1ff"))
				ci.draw_circle(tip, 1.5, Color("c9b8ff"))
			ci.draw_circle(Vector2(0, -14), 6.0, Color("fff6b0"))
			_eyes(ci, Vector2(0, -14), 3.5, 2.0, Vector2.ZERO, blink)
	ci.draw_set_transform(pos, 0.0, Vector2(s, s))
	level_marks(ci, level)
	ci.draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------------ 害蟲

static func draw_bug(ci: CanvasItem, id: String, pos: Vector2, facing: float, t: float, s := 1.0, tint := Color.WHITE, surfaced := true, rot := 0.0, squash := 1.0) -> void:
	## facing：1 朝右、-1 朝左；squash 讓受擊時壓扁彈跳
	var flip := 1.0 if facing >= 0 else -1.0
	ci.draw_set_transform(pos, rot, Vector2(s * flip / squash, s * squash))
	var walk := sin(t * 14.0)
	var c: Color = Data.ENEMIES[id].color * tint
	match id:
		"aphid":
			for i in 3:
				var lx := -5.0 + i * 5.0
				ci.draw_line(Vector2(lx, 4), Vector2(lx + walk * 2.5 * (1 if i % 2 == 0 else -1), 11), OUTLINE, 1.6)
			_blob(ci, Vector2(0, 0), Vector2(11, 8), c)
			ci.draw_circle(Vector2(8, -2), 5.0, c.lightened(0.15))
			ci.draw_arc(Vector2(8, -2), 5.0, 0, TAU, 10, OUTLINE, 1.5)
			ci.draw_line(Vector2(10, -6), Vector2(16, -12 + walk), OUTLINE, 1.3)
			ci.draw_circle(Vector2(10, -3), 1.6, OUTLINE)
		"ant":
			for i in 3:
				var lx := -3.0 + i * 4.0
				var w := walk * (1 if i % 2 == 0 else -1)
				ci.draw_line(Vector2(lx, 0), Vector2(lx + w * 3 - 3, 8), OUTLINE, 1.5)
				ci.draw_line(Vector2(lx, 0), Vector2(lx - w * 3 + 3, 8), OUTLINE, 1.5)
			ci.draw_circle(Vector2(-8, 0), 5.5, c)
			ci.draw_circle(Vector2(0, -1), 3.5, c)
			ci.draw_circle(Vector2(7, -2), 4.5, c)
			ci.draw_line(Vector2(9, -5), Vector2(14, -11), OUTLINE, 1.3)
			ci.draw_circle(Vector2(9, -3), 1.3, Color.WHITE)
		"snail":
			var stretch := 1.0 + sin(t * 4.0) * 0.06
			var body := PackedVector2Array([Vector2(-16, 10), Vector2(18 * stretch, 10), Vector2(16 * stretch, 2), Vector2(-12, 4)])
			ci.draw_colored_polygon(body, Color("e8d2a0") * tint)
			body.append(body[0])
			ci.draw_polyline(body, OUTLINE, 1.8)
			ci.draw_line(Vector2(14 * stretch, 3), Vector2(18 * stretch, -10), OUTLINE, 1.6)
			ci.draw_line(Vector2(12 * stretch, 3), Vector2(13 * stretch, -9), OUTLINE, 1.6)
			ci.draw_circle(Vector2(18 * stretch, -10), 2.2, OUTLINE)
			ci.draw_circle(Vector2(-2, -4), 13.0, c)
			ci.draw_arc(Vector2(-2, -4), 13.0, 0, TAU, 20, OUTLINE, 2.0)
			var prev := Vector2(-2, -4)
			for i in 24:
				var a := i * 0.45
				var r := 1.0 + i * 0.45
				var p := Vector2(-2, -4) + Vector2(cos(a), sin(a)) * r
				ci.draw_line(prev, p, c.darkened(0.4), 1.8)
				prev = p
		"beetle":
			for i in 3:
				var lx := -8.0 + i * 8.0
				var w := walk * (1 if i % 2 == 0 else -1)
				ci.draw_line(Vector2(lx, 4), Vector2(lx + w * 4, 14), OUTLINE, 2.2)
			_blob(ci, Vector2(-2, 0), Vector2(17, 12), c)
			ci.draw_line(Vector2(-2, -12), Vector2(-2, 12), c.lightened(0.3), 1.5)
			ci.draw_arc(Vector2(-6, -3), 7.0, PI * 1.1, PI * 1.5, 6, Color(1, 1, 1, 0.45), 2.5)
			ci.draw_circle(Vector2(14, -2), 7.0, c.darkened(0.2))
			var horn := PackedVector2Array([Vector2(16, -6), Vector2(28, -18), Vector2(25, -20), Vector2(20, -12), Vector2(14, -8)])
			ci.draw_colored_polygon(horn, c.darkened(0.3))
			ci.draw_circle(Vector2(17, -3), 1.8, Color("ffd34e"))
		"moth", "butterfly":
			var flap := absf(sin(t * (16.0 if id == "butterfly" else 11.0)))
			var wc := c
			for side in [-1.0, 1.0]:
				var wing := PackedVector2Array([Vector2(0, 0), Vector2(-14, -16 * flap * side - 2 * side), Vector2(-20, -6 * side), Vector2(-6, 6 * side)])
				if side < 0:
					wing = PackedVector2Array([Vector2(0, 0), Vector2(8, -18 * flap), Vector2(14, -10 * flap), Vector2(4, 4)])
				ci.draw_colored_polygon(wing, wc if side > 0 else wc.lightened(0.15))
				wing.append(wing[0])
				ci.draw_polyline(wing, OUTLINE, 1.5)
			ci.draw_line(Vector2(-10, 0), Vector2(10, 0), OUTLINE, 4.0)
			ci.draw_circle(Vector2(10, 0), 3.0, OUTLINE)
			ci.draw_line(Vector2(11, -2), Vector2(16, -9), OUTLINE, 1.2)
			if id == "moth":
				ci.draw_circle(Vector2(4, -9 * flap), 2.5, Color("fff0a8"))
		"mole":
			if not surfaced:
				var bump := absf(sin(t * 8.0)) * 3.0
				_blob(ci, Vector2(0, 6), Vector2(16, 8 + bump), Color("8a6a4a") * tint, 14)
				for i in 4:
					var dp := Vector2(sin(t * 9.0 + i * 1.7) * 14, -absf(cos(t * 7.0 + i)) * 10)
					ci.draw_circle(dp, 2.2, Color("6a4a32"))
			else:
				_blob(ci, Vector2(0, 8), Vector2(18, 7), Color("8a6a4a"), 12)
				_blob(ci, Vector2(0, -2), Vector2(14, 13), c)
				ci.draw_circle(Vector2(10, 0), 4.0, Color("f49ab0"))
				ci.draw_line(Vector2(2, -6), Vector2(6, -6), OUTLINE, 2.0)
				for k in 3:
					ci.draw_line(Vector2(-10 + k * 4, 8), Vector2(-12 + k * 4, 14), Color("f4e0c0"), 2.0)
		"caterpillar":
			for i in 5:
				var x := -16.0 + i * 8.0
				var y := sin(t * 8.0 - i * 0.9) * 3.0
				ci.draw_circle(Vector2(x, y), 7.0 if i < 4 else 8.0, c if i % 2 == 0 else c.darkened(0.12))
				ci.draw_arc(Vector2(x, y), 7.0 if i < 4 else 8.0, 0, TAU, 12, OUTLINE, 1.5)
				ci.draw_line(Vector2(x, y + 6), Vector2(x, y + 10), OUTLINE, 1.5)
			var hy := sin(t * 8.0 - 4 * 0.9) * 3.0
			ci.draw_circle(Vector2(18, hy - 2), 1.8, OUTLINE)
			ci.draw_line(Vector2(16, hy - 7), Vector2(19, hy - 13), OUTLINE, 1.3)
		"locust_king":
			ci.draw_line(Vector2(-6, 6), Vector2(-24, -14 + walk * 3), OUTLINE, 3.0)
			ci.draw_line(Vector2(-24, -14 + walk * 3), Vector2(-30, 14), OUTLINE, 3.0)
			for i in 2:
				ci.draw_line(Vector2(4 + i * 8, 8), Vector2(4 + i * 8 + walk * 4, 20), OUTLINE, 2.5)
			_blob(ci, Vector2(-4, 0), Vector2(30, 12), c)
			var wing := PackedVector2Array([Vector2(-20, -6), Vector2(18, -10), Vector2(-26, -16)])
			ci.draw_colored_polygon(wing, Color(0.85, 0.8, 0.5, 0.8))
			_blob(ci, Vector2(26, -4), Vector2(11, 12), c.lightened(0.1))
			ci.draw_circle(Vector2(30, -7), 3.5, Color("d9534f"))
			ci.draw_line(Vector2(30, -14), Vector2(42, -30), OUTLINE, 2.0)
			var crown := PackedVector2Array([Vector2(18, -15), Vector2(34, -15), Vector2(36, -27), Vector2(31, -20), Vector2(26, -29), Vector2(21, -20), Vector2(16, -27)])
			ci.draw_colored_polygon(crown, Color("f2c14e"))
			crown.append(crown[0])
			ci.draw_polyline(crown, OUTLINE, 1.6)
		"moth_queen":
			var flap2 := absf(sin(t * 6.0))
			for side in [-1.0, 1.0]:
				var w2 := PackedVector2Array([Vector2(0, 0), Vector2(-30, -40 * flap2 * side - 6 * side), Vector2(-44, -10 * side), Vector2(-12, 14 * side)])
				ci.draw_colored_polygon(w2, c if side > 0 else c.lightened(0.2))
				w2.append(w2[0])
				ci.draw_polyline(w2, OUTLINE, 2.0)
				ci.draw_circle(Vector2(-24, -14 * side * flap2), 6.0, Color("e8e4ff"))
				ci.draw_circle(Vector2(-24, -14 * side * flap2), 3.0, Color("6a4ac0"))
			ci.draw_line(Vector2(-22, 0), Vector2(22, 0), OUTLINE, 9.0)
			ci.draw_circle(Vector2(22, 0), 8.0, c.darkened(0.3))
			ci.draw_circle(Vector2(25, -2), 2.5, Color("ff6a8a"))
			var crown2 := PackedVector2Array([Vector2(14, -8), Vector2(30, -8), Vector2(32, -20), Vector2(27, -13), Vector2(22, -22), Vector2(17, -13), Vector2(12, -20)])
			ci.draw_colored_polygon(crown2, Color("c9b8ff"))
	ci.draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------------ 稻草人與其他

static func draw_scarecrow(ci: CanvasItem, pos: Vector2, t: float, golden := false, hurt := 0.0, dance := 0.0, s := 1.0) -> void:
	var sway := sin(t * 1.5) * 0.05 + sin(t * 10.0) * hurt * 0.25 + sin(t * 8.0) * dance * 0.35
	ci.draw_set_transform(pos, sway, Vector2(s, s))
	var wood := Color("8a5a2b")
	var shirt := Color("f2c14e") if golden else Color("5b8fc9")
	var hat := Color("f7d774") if golden else Color("d9b26a")
	ci.draw_line(Vector2(0, 30), Vector2(0, -20), wood, 6.0)
	ci.draw_line(Vector2(-26, -4), Vector2(26, -4), wood, 5.0)
	var body := PackedVector2Array([Vector2(-14, -10), Vector2(14, -10), Vector2(18, 18), Vector2(-18, 18)])
	ci.draw_colored_polygon(body, shirt)
	body.append(body[0])
	ci.draw_polyline(body, OUTLINE, 2.0)
	ci.draw_rect(Rect2(-6, 2, 8, 8), Color("d9534f") if not golden else Color("fff0b0"))
	for sx in [-1.0, 1.0]:
		for k in 3:
			ci.draw_line(Vector2(26 * sx, -4), Vector2(32 * sx, -8 + k * 5), Color("e8c36a"), 2.0)
		ci.draw_line(Vector2(-6 + k_or(sx), 18), Vector2(-8 + k_or(sx), 26), Color("e8c36a"), 2.0)
	ci.draw_circle(Vector2(0, -22), 12.0, Color("f0dcae"))
	ci.draw_arc(Vector2(0, -22), 12.0, 0, TAU, 18, OUTLINE, 2.0)
	if hurt > 0.3:
		for sx in [-1.0, 1.0]:
			ci.draw_line(Vector2(4 * sx - 2, -26), Vector2(4 * sx + 2, -22), OUTLINE, 2.0)
			ci.draw_line(Vector2(4 * sx + 2, -26), Vector2(4 * sx - 2, -22), OUTLINE, 2.0)
	else:
		ci.draw_circle(Vector2(-4, -23), 2.0, OUTLINE)
		ci.draw_circle(Vector2(4, -23), 2.0, OUTLINE)
	ci.draw_arc(Vector2(0, -19), 4.0, 0.3, PI - 0.3, 8, OUTLINE, 1.6)
	ci.draw_circle(Vector2(-7, -19), 2.0, Color(1, 0.5, 0.5, 0.6))
	ci.draw_circle(Vector2(7, -19), 2.0, Color(1, 0.5, 0.5, 0.6))
	var brim := PackedVector2Array([Vector2(-20, -30), Vector2(20, -30), Vector2(14, -34), Vector2(-14, -34)])
	ci.draw_colored_polygon(brim, hat)
	var top := PackedVector2Array([Vector2(-10, -33), Vector2(10, -33), Vector2(6, -44), Vector2(-6, -44)])
	ci.draw_colored_polygon(top, hat.darkened(0.08))
	ci.draw_rect(Rect2(-9, -37, 18, 3), Color("d9534f"))
	if golden:
		for i in 4:
			var a := t * 2.0 + i * PI / 2
			ci.draw_circle(Vector2(cos(a) * 30, -10 + sin(a) * 20), 2.0, Color(1, 0.95, 0.5, 0.9))
	ci.draw_set_transform(Vector2.ZERO)


static func k_or(sx: float) -> float:
	return 10.0 if sx > 0 else 0.0


static func draw_hedgehog(ci: CanvasItem, pos: Vector2, t: float, facing := 1.0, s := 1.0) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2(s * facing, s))
	var hop := absf(sin(t * 10.0)) * 3.0
	for i in 11:
		var a := PI + PI * i / 10.0
		var p := Vector2(cos(a) * 14, sin(a) * 12 - hop)
		ci.draw_colored_polygon(PackedVector2Array([p * 0.6, p * 1.45 + Vector2(-2, 0), p * 0.8 + Vector2(4, 0)]), Color("6a4a32"))
	_blob(ci, Vector2(0, -hop), Vector2(15, 11), Color("8a6a4a"), 14)
	_blob(ci, Vector2(13, 2 - hop), Vector2(8, 6), Color("e8d2b0"), 10)
	ci.draw_circle(Vector2(20, 1 - hop), 2.5, OUTLINE)
	ci.draw_circle(Vector2(12, -1 - hop), 1.8, OUTLINE)
	ci.draw_circle(Vector2(6, 2 - hop), 2.0, Color(1, 0.5, 0.5, 0.6))
	ci.draw_set_transform(Vector2.ZERO)


static func draw_bee(ci: CanvasItem, pos: Vector2, t: float, facing := 1.0) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2(facing, 1))
	var flap := absf(sin(t * 40.0))
	ci.draw_circle(Vector2(-1, -5 - flap * 2), 4.0, Color(1, 1, 1, 0.7))
	ci.draw_circle(Vector2(3, -5 - flap * 2), 3.5, Color(1, 1, 1, 0.7))
	_blob(ci, Vector2.ZERO, Vector2(7, 5), Color("f5c842"), 10)
	ci.draw_line(Vector2(-2, -4), Vector2(-2, 4), OUTLINE, 2.0)
	ci.draw_line(Vector2(2, -4), Vector2(2, 4), OUTLINE, 2.0)
	ci.draw_circle(Vector2(5, -1), 1.3, OUTLINE)
	ci.draw_set_transform(Vector2.ZERO)


static func draw_seed_icon(ci: CanvasItem, pos: Vector2, t: float, s := 1.0) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2(s, s))
	var g := 0.5 + 0.5 * sin(t * 3.0)
	ci.draw_circle(Vector2.ZERO, 16.0, Color(0.8, 0.9, 1.0, 0.15 + g * 0.15))
	_blob(ci, Vector2.ZERO, Vector2(7, 10), Color("bfe3ff").lerp(Color.WHITE, g * 0.5), 14)
	ci.draw_line(Vector2(0, -8), Vector2(0, 8), Color("7aa8d8"), 1.5)
	ci.draw_set_transform(Vector2.ZERO)
