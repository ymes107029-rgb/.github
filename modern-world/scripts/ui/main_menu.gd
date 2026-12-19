class_name MainMenu
extends CanvasLayer
## 主選單：開始遊戲、繼續遊戲、設定、操作說明、離開。

signal new_game
signal continue_game(slot: String)
signal load_slot(slot: String)

var root: Control
var bg: MenuBackdrop
var menu_box: VBoxContainer
var overlay: Control

func _init() -> void:
	layer = 1

func _ready() -> void:
	root = Control.new()
	root.theme = UIKit.theme()
	UIKit.full_rect(root)
	add_child(root)
	bg = MenuBackdrop.new()
	UIKit.full_rect(bg)
	root.add_child(bg)
	var cc := UIKit.center_container()
	cc.anchor_left = 0.0
	cc.anchor_right = 0.5
	root.add_child(cc)
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 12)
	cc.add_child(menu_box)
	var title := UIKit.label("MODERN WORLD", 64, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("outline_size", 12)
	menu_box.add_child(title)
	menu_box.add_child(UIKit.label("現代開放世界探索", 24, UIKit.C_ACCENT, false, HORIZONTAL_ALIGNMENT_CENTER))
	menu_box.add_child(UIKit.spacer(24))
	menu_box.add_child(UIKit.button("開始遊戲", func(): new_game.emit(), 24, 320))
	var cont := UIKit.button("繼續遊戲", func(): continue_game.emit(SaveSystem.latest_slot()), 24, 320)
	cont.disabled = not SaveSystem.has_save()
	menu_box.add_child(cont)
	var ld := UIKit.button("讀取存檔", func(): _show(Panels.slots_panel("load", func(s: String): _hide(); load_slot.emit(s), func(): _hide())), 24, 320)
	ld.disabled = not SaveSystem.has_save()
	menu_box.add_child(ld)
	menu_box.add_child(UIKit.button("設定", func(): _show(Panels.settings_panel(func(): _hide())), 24, 320))
	menu_box.add_child(UIKit.button("操作說明", func(): _show(Panels.controls_panel(func(): _hide())), 24, 320))
	menu_box.add_child(UIKit.button("離開遊戲", func(): get_tree().quit(), 24, 320))
	var ver := UIKit.label("Godot 4 · 程式化建模 · 繁體中文", 14, Color(1, 1, 1, 0.5), false, HORIZONTAL_ALIGNMENT_LEFT)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(20, -34)
	root.add_child(ver)

func _show(panel: Control) -> void:
	_hide()
	overlay = Control.new()
	UIKit.full_rect(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	UIKit.full_rect(dim)
	overlay.add_child(dim)
	var cc := UIKit.center_container()
	cc.add_child(panel)
	overlay.add_child(cc)
	root.add_child(overlay)

func _hide() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null

func refresh() -> void:
	pass
