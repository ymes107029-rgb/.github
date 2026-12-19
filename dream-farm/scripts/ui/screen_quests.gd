extends Screen
## 任務 / 公告欄 / 成就

var tab := 0
var content: VBoxContainer

func build() -> void:
	frame("任務與成就", Vector2(980, 620))
	_draw()

func _draw() -> void:
	KitClear.run(body)
	body.add_child(tab_bar(["進行中", "可接任務（公告欄）", "已完成", "成就"], tab, func(i):
		tab = i
		_draw()))
	content = UIKit.vbox(6)
	body.add_child(UIKit.scroll(content, 440))
	match tab:
		0: _active()
		1: _available()
		2: _done()
		3: _ach()

func _card(q: Dictionary, status: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/slot.png", 6, 2, 6))
	var v := UIKit.vbox(2)
	var h := UIKit.hbox(8)
	h.add_child(UIKit.label(q.title, 22))
	h.add_child(UIKit.label("[%s]" % q.tag, 14, UITheme.INK_SOFT))
	var giver: String = Data.npcs[q.giver].name if Data.npcs.has(q.giver) else ""
	h.add_child(UIKit.label("委託人：" + giver, 14, UITheme.INK_SOFT))
	v.add_child(h)
	var d := UIKit.label(q.desc, 15)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(840, 0)
	v.add_child(d)
	if status == "active":
		for t in QuestManager.progress_text(q.id):
			v.add_child(UIKit.label("　▸ " + t, 16, Color("2f7a2a")))
	var r = q.reward
	var rt := "獎勵：%d 金幣" % int(r.get("money", 0))
	for it in r.get("items", []): rt += "、%s×%d" % [Data.item_name(it[0]), int(it[1])]
	for u in r.get("unlock", []): rt += "、解鎖 " + Data.world.regions[u].name
	v.add_child(UIKit.label(rt, 15, Color("9a6a10")))
	if status == "available":
		var ab := UIKit.button("接受任務", func():
			QuestManager.accept(q.id)
			_draw(), Vector2(130, 36), 16)
		ab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(ab)
	elif status == "active":
		var ab2 := UIKit.button("放棄", func():
			QuestManager.abandon(q.id)
			_draw(), Vector2(90, 32), 15)
		ab2.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(ab2)
	p.add_child(v)
	return p

func _active() -> void:
	if QuestManager.active.is_empty():
		content.add_child(UIKit.label("目前沒有進行中的任務。到公告欄或找村民接任務吧！", 20, UITheme.INK_SOFT))
	for id in QuestManager.active:
		content.add_child(_card(QuestManager.qdef(id), "active"))

func _available() -> void:
	var a := QuestManager.all_available()
	if a.is_empty():
		content.add_child(UIKit.label("沒有可接的新任務，過幾天再來看看。", 20, UITheme.INK_SOFT))
	for q in a:
		content.add_child(_card(q, "available"))

func _done() -> void:
	if QuestManager.done.is_empty():
		content.add_child(UIKit.label("還沒有完成任何任務。", 20, UITheme.INK_SOFT))
	for id in QuestManager.done:
		content.add_child(_card(QuestManager.qdef(id), "done"))

func _ach() -> void:
	QuestManager.refresh_stats()
	var cnt := 0
	for a in Data.achievements:
		if QuestManager.ach_done.has(a.id): cnt += 1
	content.add_child(UIKit.label("已達成 %d / %d" % [cnt, Data.achievements.size()], 20, Color("9a6a10")))
	for a in Data.achievements:
		var done := QuestManager.ach_done.has(a.id)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box("res://assets/ui/slot.png", 6, 2, 4))
		var h := UIKit.hbox(10)
		h.add_child(UIKit.icon(Data.ui_icon("trophy" if done else "lock"), 36))
		var v := UIKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UIKit.label(a.name, 20, UITheme.INK if done else UITheme.INK_SOFT))
		v.add_child(UIKit.label("%s（%d/%d）" % [a.desc, mini(GameManager.stat(a.stat), int(a.goal)), int(a.goal)], 14, UITheme.INK_SOFT))
		h.add_child(v)
		h.add_child(UIKit.label("+%d" % int(a.reward), 18, Color("9a6a10")))
		p.add_child(h)
		content.add_child(p)
