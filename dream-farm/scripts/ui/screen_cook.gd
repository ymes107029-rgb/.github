extends Screen
## 料理：選食譜、檢查材料、製作

var content: VBoxContainer
var msg: Label

func build() -> void:
	frame("廚房料理", Vector2(980, 620))
	msg = UIKit.label("", 18, Color("b8501c"))
	content = UIKit.vbox(6)
	body.add_child(UIKit.scroll(content, 470))
	body.add_child(msg)
	_draw()

func _draw() -> void:
	KitClear.run(content)
	for r in Data.recipe_list:
		var can := CookingManager.can_cook(r.id)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/slot.png", 6, 2, 4))
		var h := UIKit.hbox(10)
		h.add_child(UIKit.icon(Data.icon(r.id), 48))
		var v := UIKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UIKit.label("%s　（體力 +%d・售價 %d）" % [r.name, int(r.energy), int(r.price)], 20))
		var ing := UIKit.hbox(10)
		for i in r.ingredients:
			var have := InventoryManager.count(i[0])
			var c := UITheme.INK if have >= int(i[1]) else UITheme.RED
			ing.add_child(UIKit.icon(Data.icon(i[0]), 22))
			ing.add_child(UIKit.label("%s %d/%d" % [Data.item_name(i[0]), have, int(i[1])], 15, c))
		v.add_child(ing)
		h.add_child(v)
		var b := UIKit.button("料理", func():
			var e := CookingManager.cook(r.id)
			if e != "":
				msg.text = e
				AudioManager.sfx("error")
			else:
				msg.text = "做好了：" + r.name
				GameManager.toast.emit("料理完成：" + r.name)
			_draw(), Vector2(100, 42))
		b.disabled = not can
		h.add_child(b)
		p.add_child(h)
		content.add_child(p)
