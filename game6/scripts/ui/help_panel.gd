class_name HelpPanel
extends RefCounted
## 操作說明視窗（分頁）。

const PAGES := [
	["基本操作", "四條軌道由左到右分別是：\n  [color=#ff6b5b]鼓[/color]　[color=#a77bff]低音[/color]　[color=#3fe0c5]和聲[/color]　[color=#ffd35b]旋律[/color]\n\n預設按鍵：[b]D　F　J　K[/b]（可在設定改成 S D K L、方向鍵或 Z X . /）\n也可以用[b]滑鼠左鍵[/b]直接點擊軌道。\n\n音符落到下方判定線時按下對應按鍵。\n長條音符（長押）要一直按住，直到尾端通過判定線。\n\n[b]Esc[/b] 或 [b]P[/b]：暫停　　[b]R[/b]（暫停中）：重新開始"],
	["樂器會回應你", "《調律之城》的每一條軌道都是一種真正的樂器分軌。\n\n打中音符 → 那個樂器繼續演奏。\n漏掉音符 → 那個樂器會短暫[color=#ff8080]消音[/color]，城市的燈也會暗下來。\n\n所以你聽到的音樂，就是你演奏的結果！\n打得越準，城市窗戶亮起來越多，整首歌越完整。"],
	["判定與分數", "[color=#ffd35b]完美[/color] ±45 毫秒　[color=#8fd3ff]很好[/color] ±90 毫秒　[color=#a0ffa0]不錯[/color] ±135 毫秒　[color=#ff8080]失誤[/color]\n\n分數滿分 1,000,000。評價：S ≥ 95 萬、A ≥ 90 萬、B ≥ 80 萬、C ≥ 70 萬。\n\n失誤會扣生命值，生命歸零樂曲中斷。完美與很好會慢慢回復生命。\n\n若覺得判定總是偏早或偏晚，到「設定 → 延遲校正」自動測量。"],
	["特殊音符", "[color=#ffe27a]金色音叉音符[/color]：每個街區藏著一個。以「完美」打中就能取得「失落音叉」。\n\n[color=#ff9cf0]回聲音符[/color]（霓虹天橋之後）：帶有光環的音符被打中後，對面的軌道會在一拍後出現回聲音符。母音符漏掉的話，回聲就不會出現。\n\n[color=#c9b6ff]聆聽段落[/color]（緘默之塔）：音符在接近判定線時會隱形，請跟著那個樂器的聲音打拍子！"],
	["成長與收集", "完成歌曲可得到[color=#8fd3ff]音晶[/color]，評價越高、難度越高得越多。\n首次通關、全連擊（Full Combo）有額外獎勵；就算中斷也能拿到一部分。\n\n在城市地圖的[b]調音工坊[/b]可以用音晶升級：生命上限、連擊回復、判定寬容、音晶加成、復活一次，以及購買角色與音符造型。\n\n進度會在每首歌結束、購買物品後自動存到目前的存檔欄位（共 3 個）。"],
]


static func open(parent: Node) -> Control:
	var m := UI.modal(parent, "操作說明", 860)
	var shade: Control = m[0]
	var vb: VBoxContainer = m[1]
	shade.process_mode = Node.PROCESS_MODE_ALWAYS
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	vb.add_child(tabs)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.custom_minimum_size = Vector2(800, 330)
	body.add_theme_font_size_override("normal_font_size", 22)
	body.add_theme_font_size_override("bold_font_size", 22)
	body.add_theme_color_override("default_color", Color("e8ecff"))
	vb.add_child(body)
	var show_page := func(i: int):
		body.text = PAGES[i][1]
		for j in tabs.get_child_count():
			(tabs.get_child(j) as Button).modulate = Color.WHITE if j == i else Color(0.65, 0.65, 0.8)
	for i in PAGES.size():
		tabs.add_child(UI.button(PAGES[i][0], func(): show_page.call(i), 140, 18))
	show_page.call(0)
	var close := func():
		Audio.play("back")
		shade.queue_free()
	var cb := UI.button("關閉", close, 220)
	var row := CenterContainer.new()
	row.add_child(cb)
	vb.add_child(row)
	shade.set_meta("close", close)
	(tabs.get_child(0) as Button).grab_focus.call_deferred()
	return shade
