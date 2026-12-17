extends Control
## 遊戲說明（操作教學）。


func open(_args: Dictionary) -> void:
	theme = G.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Backdrop.make(self, 1, 0.6)
	var title := UiKit.label("遊戲說明", 22, Color(1, 0.9, 0.5), 4)
	title.position = Vector2(16, 10)
	add_child(title)
	var p := UiKit.panel(2, Vector4(14, 10, 14, 10))
	add_child(p)
	p.position = Vector2(16, 44)
	p.size = Vector2(608, 262)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	h.add_child(left)
	left.add_child(UiKit.label("【操作】", 11, Color(1, 0.8, 0.5)))
	var ctl := [
		["WASD / 方向鍵 / 按住左鍵", "移動"],
		["空白鍵 / Shift / 滑鼠右鍵", "衝刺（短暫無敵）"],
		["Q / E / 滑鼠中鍵", "奧義（集滿後使用）"],
		["R / F", "百鬼突擊（號令夥伴衝鋒）"],
		["滑鼠", "瞄準（關閉自動瞄準時）"],
		["1～4 / 滑鼠左鍵", "選擇升級"],
		["Esc / P", "暫停"],
		["F11", "切換全螢幕"],
	]
	for c in ctl:
		var r := HBoxContainer.new()
		var a := UiKit.label(c[0], 11, Color(0.7, 0.9, 1.0))
		a.custom_minimum_size = Vector2(150, 0)
		r.add_child(a)
		r.add_child(UiKit.label(c[1], 11))
		left.add_child(r)
	left.add_child(UiKit.label("", 11))
	left.add_child(UiKit.label("【畫面】", 11, Color(1, 0.8, 0.5)))
	left.add_child(UiKit.label("左上：生命、奧義、衝刺、忍術與道具\n上方：經驗條與存活時間　右上：擊敗數與金幣", 11))
	left.add_child(UiKit.label("【v1.4 新內容】", 11, Color(1, 0.8, 0.5)))
	left.add_child(UiKit.label("・等級無上限：忍術 5 級後可「超越強化」\n・保命道具：不動護符、金剛身、噬魂勾玉、九死一生\n・新戰場「無限城」：每 90 秒上一層，沒有盡頭", 11))
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	right.custom_minimum_size = Vector2(290, 0)
	h.add_child(right)
	right.add_child(UiKit.label("【玩法】", 11, Color(1, 0.8, 0.5)))
	var tips := [
		"・忍術會自動施放，你只需要走位閃避。",
		"・【百鬼夜行】撿起藍色「妖魂」收服妖怪，夥伴\n　排成一列跟著你戰鬥；三隻同種會合體成大妖。",
		"・打倒妖怪會掉落寶石，收集寶石就能升級，\n　從三個選項中挑一個強化。",
		"・精英妖怪（金色描邊）必掉寶箱與妖魂。",
		"・忍術 Lv5＋對應道具，開寶箱即可「進化」！",
		"・4、6 分鐘中頭目，8 分鐘首領，擊敗即通關。",
		"・地圖上的祠堂：站在光圈裡祈禱可獲得祝福。",
		"・打破罐子可能出現料理、磁石、火遁卷軸\n　或冰封全場的「雪女之淚」。",
		"・連續擊敗妖怪累積「連斬」，每 50 連斬有獎勵。",
		"・通關後可選「無盡模式」與「修羅難度」。",
		"・金幣可以在「修行商店」購買永久強化。",
	]
	for t in tips:
		var l := UiKit.label(t, 11)
		right.add_child(l)
	var back := UiKit.button("返回", func() -> void: G.goto("title"), 100)
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	back.offset_left = -116
	back.offset_top = -36
	back.offset_right = -16
	back.offset_bottom = -14
	back.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		G.goto("title")
