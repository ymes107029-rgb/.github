extends Screen
## 農場總覽

func build() -> void:
	frame("農場總覽", Vector2(900, 600))
	QuestManager.refresh_stats()
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 60)
	g.add_theme_constant_override("v_separation", 8)
	var ripe := 0
	for c in FarmingManager.crops:
		if FarmingManager.is_ripe(c): ripe += 1
	var rows := [
		["玩家", GameManager.player_name], ["日期", TimeManager.date_text()], ["金錢", UIKit.money_text(GameManager.money)],
		["累積收入", UIKit.money_text(GameManager.total_earned)], ["房屋", Data.house_tiers[GameManager.house_tier].name],
		["農地等級", str(GameManager.farm_level)], ["田裡作物", "%d 株（可收成 %d）" % [FarmingManager.crops.size(), ripe]],
		["農場動物", "%d 隻" % AnimalManager.farm_animals.size()], ["寵物", "%d 隻" % AnimalManager.pets.size()],
		["收成總數", str(GameManager.stat("harvest_total"))], ["釣到的魚", "%d 條（%d 種）" % [GameManager.stat("fish_total"), GameManager.stat("fish_kinds")]],
		["料理次數", str(GameManager.stat("cook_total"))], ["採集次數", str(GameManager.stat("forage_total"))],
		["已解鎖區域", "%d / 8" % GameManager.unlocked_regions.size()], ["已完成任務", "%d / %d" % [QuestManager.done.size(), Data.quest_list.size()]],
		["成就", "%d / %d" % [QuestManager.ach_done.size(), Data.achievements.size()]], ["遊玩時間", "%d 分鐘" % (int(GameManager.play_seconds) / 60)],
		["最高好感", "%d 顆心" % NPCManager.max_hearts()],
	]
	for r in rows:
		g.add_child(UIKit.label(r[0], 20, UITheme.INK_SOFT))
		g.add_child(UIKit.label(r[1], 20))
	body.add_child(UIKit.scroll(g, 460))
	var tl := UIKit.label("工具：" + "　".join(Data.tools.map(func(t): return GameManager.tool_name(t.id))), 16, UITheme.INK_SOFT)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(tl)
