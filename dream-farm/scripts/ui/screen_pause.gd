extends Screen
## 暫停選單

func build() -> void:
	frame("暫停", Vector2(480, 560))
	var v := UIKit.vbox(10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(v)
	var items := [
		["繼續遊戲", func(): UI.close(self)],
		["儲存遊戲", func(): UI.open("saveload").set("mode_save", true)],
		["讀取遊戲", func(): UI.open("saveload").set("mode_save", false)],
		["農場總覽", func(): UI.open("stats")],
		["設定", func(): UI.open("settings")],
		["操作說明", func(): UI.open("help")],
		["回到主選單", func(): UI.confirm("確定要回到主選單嗎？尚未儲存的進度將會遺失。", func(): UI.to_title())],
		["離開遊戲", func(): UI.confirm("確定要離開遊戲嗎？", func(): get_tree().quit())],
	]
	for it in items:
		v.add_child(UIKit.button(it[0], it[1], Vector2(340, 46), 20))
