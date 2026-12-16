class_name HelpPanel
extends PanelContainer
## 操作說明面板。

signal closed

const TEXT := """[b][color=#7ff]基本操作[/color][/b]
　W A S D／方向鍵　移動
　滑鼠移動　　　　瞄準
　滑鼠左鍵／J　　 發射脈衝魚叉
　滑鼠右鍵／空白鍵　發出聲納
　Shift　　　　　 衝刺（短暫無敵）
　F　　　　　　　 開關探照燈
　Q　　　　　　　 投擲誘餌浮標
　E　　　　　　　 互動（信標、閘門、商人）
　M／Tab　　　　　開關海圖
　Esc／P　　　　　暫停

[b][color=#7ff]深海生存守則[/color][/b]
・海底一片漆黑。[color=#ffd]聲納[/color]能照亮周圍的岩壁與生物幾秒鐘，但[color=#f99]聲音會吸引盲眼的獵食者[/color]。
・探照燈會照亮前方，但[color=#f99]趨光的生物會被吸引[/color]，而且比較耗電。
・電量會持續下降。電量歸零時船殼會開始受損。撿電池補充電量。
・魚叉打在岩壁上會發出聲響，可以用來把聽聲鰻引開。
・回到[color=#8f8]回收信標[/color]（起點）可以安全返回母艦；找到[color=#fd6]深淵閘門[/color]可以解鎖下一個區域。
・船殼破損會遺失一半這次撿到的共鳴晶，但錄音和鯨歌碎片永遠不會遺失。
・回到母艦後，用共鳴晶升級回聲。

[b][color=#7ff]小祕密[/color][/b]
・有些岩壁上有裂痕，只有聲納照得清楚。用魚叉打碎它。
・不是所有發光的東西都是寶石。
"""

func _ready() -> void:
	theme = Game.ui_theme
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(820, 600)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var title := Game.make_label("操作說明", 32, Color(0.6, 1.0, 0.95))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.text = TEXT
	rt.custom_minimum_size = Vector2(780, 470)
	rt.add_theme_font_override("bold_font", Game.font)
	rt.add_theme_font_size_override("normal_font_size", 19)
	rt.add_theme_font_size_override("bold_font_size", 22)
	v.add_child(rt)
	var back := Game.make_button("返回", _close, 220)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	await get_tree().process_frame
	position = (get_viewport_rect().size - size) * 0.5
	Game.pop_in(self)
	back.grab_focus()

func _close() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
