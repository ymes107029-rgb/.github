extends Screen
## NPC 對話：聊天 / 送禮 / 任務 / 商店

var npc_id := ""
var text_l: Label
var opts: VBoxContainer
var mode := "talk"

func setup(id: String) -> void:
	npc_id = id

func build() -> void:
	var n: Dictionary = Data.npcs[npc_id]
	frame("", Vector2(1000, 300))
	panel.position.y = 720 - 330
	title_label.text = "%s　%s" % [n.name, n.title]
	var row := UIKit.hbox(14)
	var portrait := _portrait(n.sprite)
	row.add_child(portrait)
	var right := UIKit.vbox(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hr := UIKit.hbox(6)
	hr.add_child(UIKit.label("好感度", 16, UITheme.INK_SOFT))
	hr.add_child(UIKit.hearts_row(NPCManager.hearts(npc_id), 10, 18))
	right.add_child(hr)
	text_l = UIKit.label("", 22)
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_l.custom_minimum_size = Vector2(700, 70)
	right.add_child(text_l)
	opts = UIKit.vbox(4)
	right.add_child(opts)
	row.add_child(right)
	body.add_child(row)
	NPCManager.chat(npc_id)
	_say(NPCManager.line_for(npc_id))
	_menu()

func _portrait(sprite: String) -> Control:
	var t := Data.tex("res://assets/characters/npc_%s.png" % sprite)
	var at := AtlasTexture.new()
	at.atlas = t
	at.region = Rect2(0, 0, 48, 64)
	var r := UIKit.icon(at, 128)
	r.custom_minimum_size = Vector2(128, 160)
	return r

func _say(t: String) -> void:
	text_l.text = t

func _menu() -> void:
	KitClear.run(opts)
	var n: Dictionary = Data.npcs[npc_id]
	var h := UIKit.hbox(8)
	if n.get("shop", null) != null and GameManager.main.in_interior and GameManager.main.interior.id == n.shop:
		h.add_child(UIKit.button("買賣", func():
			UI.close(self)
			UI.open_shop(n.shop), Vector2(110, 42)))
	h.add_child(UIKit.button("送禮", _gift_pick, Vector2(110, 42)))
	var avail := QuestManager.available_for(npc_id)
	if not avail.is_empty():
		h.add_child(UIKit.button("◆ 任務", _quest_offer.bind(avail[0]), Vector2(110, 42)))
	h.add_child(UIKit.button("聊聊", func():
		_say(NPCManager.line_for(npc_id)), Vector2(110, 42)))
	h.add_child(UIKit.spacer(0, 0, true))
	h.add_child(UIKit.button("再見", func(): UI.close(self), Vector2(110, 42)))
	opts.add_child(h)
	# 任務進度提示
	for qid in QuestManager.active:
		var q := QuestManager.qdef(qid)
		if q.giver == npc_id:
			opts.add_child(UIKit.label("進行中的任務：%s" % q.title, 15, Color("b8501c")))

func _quest_offer(q: Dictionary) -> void:
	_say("【%s】\n%s" % [q.title, q.desc])
	KitClear.run(opts)
	var r := UIKit.label("獎勵：%d 金幣%s" % [int(q.reward.get("money", 0)), "、物品" if q.reward.has("items") else ""], 16, Color("9a6a10"))
	opts.add_child(r)
	var h := UIKit.hbox(8)
	h.add_child(UIKit.button("接受任務", func():
		QuestManager.accept(q.id)
		_say("太好了，拜託你了！")
		_menu(), Vector2(140, 42)))
	h.add_child(UIKit.button("下次再說", func():
		_say("沒關係，準備好再來找我。")
		_menu(), Vector2(140, 42)))
	opts.add_child(h)

func _gift_pick() -> void:
	KitClear.run(opts)
	_say("要送我什麼呢？")
	var g := GridContainer.new()
	g.columns = 12
	var seen := {}
	for s in InventoryManager.slots:
		if s == null or seen.has(s.id): continue
		var it := Data.item(s.id)
		if it.get("cat", "") in ["tool", "quest"]: continue
		seen[s.id] = true
		var sl := UIKit.slot(s.id, s.n, false, 48)
		var id: String = s.id
		sl.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				var r := NPCManager.gift(npc_id, id)
				_say(r.text)
				_menu())
		sl.mouse_entered.connect(func(): _say("送出 " + Data.item_name(id) + "？"))
		g.add_child(sl)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(700, 110)
	sc.add_child(g)
	opts.add_child(sc)
	opts.add_child(UIKit.button("返回", _menu, Vector2(100, 36)))
