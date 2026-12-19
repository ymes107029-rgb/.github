extends Screen

func build() -> void:
	frame("操作說明", Vector2(900, 620))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	g.add_theme_constant_override("v_separation", 6)
	var rows := [
		["移動", "W A S D / 方向鍵"], ["奔跑", "按住 Shift（消耗體力）"], ["使用工具 / 種子 / 物品", "空白鍵 或 滑鼠左鍵"],
		["互動 / 對話 / 收成 / 撿取", "E 或 滑鼠右鍵"], ["切換快捷列", "1~0 或 滑鼠滾輪"], ["背包", "I"], ["任務與成就", "J"],
		["世界地圖", "M"], ["建造與裝飾", "B"], ["動物管理", "L"], ["收藏圖鑑", "K"], ["農場總覽", "F"], ["料理（需在家中有廚房）", "C"],
		["擺放：翻轉 / 收回 / 取消", "R / X / Esc"], ["暫停選單", "Esc"], ["截圖", "F12"],
		["耕作流程", "鋤頭翻土 → 種子 → 水壺澆水 → 隔天長大 → E 或鐮刀收成"],
		["釣魚", "魚竿對水面按空白鍵，出現「！」時再按一次，之後按住空白鍵讓綠色區塊追著魚"],
		["睡覺", "回家對床按 E；凌晨 2 點會自動昏睡"],
	]
	for r in rows:
		g.add_child(UIKit.label(r[0], 18, UITheme.INK_SOFT))
		var l := UIKit.label(r[1], 18)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(480, 0)
		g.add_child(l)
	body.add_child(UIKit.scroll(g, 480))
