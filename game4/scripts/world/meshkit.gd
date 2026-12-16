class_name MeshKit
extends RefCounted
## 低多邊形網格工具：把方塊、圓柱、圓錐、球體等加入同一個 SurfaceTool（平面著色＋頂點色）。
## 三角形以「從外面看是逆時針」傳入，內部轉成 Godot 的正面順序。

var st := SurfaceTool.new()
var xf := Transform3D.IDENTITY

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	a = xf * a
	b = xf * b
	c = xf * c
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(c)
	st.set_normal(n)
	st.add_vertex(b)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	tri(a, b, c, col)
	tri(a, c, d, col)

## 中心在 center 的方塊
func box(center: Vector3, size: Vector3, col: Color, top_col = null) -> void:
	var h := size * 0.5
	var p := [
		center + Vector3(-h.x, -h.y, -h.z), center + Vector3(h.x, -h.y, -h.z),
		center + Vector3(h.x, -h.y, h.z), center + Vector3(-h.x, -h.y, h.z),
		center + Vector3(-h.x, h.y, -h.z), center + Vector3(h.x, h.y, -h.z),
		center + Vector3(h.x, h.y, h.z), center + Vector3(-h.x, h.y, h.z),
	]
	var tc: Color = top_col if top_col != null else col
	quad(p[4], p[7], p[6], p[5], tc)              # 上
	quad(p[0], p[1], p[2], p[3], col.darkened(0.3)) # 下
	quad(p[3], p[2], p[6], p[7], col)             # +z
	quad(p[1], p[0], p[4], p[5], col.darkened(0.08)) # -z
	quad(p[2], p[1], p[5], p[6], col.darkened(0.04)) # +x
	quad(p[0], p[3], p[7], p[4], col.darkened(0.12)) # -x

## 底部中心在 base、沿 +Y 的圓柱（r2 = 0 即圓錐）
func cylinder(base: Vector3, r1: float, r2: float, h: float, segs: int, col: Color, caps: bool = true, top_col = null) -> void:
	var tc: Color = top_col if top_col != null else col
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var b0 := base + Vector3(cos(a0) * r1, 0, sin(a0) * r1)
		var b1 := base + Vector3(cos(a1) * r1, 0, sin(a1) * r1)
		var t0 := base + Vector3(cos(a0) * r2, h, sin(a0) * r2)
		var t1 := base + Vector3(cos(a1) * r2, h, sin(a1) * r2)
		var shade := col.darkened(0.12 * (0.5 + 0.5 * sin(a0 + 0.8)))
		if r2 > 0.001:
			quad(b0, t0, t1, b1, shade)
		else:
			tri(b0, base + Vector3(0, h, 0), b1, shade)
		if caps:
			if r2 > 0.001:
				tri(t0, base + Vector3(0, h, 0), t1, tc)
			tri(b1, base, b0, col.darkened(0.3))

## 低面數球（經緯切分）
func sphere(center: Vector3, radius: Vector3, col: Color, rings: int = 5, segs: int = 8, col_bottom = null) -> void:
	var cb: Color = col_bottom if col_bottom != null else col.darkened(0.15)
	for r in rings:
		var v0 := PI * r / rings
		var v1 := PI * (r + 1) / rings
		for s in segs:
			var u0 := TAU * s / segs
			var u1 := TAU * (s + 1) / segs
			var p00 := center + Vector3(sin(v0) * cos(u0) * radius.x, cos(v0) * radius.y, sin(v0) * sin(u0) * radius.z)
			var p01 := center + Vector3(sin(v0) * cos(u1) * radius.x, cos(v0) * radius.y, sin(v0) * sin(u1) * radius.z)
			var p10 := center + Vector3(sin(v1) * cos(u0) * radius.x, cos(v1) * radius.y, sin(v1) * sin(u0) * radius.z)
			var p11 := center + Vector3(sin(v1) * cos(u1) * radius.x, cos(v1) * radius.y, sin(v1) * sin(u1) * radius.z)
			var c := col.lerp(cb, float(r) / max(rings - 1, 1))
			if r == 0:
				tri(p00, p11, p10, c)
			elif r == rings - 1:
				tri(p00, p01, p10, c)
			else:
				quad(p00, p01, p11, p10, c)

## 三角屋頂：中心在 base（屋頂底面中心），沿 X 方向延伸
func roof(base: Vector3, w: float, d: float, h: float, col: Color, overhang: float = 0.6) -> void:
	var hw := w * 0.5 + overhang
	var hd := d * 0.5 + overhang
	var a := base + Vector3(-hw, 0, -hd)
	var b := base + Vector3(hw, 0, -hd)
	var c := base + Vector3(hw, 0, hd)
	var e := base + Vector3(-hw, 0, hd)
	var r0 := base + Vector3(-hw, h, 0)
	var r1 := base + Vector3(hw, h, 0)
	quad(e, c, r1, r0, col)
	quad(b, a, r0, r1, col.darkened(0.12))
	tri(a, e, r0, col.darkened(0.2))
	tri(c, b, r1, col.darkened(0.2))
	quad(a, b, c, e, col.darkened(0.35))

## 一棟小屋（牆＋屋頂＋門窗），rot 為繞 Y 旋轉
func house(pos: Vector3, rot: float, w: float, d: float, h: float, wall: Color, roof_col: Color) -> void:
	var old := xf
	xf = xf * Transform3D(Basis(Vector3.UP, rot), pos)
	box(Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall)
	roof(Vector3(0, h, 0), w, d, h * 0.6, roof_col)
	box(Vector3(0, h * 0.28, d * 0.5 + 0.05), Vector3(w * 0.18, h * 0.56, 0.2), Color(0.45, 0.3, 0.2))
	box(Vector3(w * 0.28, h * 0.6, d * 0.5 + 0.05), Vector3(w * 0.16, h * 0.2, 0.2), Color(0.55, 0.75, 0.9))
	box(Vector3(-w * 0.28, h * 0.6, d * 0.5 + 0.05), Vector3(w * 0.16, h * 0.2, 0.2), Color(0.55, 0.75, 0.9))
	xf = old

## 一棵樹：style 0 圓球樹、1 尖錐松樹
func tree(pos: Vector3, size: float, style: int, leaf: Color) -> void:
	cylinder(pos, 0.45 * size, 0.3 * size, 2.6 * size, 5, Color(0.45, 0.32, 0.22), false)
	if style == 0:
		sphere(pos + Vector3(0, 3.6 * size, 0), Vector3(2.2, 2.0, 2.2) * size, leaf, 4, 7)
	else:
		cylinder(pos + Vector3(0, 1.6 * size, 0), 2.2 * size, 0.0, 3.2 * size, 7, leaf)
		cylinder(pos + Vector3(0, 3.6 * size, 0), 1.6 * size, 0.0, 2.8 * size, 7, leaf.lightened(0.08))

## 沿線段放一根方柱
func beam(p0: Vector3, p1: Vector3, t: float, col: Color) -> void:
	var d := p1 - p0
	var l := d.length()
	if l < 0.001:
		return
	var y := d / l
	var x := y.cross(Vector3.FORWARD if abs(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	var old := xf
	xf = xf * Transform3D(Basis(x, y, z), (p0 + p1) * 0.5)
	box(Vector3.ZERO, Vector3(t, l + t * 0.5, t), col)
	xf = old

func commit(mat: Material = null) -> ArrayMesh:
	var m := st.commit()
	if mat:
		m.surface_set_material(0, mat)
	return m

static var _vc_mat: StandardMaterial3D

## 共用頂點色材質
static func vc_material() -> StandardMaterial3D:
	if _vc_mat == null:
		_vc_mat = StandardMaterial3D.new()
		_vc_mat.vertex_color_use_as_albedo = true
		_vc_mat.roughness = 0.9
		_vc_mat.metallic_specular = 0.2
	return _vc_mat
