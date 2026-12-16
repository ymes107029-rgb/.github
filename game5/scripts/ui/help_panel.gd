extends PanelContainer
## 操作說明面板（分頁：操作、玩法、季節）。

signal closed

const PAGES := [
	["基本操作", "[b]滑鼠左鍵[/b]　種植植物／選取植物／點擊互動\n[b]滑鼠右鍵[/b]　取消選取\n[b]1～9[/b]　選擇植物（依右側欄順序）\n[b]Shift＋左鍵[/b]　連續種植同一種植物\n[b]空白鍵[/b]　立刻開始下一波（剩餘秒數會變成花蜜獎勵）\n[b]F[/b]　切換速度 ×1／×2／×3\n[b]U[/b]　升級選取的植物　[b]S 或 Delete[/b]　移除（退還部分花蜜）\n[b]Q[/b]　澆水：選取植物 8 秒內攻速加倍\n[b]W[/b]　稻草人吶喊：所有害蟲停住 2.5 秒\n[b]Esc 或 P[/b]　暫停選單"],
	["迷宮玩法", "害蟲會從[b]洞穴[/b]出發，永遠走「目前最短的路」前往稻草人阿穗。\n\n[b]植物與刺籬都會擋路[/b]！把便宜的刺籬排成迷宮，讓害蟲多繞幾圈，植物就能多打好幾下。白色虛線會即時顯示害蟲預計的路線。\n\n不能把路完全堵死。[b]會飛的害蟲[/b]不理會迷宮，直線飛向稻草人，記得準備能打空中的植物。\n\n[b]授粉[/b]：蜜蜂花旁邊（上下左右）的植物攻速 +15%。\n[b]成長[/b]：植物打倒害蟲會累積經驗，傷害最多再 +30%。"],
	["四季輪轉", "每過幾波，季節就會輪替，上方標籤會顯示目前季節：\n\n[color=#4f8a34][b]春日[/b][/color]　植物成長加倍，擊倒多得 1 花蜜，蜜蜂花多 2 隻蜜蜂。\n[color=#c98a00][b]盛夏[/b][/color]　害蟲變快 15%，辣椒火炬威力 +50%。\n[color=#c9602a][b]金秋[/b][/color]　擊倒獎勵 +50%，蘑菇炮威力 +40%。\n[color=#4a90c9][b]寒冬[/b][/color]　害蟲減速 15%，霜鈴花效果加倍。\n　　　[b]池塘結冰，變成害蟲可以走的新道路！[/b]\n\n提示：冬天前先想好結冰後的路線。"],
	["成長與秘密", "過關會依稻草人剩餘生命得到 1～3 顆[b]星星[/b]，可以在主選單的「溫室」強化各種能力。\n\n[b]存檔[/b]：每守住一波都會自動存檔；暫停選單也能手動存檔，之後在關卡地圖選「繼續」接著玩。\n\n傳說庭園裡有些[b]會發光的石頭[/b]……還有一隻常常迷路的小動物。好奇的守園人，也許能找到通往月夜的路。"],
]

var page := 0
var title_label: Label
var body: RichTextLabel
var page_label: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UI.style_box(UI.PAPER, UI.INK_SOFT, 18, 3, 20))
	custom_minimum_size = Vector2(760, 520)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	title_label = UI.label("", 34, UI.INK)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title_label)
	body = UI.rich("", 21)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	h.add_child(UI.button("← 上一頁", func() -> void: _go(-1), 20, UI.SKY.darkened(0.2)))
	page_label = UI.label("", 20, UI.INK_SOFT)
	h.add_child(page_label)
	h.add_child(UI.button("下一頁 →", func() -> void: _go(1), 20, UI.SKY.darkened(0.2)))
	var close := UI.button("返回", func() -> void: closed.emit(), 20, UI.GREEN)
	h.add_child(close)
	close.call_deferred("grab_focus")
	_go(0)


func _go(d: int) -> void:
	page = wrapi(page + d, 0, PAGES.size())
	title_label.text = PAGES[page][0]
	body.text = PAGES[page][1]
	page_label.text = "%d / %d" % [page + 1, PAGES.size()]
