class_name HelpPanel
extends PanelContainer
## 操作說明面板。

signal closed

const CONTROLS := [
	["W A S D", "移動"],
	["滑鼠", "轉動視角"],
	["按住 C／Ctrl", "蹲下：無聲、較難被發現，可躲在木箱後"],
	["按住 Shift", "奔跑：很快，但腳步聲很大"],
	["空白鍵", "影遁：短距離衝刺，期間隱形（有冷卻）"],
	["F", "紙身：化為薄紙，可穿過竹籬縫隙；暗處幾乎看不見"],
	["E", "互動：吹熄燈籠、摸黑貓；頭目關按住 E 熄滅火盆"],
	["按住滑鼠右鍵", "瞄準石子拋物線"],
	["滑鼠左鍵", "丟石子：落地聲響會引開守衛"],
	["V", "切換顯示守衛視野範圍"],
	["Esc／P", "暫停選單"],
]

const RULES := [
	"・燈光是你的敵人：站在亮處，守衛很遠就能看見你；在黑暗中蹲低，幾乎要擦身而過才會被發現。",
	"・左下角的眼睛顯示你的曝光程度。守衛頭上「？」代表起疑，「！」代表正在追捕。",
	"・吹熄的燈籠被守衛看見，他會走過去重新點亮——這也是引開他的好機會。",
	"・取得魂火後前往發光的戲台出口即可過關。評價：過關★、未被追捕★、在時限內★。",
	"・銅錢可在關卡地圖的「影坊」購買能力升級。每夜還藏著皮影殘片與一隻黑貓。",
]

func _ready() -> void:
	custom_minimum_size = Vector2(1000, 0)
	var v := UIKit.vbox(10)
	add_child(v)
	v.add_child(UIKit.title("操作說明", 48))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 6)
	for row in CONTROLS:
		grid.add_child(UIKit.label(row[0], 24, Color(1.0, 0.78, 0.4)))
		grid.add_child(UIKit.label(row[1], 24))
	v.add_child(grid)
	var sep := HSeparator.new()
	v.add_child(sep)
	for r in RULES:
		var l := UIKit.label(r, 22, Color(0.85, 0.82, 0.78))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(940, 0)
		v.add_child(l)
	var back := UIKit.button("返回", _close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	UIKit.focus_first(v)

func _close() -> void:
	closed.emit()
	queue_free()
