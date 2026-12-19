extends Screen
## 設定：音量、全螢幕

func build() -> void:
	frame("設定", Vector2(620, 420))
	var v := UIKit.vbox(14)
	body.add_child(v)
	v.add_child(_slider("音效音量", AudioManager.sfx_vol, func(x):
		AudioManager.set_vols(x, AudioManager.bgm_vol)
		AudioManager.sfx("coin")))
	v.add_child(_slider("音樂音量", AudioManager.bgm_vol, func(x):
		AudioManager.set_vols(AudioManager.sfx_vol, x)))
	var cb := CheckBox.new()
	cb.text = "全螢幕"
	cb.add_theme_font_size_override("font_size", 20)
	cb.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	cb.toggled.connect(func(on):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED))
	v.add_child(cb)
	var sp := UIKit.hbox(10)
	sp.add_child(UIKit.label("遊戲速度", 20))
	for e in [["正常", 1.0], ["快速", 2.0], ["暫停時間", 0.0]]:
		sp.add_child(UIKit.button(e[0], func(): TimeManager.speed = e[1], Vector2(100, 38), 16))
	v.add_child(sp)
	v.add_child(UIKit.label("語言：繁體中文", 18, UITheme.INK_SOFT))

func _slider(name: String, val: float, cb: Callable) -> Control:
	var h := UIKit.hbox(12)
	var l := UIKit.label(name, 20)
	l.custom_minimum_size = Vector2(120, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = val
	s.custom_minimum_size = Vector2(300, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(x): cb.call(x))
	h.add_child(s)
	return h
