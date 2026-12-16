extends Control
## 操作說明與規則圖解。

signal closed

const PAGES := [
	["基本規則", "小影是一道影子，只能站在「陰影」裡。\n日照的格子（明亮暖色）會把它曬散，所以走不過去。\n走到月門（紫色圓門）就能過關。\n\n任何會讓小影曝曬在光下的動作都會被拒絕，所以不會「死掉」，放心嘗試。"],
	["撥動日晷", "Q／E（或滑鼠滾輪、右上角日晷的箭頭）：讓時間倒退／前進。\n清晨：影子朝西、最長　　上午：朝西北\n正午：朝北、最短　　　　午後：朝東北\n黃昏：影子朝東、最長\n\n影子長度 ＝ 物體高度 ＋ 時刻加成（清晨黃昏 ＋2、上午午後 ＋1）。\n矮籬高 1、石牆高 2、高塔高 3、木箱與燈籠高 1。\n撥日晷時，小影腳下那格也必須還在陰影中。"],
	["機關", "木箱：走過去就能推。木箱也會投影，推到水池裡則會沉下去變成路。\n燈籠：照亮周圍八格，影子也擋不住。\n石踏板：所有踏板都被壓住（木箱或小影站上去）時，燈籠熄滅。\n螢火蟲：每做一個動作牠就飛一格，撞到東西就回頭，照亮自己與上下左右。\n空白鍵：原地等待一回合（只在有螢火蟲時有用）。"],
	["操作方式", "移動：WASD／方向鍵，或滑鼠左鍵點格子（會自動沿陰影走過去）\n撥動日晷：Q／E、滑鼠滾輪\n預覽前後時刻的影子：按住 Shift（藍框＝前一刻、橘框＝下一刻）\n等待：空白鍵\n撤銷：Z／Backspace／滑鼠右鍵　　重來：R\n提示：H（消耗一點靈光；已過關的關卡免費）\n暫停：Esc／P　　全螢幕：F11"],
	["收集與成長", "★ 星星：用越少步數過關，星星越多（目標步數是電腦算出的最少步數）。\n第一次拿到三顆星，獲得一點「靈光」（提示用）。\n☀ 日輪碎片：每關一枚，常在需要繞路的地方。\n衣櫥：星星、墨貓與其他祕密會解鎖小影的新造型。\n\n聽說……集齊所有日輪碎片的人，會看見月亮。\n聽說……標題畫面的日晷，被點得太多次會害羞。"],
]

var _page := 0
var _title: Label
var _body: Label
var _pg: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	UI.dim(self)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(860, 520)
	UI.center(self, p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	_title = UI.label("", 34, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_title)
	_body = UI.label("", 23)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.custom_minimum_size = Vector2(800, 360)
	v.add_child(_body)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 20)
	v.add_child(hb)
	var prev := UI.button("◀ 上一頁", 22)
	prev.pressed.connect(func(): _show(_page - 1))
	_pg = UI.label("", 22)
	var nxt := UI.button("下一頁 ▶", 22)
	nxt.pressed.connect(func(): _show(_page + 1))
	var close := UI.button("關閉", 22, 140)
	close.pressed.connect(_close)
	hb.add_child(prev)
	hb.add_child(_pg)
	hb.add_child(nxt)
	hb.add_child(close)
	_show(0)
	close.grab_focus.call_deferred()


func _show(i: int) -> void:
	_page = wrapi(i, 0, PAGES.size())
	_title.text = PAGES[_page][0]
	_body.text = PAGES[_page][1]
	_pg.text = "%d / %d" % [_page + 1, PAGES.size()]


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
	elif e.is_action_pressed("ui_right") or e.is_action_pressed("move_right"):
		get_viewport().set_input_as_handled()
		_show(_page + 1)
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("move_left"):
		get_viewport().set_input_as_handled()
		_show(_page - 1)
