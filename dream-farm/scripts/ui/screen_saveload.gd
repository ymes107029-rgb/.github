extends Screen
## 存檔 / 讀檔欄位

var mode_save := false
var list: VBoxContainer
var from_title := false

func build() -> void:
	frame("讀取遊戲" if not mode_save else "儲存遊戲", Vector2(840, 520))
	list = UIKit.vbox(8)
	body.add_child(list)
	_draw()

func refresh() -> void:
	if list: _draw()

func _draw() -> void:
	title_label.text = "儲存遊戲" if mode_save else "讀取遊戲"
	KitClear.run(list)
	var slots := [1, 2, 3, 0]
	for s in slots:
		if mode_save and s == 0: continue
		var info := SaveManager.info(s)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/slot.png", 6, 2, 8))
		var h := UIKit.hbox(12)
		var v := UIKit.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := "自動存檔" if s == 0 else "存檔 %d" % s
		v.add_child(UIKit.label(title, 22))
		if info.get("exists", false) and not info.has("err"):
			v.add_child(UIKit.label("%s　%s　金錢 %s　遊玩 %d 分鐘%s" % [info.name, info.date, UIKit.money_text(info.money), int(info.play) / 60, "（備份）" if info.backup else ""], 15, UITheme.INK_SOFT))
			v.add_child(UIKit.label("存檔時間：" + str(info.saved), 13, UITheme.INK_SOFT))
		elif info.get("exists", false):
			v.add_child(UIKit.label("存檔損毀：" + info.err, 15, UITheme.RED))
		else:
			v.add_child(UIKit.label("空的欄位", 15, UITheme.INK_SOFT))
		h.add_child(v)
		var slot = s
		if mode_save:
			h.add_child(UIKit.button("儲存", func():
				var do_save := func():
					var e := SaveManager.save(slot, GameManager.main)
					if e != "": GameManager.say("存檔失敗：" + e, "warn"); AudioManager.sfx("error")
					else: GameManager.say("已儲存到存檔 %d" % slot, "good"); AudioManager.sfx("coin")
					_draw()
				if info.get("exists", false):
					UI.confirm("要覆蓋存檔 %d 嗎？" % slot, do_save)
				else:
					do_save.call(), Vector2(100, 42)))
		else:
			var b := UIKit.button("讀取", func():
				var e := UI.load_game(slot)
				if e != "":
					GameManager.say(e, "warn")
					_draw(), Vector2(100, 42))
			b.disabled = not info.get("exists", false) or info.has("err")
			h.add_child(b)
			if info.get("exists", false) and s != 0:
				h.add_child(UIKit.button("刪除", func():
					UI.confirm("確定刪除存檔 %d？" % slot, func():
						SaveManager.delete(slot)
						_draw()), Vector2(80, 42), 16))
		p.add_child(h)
		list.add_child(p)
