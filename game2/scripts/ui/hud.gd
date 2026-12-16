extends CanvasLayer
## 潛航畫面的抬頭顯示：船殼／電量、小地圖、提示、商店、錄音播放、結算面板。

var dive: Node = null
var gauges: Control
var minimap: Control
var big_map: Control
var prompt_label: Label
var hint_label: Label
var hint_time := 0.0
var toast_box: VBoxContainer
var boss_bar: Control
var shop_panel: PanelContainer
var shop_msg: Label
var shop_list: VBoxContainer
var log_panel: PanelContainer
var log_title: Label
var log_text: RichTextLabel
var log_open := false
var over_panel: PanelContainer
var fade: ColorRect
var map_img: Image
var map_tex: ImageTexture
var map_open := false
var title_label: Label
var vignette: ColorRect
var flash_rect: ColorRect
var hurt := 0.0

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Game.ui_theme
	add_child(root)

	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shaders/vignette.gdshader")
	vignette.material = sm
	root.add_child(vignette)
	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1, 1, 1, 0)
	root.add_child(flash_rect)

	gauges = GaugeDraw.new()
	gauges.hud = self
	gauges.position = Vector2(18, 16)
	gauges.size = Vector2(380, 120)
	gauges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(gauges)

	minimap = MiniMapDraw.new()
	minimap.hud = self
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-250, 16)
	minimap.size = Vector2(232, 200)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(minimap)

	big_map = BigMapDraw.new()
	big_map.hud = self
	big_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	big_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_map.visible = false
	root.add_child(big_map)

	boss_bar = BossBarDraw.new()
	boss_bar.hud = self
	boss_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_bar.position = Vector2(-300, 20)
	boss_bar.size = Vector2(600, 50)
	boss_bar.visible = false
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(boss_bar)

	prompt_label = Game.make_label("", 22, Color(1, 0.95, 0.75))
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.position = Vector2(-400, -130)
	prompt_label.size = Vector2(800, 30)
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	prompt_label.add_theme_constant_override("outline_size", 6)
	root.add_child(prompt_label)

	hint_label = Game.make_label("", 24, Color(0.7, 1.0, 0.95))
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.position = Vector2(-460, -88)
	hint_label.size = Vector2(920, 60)
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	hint_label.add_theme_constant_override("outline_size", 7)
	root.add_child(hint_label)

	toast_box = VBoxContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.position = Vector2(-300, 84)
	toast_box.size = Vector2(600, 200)
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_box)

	title_label = Game.make_label("", 44, Color(0.8, 1.0, 0.97))
	title_label.set_anchors_preset(Control.PRESET_CENTER)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.position = Vector2(-500, -120)
	title_label.size = Vector2(1000, 120)
	title_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title_label.add_theme_constant_override("outline_size", 8)
	title_label.modulate.a = 0.0
	root.add_child(title_label)

	_build_shop(root)
	_build_log(root)
	_build_over(root)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 1.0)

func setup_map(w: int, h: int) -> void:
	map_img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	map_img.fill(Color(0, 0, 0, 0))
	map_tex = ImageTexture.create_from_image(map_img)

func refresh_map() -> void:
	var tr: Terrain = dive.terrain
	if not tr.explored_dirty:
		return
	tr.explored_dirty = false
	var edge := tr.edge_color
	for y in tr.h:
		for x in tr.w:
			var i := y * tr.w + x
			if tr.explored[i] == 0:
				continue
			if tr.grid[i] == 0:
				map_img.set_pixel(x, y, Color(edge.r * 0.25, edge.g * 0.25, edge.b * 0.25, 0.9))
			else:
				var border := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < tr.w and ny < tr.h and tr.grid[ny * tr.w + nx] == 0:
						border = true
				map_img.set_pixel(x, y, Color(edge.r, edge.g, edge.b, 0.95) if border else Color(0.05, 0.08, 0.1, 0.7))
	map_tex.update(map_img)

func screen_flash(col: Color, a: float) -> void:
	flash_rect.color = Color(col.r, col.g, col.b, a)

func title(text: String) -> void:
	title_label.text = text
	var tw := create_tween()
	tw.tween_property(title_label, "modulate:a", 1.0, 0.8)
	tw.tween_interval(2.2)
	tw.tween_property(title_label, "modulate:a", 0.0, 1.2)

func toast(msg: String) -> void:
	var l := Game.make_label(msg, 21, Color(1, 0.95, 0.8))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	l.create_tween().tween_property(l, "modulate:a", 1.0, 0.25)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	toast_box.add_child(l)
	while toast_box.get_child_count() > 4:
		var old := toast_box.get_child(0)
		toast_box.remove_child(old)
		old.queue_free()
	var tw := l.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)

func hint(msg: String, dur: float = 5.0) -> void:
	if not Game.settings["show_hints"]:
		return
	hint_label.text = msg
	hint_time = dur
	hint_label.modulate.a = 1.0

func _process(delta: float) -> void:
	if dive == null:
		return
	hint_time -= delta
	hurt = max(hurt - delta * 1.6, 0.0)
	var sm := vignette.material as ShaderMaterial
	var p: Node = dive.player
	var low := 0.0
	var low_hp := 0.0
	if p and not p.dead:
		if p.energy < p.max_energy * 0.2:
			low = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		if p.hp < p.max_hp * 0.3:
			low_hp = (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)) * 0.35
	sm.set_shader_parameter("hurt", clamp(hurt + low_hp, 0.0, 1.0))
	sm.set_shader_parameter("lowbat", low)
	var vs := get_viewport().get_visible_rect().size
	sm.set_shader_parameter("aspect", vs.x / max(vs.y, 1.0))
	if flash_rect.color.a > 0.0:
		flash_rect.color.a = max(flash_rect.color.a - delta * 2.5, 0.0)
	if hint_time < 0.6:
		hint_label.modulate.a = max(hint_time / 0.6, 0.0)
	var it: Node = dive.nearest_interactable()
	prompt_label.text = it.prompt() if it and not shop_panel.visible else ""
	if Engine.get_process_frames() % 10 == 0:
		refresh_map()
	gauges.queue_redraw()
	minimap.queue_redraw()
	if big_map.visible:
		big_map.queue_redraw()
	boss_bar.visible = dive.boss != null and is_instance_valid(dive.boss) and not dive.boss.dead
	if boss_bar.visible:
		boss_bar.queue_redraw()

func toggle_map() -> void:
	big_map.visible = not big_map.visible

# ── 商店 ─────────────────────────────────────────────
func _build_shop(root: Control) -> void:
	shop_panel = PanelContainer.new()
	shop_panel.set_anchors_preset(Control.PRESET_CENTER)
	shop_panel.position = Vector2(-260, -200)
	shop_panel.size = Vector2(520, 400)
	shop_panel.visible = false
	root.add_child(shop_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	shop_panel.add_child(v)
	v.add_child(Game.make_label("寄居蟹阿殼的小舖", 30, Color(1, 0.85, 0.55)))
	v.add_child(Game.make_label("「深海裡什麼都缺，但阿殼什麼都有～」", 19, Color(0.8, 0.8, 0.75)))
	shop_list = VBoxContainer.new()
	shop_list.add_theme_constant_override("separation", 6)
	v.add_child(shop_list)
	shop_msg = Game.make_label("", 19, Color(0.7, 1.0, 0.9))
	v.add_child(shop_msg)
	v.add_child(Game.make_button("離開（Esc）", close_shop, 200))

func open_shop(m: Node) -> void:
	for c in shop_list.get_children():
		shop_list.remove_child(c)
		c.queue_free()
	for it in m.ITEMS:
		var id: String = it["id"]
		var b := Game.make_button("%s　—　%d 晶" % [it["name"], it["cost"]], func():
			shop_msg.text = m.buy(id), 460)
		shop_list.add_child(b)
	shop_msg.text = "這次潛航的共鳴晶：%d" % dive.run_crystals
	shop_panel.visible = true
	Game.pop_in(shop_panel)
	dive.player.input_enabled = false
	if shop_list.get_child_count() > 0:
		(shop_list.get_child(0) as Button).grab_focus()

func close_shop() -> void:
	shop_panel.visible = false
	dive.player.input_enabled = true

# ── 錄音播放 ─────────────────────────────────────────
func _build_log(root: Control) -> void:
	log_panel = PanelContainer.new()
	log_panel.set_anchors_preset(Control.PRESET_CENTER)
	log_panel.position = Vector2(-380, -170)
	log_panel.size = Vector2(760, 340)
	log_panel.visible = false
	log_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(log_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	log_panel.add_child(v)
	log_title = Game.make_label("", 28, Color(1, 0.8, 0.7))
	v.add_child(log_title)
	log_text = RichTextLabel.new()
	log_text.custom_minimum_size = Vector2(700, 190)
	log_text.bbcode_enabled = false
	log_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	v.add_child(log_text)
	var b := Game.make_button("關閉（E／Enter）", close_log, 220)
	v.add_child(b)

func show_log(title_text: String, body: String) -> void:
	log_title.text = "▶ " + title_text
	log_text.text = body
	log_text.visible_ratio = 0.0
	log_panel.visible = true
	Game.pop_in(log_panel)
	log_open = true
	get_tree().paused = true
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(log_text, "visible_ratio", 1.0, body.length() * 0.03)

func close_log() -> void:
	if not log_open:
		return
	log_open = false
	log_panel.visible = false
	get_tree().paused = false

func _unhandled_input(event: InputEvent) -> void:
	if log_open and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("pause")):
		if log_text.visible_ratio < 1.0:
			log_text.visible_ratio = 1.0
		else:
			close_log()
		get_viewport().set_input_as_handled()
	elif shop_panel.visible and event.is_action_pressed("pause"):
		close_shop()
		get_viewport().set_input_as_handled()

# ── 訊號中斷（失敗） ─────────────────────────────────
func _build_over(root: Control) -> void:
	over_panel = PanelContainer.new()
	over_panel.set_anchors_preset(Control.PRESET_CENTER)
	over_panel.position = Vector2(-300, -190)
	over_panel.size = Vector2(600, 380)
	over_panel.visible = false
	over_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(over_panel)

func show_game_over(lost: int, kept: int) -> void:
	for c in over_panel.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	over_panel.add_child(v)
	var t1 := Game.make_label("訊 號 中 斷", 44, Color(1, 0.45, 0.4))
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t1)
	var t2 := Game.make_label("回聲的船殼破損，母艦啟動了緊急回收纜繩。\n遺失共鳴晶 %d 個，回收 %d 個。\n（錄音與鯨歌碎片已即時上傳，不會遺失）" % [lost, kept], 20)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t2)
	var b1 := Game.make_button("重新潛航（同一區域）", func(): dive.restart_dive())
	var b2 := Game.make_button("回到母艦", func(): dive.go_base())
	var b3 := Game.make_button("回主選單", func(): Game.change_scene("res://scenes/menu.tscn"))
	for b in [b1, b2, b3]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
	over_panel.visible = true
	Game.pop_in(over_panel)
	b1.grab_focus()

func fade_out(dur: float, cb: Callable) -> void:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade, "color:a", 1.0, dur)
	tw.tween_callback(cb)

# ── 自訂繪製元件 ─────────────────────────────────────
class GaugeDraw extends Control:
	var hud: Node
	var lag := {}
	func _draw() -> void:
		var d: Node = hud.dive
		if d == null or d.player == null:
			return
		var p: Node = d.player
		var f: Font = Game.font
		draw_rect(Rect2(0, 0, 360, 112), Color(0.0, 0.03, 0.05, 0.55))
		draw_rect(Rect2(0, 0, 360, 112), Color(0.2, 0.6, 0.65, 0.5), false, 1.0)
		_bar(Vector2(12, 12), "船殼", p.hp, p.max_hp, Color(1.0, 0.45, 0.35))
		var ec := Color(0.35, 0.95, 1.0)
		if p.energy < p.max_energy * 0.2 and int(Time.get_ticks_msec() / 300) % 2 == 0:
			ec = Color(1, 0.3, 0.3)
		_bar(Vector2(12, 42), "電量", p.energy, p.max_energy, ec)
		var lamp_txt := "探照燈：開" if p.lamp_on else "探照燈：關"
		draw_string(f, Vector2(14, 98), lamp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.95, 0.6) if p.lamp_on else Color(0.5, 0.6, 0.65))
		draw_string(f, Vector2(130, 98), "誘餌 ×%d" % int(Game.data["decoys"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.7, 0.45))
		draw_set_transform(Vector2(242, 92), 0.0, Vector2.ONE)
		Pickup.draw_crystal(self, d.now, 0.75)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_string(f, Vector2(258, 99), "%d" % d.run_crystals, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.7, 1.0, 0.95))
	func _bar(pos: Vector2, label: String, v: float, mx: float, col: Color) -> void:
		draw_string(Game.font, pos + Vector2(0, 19), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.8, 0.9, 0.92))
		var r := Rect2(pos + Vector2(48, 4), Vector2(240, 16))
		draw_rect(r, Color(0.05, 0.08, 0.1))
		var k: float = clamp(v / mx, 0.0, 1.0)
		var lk: float = lag.get(label, k)
		lk = k if k > lk else lerp(lk, k, 0.06)
		lag[label] = lk
		if lk > k:
			draw_rect(Rect2(r.position + Vector2(r.size.x * k, 0), Vector2(r.size.x * (lk - k), r.size.y)), Color(1, 1, 1, 0.7))
		draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), col)
		draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y * 0.4)), Color(1, 1, 1, 0.18))
		var shine := fposmod(Time.get_ticks_msec() * 0.0004, 1.6) - 0.3
		if shine > 0.0 and shine < k:
			draw_rect(Rect2(r.position + Vector2(r.size.x * shine, 0), Vector2(10, r.size.y)), Color(1, 1, 1, 0.15))
		draw_rect(r, Color(1, 1, 1, 0.25), false, 1.0)
		draw_string(Game.font, pos + Vector2(296, 19), "%d" % int(ceil(v)), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.85, 0.95, 0.95))

class MiniMapDraw extends Control:
	var hud: Node
	func _draw() -> void:
		var d: Node = hud.dive
		if d == null or hud.map_tex == null:
			return
		var tr: Terrain = d.terrain
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.03, 0.05, 0.6))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.6, 0.65, 0.5), false, 1.0)
		var area := Rect2(8, 8, size.x - 16, size.y - 44)
		var sc: float = min(area.size.x / tr.w, area.size.y / tr.h)
		var off := area.position + (area.size - Vector2(tr.w, tr.h) * sc) * 0.5
		draw_texture_rect(hud.map_tex, Rect2(off, Vector2(tr.w, tr.h) * sc), false)
		if d.player:
			var pp: Vector2 = off + d.player.global_position / Terrain.T * sc
			draw_circle(pp, 3.0, Color(1, 1, 1))
		if d.gate_found and d.gate_node:
			var gp: Vector2 = off + d.gate_node.global_position / Terrain.T * sc
			draw_circle(gp, 3.5, Color(1, 0.85, 0.3))
		if d.beacon_node:
			var bp: Vector2 = off + d.beacon_node.global_position / Terrain.T * sc
			draw_circle(bp, 3.0, Color(0.4, 1, 0.6))
		var depth: int = d.depth_m()
		draw_string(Game.font, Vector2(10, size.y - 12), "%s　深度 %d 公尺" % [d.zone_name(), depth], HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 16, Color(0.8, 0.95, 0.95))

class BigMapDraw extends Control:
	var hud: Node
	func _draw() -> void:
		var d: Node = hud.dive
		if d == null or hud.map_tex == null:
			return
		var tr: Terrain = d.terrain
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0.02, 0.04, 0.85))
		var area := Rect2(60, 70, size.x - 120, size.y - 140)
		var sc: float = min(area.size.x / tr.w, area.size.y / tr.h)
		var off := area.position + (area.size - Vector2(tr.w, tr.h) * sc) * 0.5
		draw_texture_rect(hud.map_tex, Rect2(off, Vector2(tr.w, tr.h) * sc), false)
		if d.player:
			draw_circle(off + d.player.global_position / Terrain.T * sc, 5.0, Color.WHITE)
		if d.gate_found and d.gate_node:
			draw_circle(off + d.gate_node.global_position / Terrain.T * sc, 6.0, Color(1, 0.85, 0.3))
		if d.beacon_node:
			draw_circle(off + d.beacon_node.global_position / Terrain.T * sc, 5.0, Color(0.4, 1, 0.6))
		draw_string(Game.font, Vector2(60, 50), "海圖 — %s（白：回聲　綠：回收信標　金：深淵閘門）　按 M 關閉" % d.zone_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.8, 1, 0.97))

class BossBarDraw extends Control:
	var hud: Node
	func _draw() -> void:
		var b: Node = hud.dive.boss
		if b == null or not is_instance_valid(b):
			return
		draw_string(Game.font, Vector2(0, 18), "無聲者", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.6, 0.6))
		var r := Rect2(0, 26, 600, 14)
		draw_rect(r, Color(0.08, 0.02, 0.03, 0.8))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clamp(b.hp / b.max_hp, 0.0, 1.0), r.size.y)), Color(0.85, 0.25, 0.35))
		for k in [0.34, 0.67]:
			draw_line(Vector2(600 * k, 26), Vector2(600 * k, 40), Color(1, 1, 1, 0.5), 1.0)
		draw_rect(r, Color(1, 1, 1, 0.3), false, 1.0)
