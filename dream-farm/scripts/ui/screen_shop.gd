extends Screen
## 商店畫面：購買 / 賣出 / 升級 / 擴建 / 修理

var shop_id := ""
var tab := 0
var qty := 1
var list_box: VBoxContainer
var money_l: Label
var tabs_data: Array = []
var sell_tab := false

func setup(id: String) -> void:
	shop_id = id

func build() -> void:
	var sh := ShopManager.shop(shop_id)
	frame(sh.name, Vector2(1000, 620))
	tabs_data = ShopManager.tabs(shop_id)
	if not shop_id == "restaurant":
		tabs_data.append(["賣出", []])
	_draw()
	if not ShopManager.changed.is_connected(_on_changed):
		ShopManager.changed.connect(_on_changed)

func _exit_tree() -> void:
	if ShopManager.changed.is_connected(_on_changed):
		ShopManager.changed.disconnect(_on_changed)

func _on_changed() -> void:
	call_deferred("_draw_list")

func _draw() -> void:
	KitClear.run(body)
	var names := []
	for t in tabs_data: names.append(t[0])
	body.add_child(tab_bar(names, tab, func(i):
		tab = i
		_draw()))
	var topbar := UIKit.hbox(10)
	topbar.add_child(UIKit.icon(Data.ui_icon("coin"), 26))
	money_l = UIKit.label("", 22, Color("9a6a10"))
	topbar.add_child(money_l)
	topbar.add_child(UIKit.spacer(0, 0, true))
	topbar.add_child(UIKit.label("數量：", 18))
	for n in [1, 5, 10]:
		var b := UIKit.button("×%d" % n, func():
			qty = n
			_draw(), Vector2(60, 34), 16)
		b.disabled = qty == n
		topbar.add_child(b)
	body.add_child(topbar)
	list_box = UIKit.vbox(6)
	var sc := UIKit.scroll(list_box, 400)
	body.add_child(sc)
	_draw_list()

func _draw_list() -> void:
	if list_box == null or not is_instance_valid(list_box): return
	KitClear.run(list_box)
	money_l.text = UIKit.money_text(GameManager.money)
	var cur: Array = tabs_data[tab]
	if cur[0] == "賣出":
		_draw_sell()
		return
	for e in cur[1]:
		var d := ShopManager.describe(e)
		list_box.add_child(_row(d, e))

func _row(d: Dictionary, e: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/slot.png", 6, 2, 4))
	var h := UIKit.hbox(10)
	h.add_child(UIKit.icon(d.icon, 48))
	var v := UIKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UIKit.label(d.name, 20))
	var desc := UIKit.label(d.desc, 14, UITheme.INK_SOFT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(480, 0)
	v.add_child(desc)
	if not d.ok and d.why != "":
		v.add_child(UIKit.label(d.why, 14, UITheme.RED))
	h.add_child(v)
	var pr := UIKit.hbox(4)
	pr.add_child(UIKit.icon(Data.ui_icon("coin"), 20))
	pr.add_child(UIKit.label(UIKit.money_text(int(d.price) * (qty if d.get("kind", "") == "item" else 1)), 20, Color("9a6a10")))
	h.add_child(pr)
	var b := UIKit.button("購買" if shop_id != "restaurant" else "點餐", func():
		var n := qty if d.get("kind", "") == "item" else 1
		var err := ShopManager.buy(e, n)
		if err != "":
			GameManager.say(err, "warn")
			AudioManager.sfx("error")
		else:
			GameManager.say("購買：%s" % d.name, "good"), Vector2(96, 42))
	b.disabled = not d.ok or GameManager.money < int(d.price) * (qty if d.get("kind", "") == "item" else 1)
	h.add_child(b)
	p.add_child(h)
	return p

func _draw_sell() -> void:
	var stacks := ShopManager.sellable_stacks()
	if stacks.is_empty():
		list_box.add_child(UIKit.label("背包裡沒有可以賣的東西。", 20, UITheme.INK_SOFT))
		return
	var total := 0
	for id in stacks:
		var n := InventoryManager.count(id)
		total += n * Data.sell_price(id)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/slot.png", 6, 2, 4))
		var h := UIKit.hbox(10)
		h.add_child(UIKit.icon(Data.icon(id), 40))
		var v := UIKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UIKit.label("%s ×%d" % [Data.item_name(id), n], 20))
		v.add_child(UIKit.label("單價 %d 金幣" % Data.sell_price(id), 14, UITheme.INK_SOFT))
		h.add_child(v)
		h.add_child(UIKit.button("賣 %d" % mini(qty, n), func(): ShopManager.sell(id, qty), Vector2(100, 40)))
		h.add_child(UIKit.button("全部賣出", func(): ShopManager.sell(id, n), Vector2(110, 40)))
		p.add_child(h)
		list_box.add_child(p)
	var allb := UIKit.button("全部賣出（共 %s 金幣）" % UIKit.money_text(total), func():
		for id in ShopManager.sellable_stacks():
			ShopManager.sell(id, InventoryManager.count(id)), Vector2(360, 46), 18)
	list_box.add_child(allb)
