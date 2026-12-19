class_name MeshKit
extends RefCounted
## 程式化 3D 建模工具：旋轉體、管狀體、起伏團塊、圓角方塊、葉片等。
## 所有幾何都帶平滑法線與頂點色，可合併成單一 ArrayMesh（每種材質一個 surface）。

static var _noise: FastNoiseLite

static func noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.frequency = 1.0
	return _noise

class Builder extends RefCounted:
	var mats: Array[Material] = []
	var surf: Dictionary = {}   # Material -> arrays dict
	var cur: Dictionary
	var xf := Transform3D.IDENTITY
	var _nb := Basis.IDENTITY
	var _stack: Array = []
	var rng := RandomNumberGenerator.new()

	func _init(seed_value: int = 1) -> void:
		rng.seed = seed_value

	# ---------- 狀態 ----------
	func use(m: Material) -> Builder:
		if not surf.has(m):
			surf[m] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
			mats.append(m)
		cur = surf[m]
		return self

	func push(local: Transform3D) -> Builder:
		_stack.append(xf)
		xf = xf * local
		_nb = xf.basis.inverse().transposed()
		return self

	func pushv(pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> Builder:
		var b := Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))
		b = b.scaled(scl)
		return push(Transform3D(b, pos))

	func pop() -> Builder:
		xf = _stack.pop_back()
		_nb = xf.basis.inverse().transposed()
		return self

	# ---------- 核心：網格 ----------
	## pts: (rows)*(cols+1) 個點；cols_wrap=true 時最後一欄與第一欄重合以便 UV 接縫。
	func grid(pts: PackedVector3Array, colors: PackedColorArray, rows: int, cols: int, uv_scale := Vector2.ONE, flip := false) -> void:
		var w := cols + 1
		var n_pts := pts.size()
		var nrm := PackedVector3Array()
		nrm.resize(n_pts)
		var idx := PackedInt32Array()
		for r in rows - 1:
			for c in cols:
				var a := r * w + c
				var b := a + 1
				var cc := a + w
				var d := cc + 1
				if flip:
					idx.append_array([a, b, cc, b, d, cc])
				else:
					idx.append_array([a, cc, b, b, cc, d])
		# 面法線累積（Godot 正面為順時針）
		for t in range(0, idx.size(), 3):
			var i0 := idx[t]
			var i1 := idx[t + 1]
			var i2 := idx[t + 2]
			var fn := (pts[i2] - pts[i0]).cross(pts[i1] - pts[i0])
			nrm[i0] += fn
			nrm[i1] += fn
			nrm[i2] += fn
		# 接縫合併
		for r in rows:
			var s := nrm[r * w] + nrm[r * w + cols]
			nrm[r * w] = s
			nrm[r * w + cols] = s
		# 極點平均
		for r in [0, rows - 1]:
			var mn := pts[r * w]
			var mx := pts[r * w]
			for c in w:
				mn = mn.min(pts[r * w + c])
				mx = mx.max(pts[r * w + c])
			if (mx - mn).length() < 0.0001:
				var s2 := Vector3.ZERO
				for c in w:
					s2 += nrm[r * w + c]
				for c in w:
					nrm[r * w + c] = s2
		var base: int = cur["v"].size()
		var v: PackedVector3Array = cur["v"]
		var n: PackedVector3Array = cur["n"]
		var uv: PackedVector2Array = cur["uv"]
		var cl: PackedColorArray = cur["c"]
		for r in rows:
			for c in w:
				var k := r * w + c
				v.append(xf * pts[k])
				var nn := nrm[k]
				n.append((_nb * (nn.normalized() if nn.length_squared() > 1e-12 else Vector3.UP)).normalized())
				uv.append(Vector2(float(c) / cols * uv_scale.x, float(r) / maxf(rows - 1, 1) * uv_scale.y))
				cl.append(colors[k] if colors.size() == n_pts else Color.WHITE)
		var ii: PackedInt32Array = cur["i"]
		for k in idx:
			ii.append(base + k)

	# 單一三角 / 四邊形（平面，無法線平滑）
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col := Color.WHITE, uv_scale := Vector2.ONE) -> void:
		# a,b,c,d 逆時針（由正面看）
		var nn := (b - a).cross(d - a).normalized()
		var base: int = cur["v"].size()
		var n_w := (_nb * nn).normalized()
		var uvs := [Vector2(0, 1), Vector2(uv_scale.x, 1), Vector2(uv_scale.x, 0), Vector2(0, 0)]
		var ps := [a, b, c, d]
		for k in 4:
			cur["v"].append(xf * ps[k])
			cur["n"].append(n_w)
			cur["uv"].append(uvs[k])
			cur["c"].append(col)
		# CW 正面：a, d, c / a, c, b  ->  對(逆時針 a,b,c,d)取反
		cur["i"].append_array([base, base + 2, base + 1, base, base + 3, base + 2])

	func tri(a: Vector3, b: Vector3, c: Vector3, col := Color.WHITE) -> void:
		var nn := (b - a).cross(c - a).normalized()
		var base: int = cur["v"].size()
		var n_w := (_nb * nn).normalized()
		var ps := [a, b, c]
		var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)]
		for k in 3:
			cur["v"].append(xf * ps[k])
			cur["n"].append(n_w)
			cur["uv"].append(uvs[k])
			cur["c"].append(col)
		cur["i"].append_array([base, base + 2, base + 1])


	## 平面著色長方體（大面積牆面、地板）。
	func box(size: Vector3, col := Color.WHITE, center := Vector3.ZERO, uv_scale := Vector2.ONE) -> void:
		var h := size * 0.5
		var c := center
		var x0 := c.x - h.x
		var x1 := c.x + h.x
		var y0 := c.y - h.y
		var y1 := c.y + h.y
		var z0 := c.z - h.z
		var z1 := c.z + h.z
		quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), col, uv_scale)
		quad(Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), col, uv_scale)
		quad(Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), col, uv_scale)
		quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), col, uv_scale)
		quad(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), col, uv_scale)
		quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), col, uv_scale)

	## 斜面板：兩個高度不同的底邊，用於屋頂（沿 X 延伸，z 為深度）。
	func slab(p0: Vector3, p1: Vector3, depth: float, thick: float, col := Color.WHITE) -> void:
		# p0,p1 為上緣兩端點；向 +Z 延伸 depth；厚度向下 thick
		var d := Vector3(0, 0, depth)
		var t := Vector3(0, -thick, 0)
		quad(p0, p1, p1 + d, p0 + d, col)
		quad(p0 + t + d, p1 + t + d, p1 + t, p0 + t, col)
		quad(p0 + t, p1 + t, p1, p0, col)
		quad(p0 + d, p1 + d, p1 + d + t, p0 + d + t, col)
		quad(p0 + d + t, p0 + t, p0, p0 + d, col)
		quad(p1 + t + d, p1 + d, p1, p1 + t, col)

	# ---------- 基本形狀 ----------
	## 旋轉體：profile = [Vector2(半徑, y), ...] 由下到上。wob 為輪廓有機擾動。
	func lathe(profile: Array, segs: int, col := Color.WHITE, col2 := Color(-1, 0, 0), wob := 0.0, wob_freq := 2.0, uv_scale := Vector2.ONE) -> void:
		var rows := profile.size()
		var pts := PackedVector3Array()
		var cols := PackedColorArray()
		var nz := MeshKit.noise()
		var seed_off := rng.randf() * 100.0
		var hmin: float = profile[0].y
		var hmax: float = profile[rows - 1].y
		for r in rows:
			var pr: Vector2 = profile[r]
			for c in segs + 1:
				var a := TAU * float(c) / segs
				var rad := pr.x
				if wob > 0.0 and rad > 0.0001:
					rad *= 1.0 + wob * nz.get_noise_3d(cos(a) * wob_freq + seed_off, pr.y * wob_freq, sin(a) * wob_freq)
				pts.append(Vector3(cos(a) * rad, pr.y, sin(a) * rad))
				if col2.r >= 0.0:
					var t := inverse_lerp(hmin, hmax, pr.y)
					cols.append(col.lerp(col2, clampf(t, 0.0, 1.0)))
				else:
					cols.append(col)
		grid(pts, cols, rows, segs, uv_scale, false)

	func cylinder(r_bot: float, r_top: float, h: float, segs := 12, col := Color.WHITE, cap := true, wob := 0.0) -> void:
		var prof: Array = []
		if cap:
			prof.append(Vector2(0.0, 0.0))
		prof.append(Vector2(r_bot, 0.0))
		prof.append(Vector2(r_top, h))
		if cap:
			prof.append(Vector2(0.0, h))
		lathe(prof, segs, col, Color(-1, 0, 0), wob)

	func cone(r: float, h: float, segs := 12, col := Color.WHITE, col2 := Color(-1, 0, 0)) -> void:
		lathe([Vector2(0, 0), Vector2(r, 0), Vector2(r * 0.5, h * 0.5), Vector2(0, h)], segs, col, col2)

	## 沿路徑的管狀體（樹枝、尾巴、四肢）。
	func tube(path: PackedVector3Array, radii: PackedFloat32Array, segs := 8, col := Color.WHITE, col2 := Color(-1, 0, 0), cap_end := true, wob := 0.0) -> void:
		var n := path.size()
		if n < 2:
			return
		var rows := n + (1 if cap_end else 0)
		var pts := PackedVector3Array()
		var cols := PackedColorArray()
		var nz := MeshKit.noise()
		var tan := (path[1] - path[0]).normalized()
		var ref := Vector3.UP if absf(tan.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		var side := tan.cross(ref).normalized()
		var up := side.cross(tan).normalized()
		for r in n:
			if r > 0:
				var t2 := (path[mini(r + 1, n - 1)] - path[r - 1]).normalized()
				# 平行傳輸
				var axis := tan.cross(t2)
				if axis.length() > 1e-5:
					var ang := tan.angle_to(t2)
					side = side.rotated(axis.normalized(), ang)
					up = up.rotated(axis.normalized(), ang)
				tan = t2
			var rad := radii[mini(r, radii.size() - 1)]
			for c in segs + 1:
				var a := TAU * float(c) / segs
				var rr := rad
				if wob > 0.0:
					rr *= 1.0 + wob * nz.get_noise_3d(cos(a) * 2.0, r * 0.7, sin(a) * 2.0)
				pts.append(path[r] + (side * cos(a) + up * sin(a)) * rr)
				if col2.r >= 0.0:
					cols.append(col.lerp(col2, float(r) / (n - 1)))
				else:
					cols.append(col)
		if cap_end:
			for c in segs + 1:
				pts.append(path[n - 1] + tan * 0.001)
				cols.append(cols[(n - 1) * (segs + 1)])
		grid(pts, cols, rows, segs, Vector2(1, maxf(1.0, path.size() * 0.3)), false)

	## 有機團塊／橢球：用於樹冠、岩石、灌木、身體。
	func blob(center: Vector3, radii: Vector3, rings := 8, segs := 12, noise_amp := 0.2, noise_freq := 1.5, col := Color.WHITE, col2 := Color(-1, 0, 0), flat_bottom := 0.0, seed_off := -1.0) -> void:
		var pts := PackedVector3Array()
		var cols := PackedColorArray()
		var nz := MeshKit.noise()
		var so := seed_off if seed_off >= 0.0 else rng.randf() * 100.0
		for r in rings + 1:
			var phi := PI * float(r) / rings
			for c in segs + 1:
				var th := TAU * float(c) / segs
				var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
				var nv := nz.get_noise_3d(d.x * noise_freq + so, d.y * noise_freq, d.z * noise_freq - so)
				var k := 1.0 + noise_amp * nv
				var p := Vector3(d.x * radii.x, d.y * radii.y, d.z * radii.z) * k
				if flat_bottom > 0.0 and p.y < -radii.y * (1.0 - flat_bottom):
					p.y = -radii.y * (1.0 - flat_bottom)
				pts.append(center + p)
				if col2.r >= 0.0:
					cols.append(col.lerp(col2, clampf(0.5 + 0.5 * nv + (d.y * 0.25), 0.0, 1.0)))
				else:
					cols.append(col)
		grid(pts, cols, rings + 1, segs, Vector2.ONE, false)

	## 圓角方塊（倒角）。size 為整體尺寸，r 為圓角半徑。
	func rbox(size: Vector3, r: float, seg := 3, col := Color.WHITE, center := Vector3.ZERO) -> void:
		var half := size * 0.5
		r = minf(r, minf(half.x, minf(half.y, half.z)) - 0.0005)
		var inner := half - Vector3(r, r, r)
		var n := seg * 2 + 2   # 每面格數
		for face in 6:
			var pts := PackedVector3Array()
			var cols := PackedColorArray()
			for i in n + 1:
				for j in n + 1:
					var u := (float(j) / n) * 2.0 - 1.0
					var v := (float(i) / n) * 2.0 - 1.0
					var p: Vector3
					match face:
						0: p = Vector3(1, v, -u)
						1: p = Vector3(-1, v, u)
						2: p = Vector3(u, 1, -v)
						3: p = Vector3(u, -1, v)
						4: p = Vector3(u, v, 1)
						_: p = Vector3(-u, v, -1)
					var q := p * half
					var inn := q.clamp(-inner, inner)
					var dir := (q - inn)
					var pos: Vector3
					if dir.length() < 1e-6:
						pos = q
					else:
						pos = inn + dir.normalized() * r
					pts.append(center + pos)
					cols.append(col)
			# 每面各自網格；面之間以共位法線平滑（共用位置法線相同於圓角範圍）
			_grid_rbox_face(pts, cols, n + 1, n, face)

	func _grid_rbox_face(pts: PackedVector3Array, cols: PackedColorArray, rows: int, cols_n: int, face: int) -> void:
		# 這裡法線直接由圓角幾何決定（以面片自身平滑），邊界處因 r>0 已足夠平順
		grid(pts, cols, rows, cols_n, Vector2.ONE, face % 2 == 1)

	## 平面薄片葉：沿 +Z 延伸，中肋折疊，彎曲。需雙面材質。
	func leaf(length: float, width: float, bend := 0.3, col := Color.WHITE, col2 := Color(-1, 0, 0), fold := 0.25, rows := 5) -> void:
		var pts := PackedVector3Array()
		var cols := PackedColorArray()
		for r in rows:
			var t := float(r) / (rows - 1)
			var wv := width * sin(PI * pow(t, 0.7)) * 0.5 + 0.0005
			var z := t * length
			var y := -bend * t * t * length
			for c in 3:
				var s := float(c - 1)  # -1,0,1
				pts.append(Vector3(s * wv, y + (fold * wv if c != 1 else 0.0), z))
				cols.append(col.lerp(col2, t) if col2.r >= 0.0 else col)
		# 以 cols=2 的網格（3 個點一列）
		grid(pts, cols, rows, 2, Vector2.ONE, true)
		# 背面，使單面材質亦可見
		var back := PackedVector3Array()
		for k in pts.size():
			back.append(pts[k])
		grid(back, cols, rows, 2, Vector2.ONE, false)

	## 花瓣：杯狀彎曲薄片，沿 +Y 向上。
	func petal(length: float, width: float, cup := 0.4, col := Color.WHITE, col2 := Color(-1, 0, 0), tilt := 0.3, rows := 4) -> void:
		var pts := PackedVector3Array()
		var cols := PackedColorArray()
		for r in rows:
			var t := float(r) / (rows - 1)
			var wv := width * (sin(PI * pow(t, 0.6)) * 0.5 + 0.02)
			for c in 3:
				var s := float(c - 1)
				var y := t * length * cos(tilt * t)
				var z := t * length * sin(tilt * t) * 1.0
				pts.append(Vector3(s * wv, y, z + cup * wv * (s * s) * 0.5))
				cols.append(col.lerp(col2, t) if col2.r >= 0.0 else col)
		grid(pts, cols, rows, 2, Vector2.ONE, true)
		grid(pts.duplicate(), cols, rows, 2, Vector2.ONE, false)

	# ---------- 輸出 ----------
	func build() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for m in mats:
			var s: Dictionary = surf[m]
			if s["v"].size() == 0:
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = s["v"]
			arrays[Mesh.ARRAY_NORMAL] = s["n"]
			arrays[Mesh.ARRAY_TEX_UV] = s["uv"]
			arrays[Mesh.ARRAY_COLOR] = s["c"]
			arrays[Mesh.ARRAY_INDEX] = s["i"]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, m)
		return mesh

	func build_instance() -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = build()
		return mi
