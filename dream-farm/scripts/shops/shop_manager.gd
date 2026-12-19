extends Node
## 商店：買、賣、升級、擴建、修理

signal changed

func shop(id: String) -> Dictionary:
	return Data.shops.get(id, {})

## 取得商店分頁 [[名稱, [entry...]]...]
func tabs(id: String) -> Array:
	var t: Array = shop(id).tabs.duplicate(true)
	if id == "shop_animal":
		t.append(["牧場擴建", ["house:coop", "house:barn", "house:sheep", "house:pond"]])
	elif id == "shop_furniture":
		t.append(["房屋與農地", ["house:upgrade", "house:expand", "farm:expand"]])
	elif id == "shop_tool":
		t.append(["修理", ["repair:hoe", "repair:can", "repair:axe", "repair:pickaxe", "repair:sickle", "repair:rod"]])
	return t

const UPG_ORE := ["", "copper_ore", "iron_ore", "gold_ore"]

## entry 轉為顯示資訊 {name, desc, price, icon, ok, why, kind, key}
func describe(e: String) -> Dictionary:
	var p := e.split(":")
	if p.size() == 1:
		var it := Data.item(e)
		if it.is_empty():
			var r = Data.recipes.get(e, null)
			return {"name": e, "price": 0, "desc": "", "icon": null, "ok": false, "why": ""}
		return {"name": it.name, "desc": it.desc, "price": int(it.price), "icon": Data.icon(e), "ok": true, "why": "", "kind": "item", "key": e}
	var k: String = p[0]
	var v: String = p[1]
	match k:
		"animal":
			var a = Data.animals[v]
			var room := AnimalManager.housing_room(a.home)
			return {"name": a.name, "desc": a.desc + "（%s %d/%d）" % [_home_name(a.home), AnimalManager.count_home(a.home), AnimalManager.housing_cap(a.home)], "price": int(a.price),
				"icon": AnimalManager.species_icon(v), "ok": room > 0, "why": "" if room > 0 else "%s已住滿，先擴建吧。" % _home_name(a.home), "kind": "animal", "key": v}
		"pet":
			var pd = Data.pets[v]
			var has := AnimalManager.pets.size() >= 2
			return {"name": pd.name, "desc": "忠實的夥伴，陪你在農場生活（最多 2 隻）。", "price": 1500,
				"icon": AnimalManager.species_icon(v), "ok": not has, "why": "" if not has else "最多只能養 2 隻寵物。", "kind": "pet", "key": v}
		"upgrade":
			var lv: int = GameManager.tool_level[v]
			var tn := ""
			for t in Data.tools:
				if t.id == v: tn = t.name
			if lv >= 3:
				return {"name": "%s（已達最高）" % GameManager.tool_name(v), "desc": "已經是黃金等級了。", "price": 0, "icon": Data.icon("tool_%s_%d" % [v, lv]), "ok": false, "why": "已達最高等級。", "kind": "upgrade", "key": v}
			var price: int = Data.tool_prices[lv + 1]
			var ore: String = UPG_ORE[lv + 1]
			var have := InventoryManager.count(ore)
			var ok := have >= 5
			return {"name": "%s → %s" % [GameManager.tool_name(v), Data.tool_levels[lv + 1] + tn],
				"desc": "需要 %s ×5（持有 %d）。升級後效率與範圍提升。" % [Data.item_name(ore), have], "price": price,
				"icon": Data.icon("tool_%s_%d" % [v, lv + 1]), "ok": ok, "why": "" if ok else "材料不足：需要 %s ×5。" % Data.item_name(ore), "kind": "upgrade", "key": v}
		"repair":
			var cur: int = GameManager.tool_dur.get(v, 0)
			var mx: int = GameManager.max_dur(v)
			var cost: int = int(ceil((mx - cur) * (3 + GameManager.tool_level[v] * 2)))
			return {"name": "修理 " + GameManager.tool_name(v), "desc": "耐久 %d / %d" % [cur, mx], "price": cost,
				"icon": Data.icon("tool_%s_%d" % [v, GameManager.tool_level[v]]), "ok": cur < mx, "why": "" if cur < mx else "不需要修理。", "kind": "repair", "key": v}
		"house":
			if v == "upgrade":
				var nt := GameManager.house_tier + 1
				if nt >= Data.house_tiers.size():
					return {"name": "房屋升級", "desc": "已經是最大的農場住宅。", "price": 0, "icon": Data.ui_icon("build"), "ok": false, "why": "已達最高等級。", "kind": "house", "key": v}
				var t = Data.house_tiers[nt]
				return {"name": "升級為" + t.name, "desc": "室內 %d×%d，可擺放更多家具。" % [t.iw, t.ih], "price": int(t.price), "icon": Data.ui_icon("build"), "ok": true, "why": "", "kind": "house", "key": v}
			if v == "expand":
				var n: int = GameManager.house_extra
				if n >= 2:
					return {"name": "室內擴建", "desc": "已經擴建到最大。", "price": 0, "icon": Data.ui_icon("build"), "ok": false, "why": "已達上限。", "kind": "house", "key": v}
				return {"name": "室內擴建（第 %d 次）" % (n + 1), "desc": "室內寬 +2、深 +1。", "price": int(Data.house_expand[n]), "icon": Data.ui_icon("build"), "ok": true, "why": "", "kind": "house", "key": v}
			# 動物屋擴建
			var lv: int = GameManager.animal_housing.get(v, 0)
			if lv >= 2:
				return {"name": _home_name(v) + "擴建", "desc": "已經是最大。", "price": 0, "icon": Data.ui_icon("animal"), "ok": false, "why": "已達上限。", "kind": "housing", "key": v}
			var cap: Array = Data.animal_cap[v]
			return {"name": "%s擴建 → %d 隻" % [_home_name(v), cap[lv + 1]], "desc": "目前容量 %d 隻。" % cap[lv], "price": int(Data.animal_price[lv + 1]), "icon": Data.ui_icon("animal"), "ok": true, "why": "", "kind": "housing", "key": v}
		"farm":
			var lv: int = GameManager.farm_level
			if lv >= Data.farm_levels.size() - 1:
				return {"name": "農地擴建", "desc": "農地已是最大。", "price": 0, "icon": Data.ui_icon("farm"), "ok": false, "why": "已達上限。", "kind": "farm", "key": v}
			var r = Data.farm_levels[lv + 1]
			return {"name": "農地擴建（第 %d 級）" % (lv + 1), "desc": "可耕作範圍擴大為 %d×%d 格。" % [r[2] - r[0] + 1, r[3] - r[1] + 1], "price": int(r[4]), "icon": Data.ui_icon("farm"), "ok": true, "why": "", "kind": "farm", "key": v}
	return {"name": e, "price": 0, "desc": "", "icon": null, "ok": false, "why": ""}

func _home_name(h: String) -> String:
	return {"coop": "雞舍", "barn": "牛棚", "sheep": "羊圈", "pond": "鴨池"}.get(h, h)

## 購買。回傳錯誤訊息，空字串代表成功。amount 只對一般物品有意義
func buy(e: String, amount := 1) -> String:
	var d := describe(e)
	if not d.ok:
		return d.why if d.why != "" else "目前無法購買。"
	var total: int = int(d.price) * amount
	if GameManager.money < total:
		return "金錢不足。"
	match d.kind:
		"item":
			if not InventoryManager.can_add(e, amount):
				return "背包空間不足。"
			GameManager.spend(total)
			InventoryManager.add(e, amount)
			var it := Data.item(e)
			if it.cat == "furniture" or it.cat == "decor":
				GameManager.stat_add("furniture_bought", amount)
		"animal":
			GameManager.spend(total)
			AnimalManager.buy_animal(d.key)
		"pet":
			GameManager.spend(total)
			AnimalManager.adopt_pet(d.key)
		"upgrade":
			var lv: int = GameManager.tool_level[d.key]
			InventoryManager.remove(UPG_ORE[lv + 1], 5)
			GameManager.spend(total)
			GameManager.tool_level[d.key] = lv + 1
			GameManager.tool_dur[d.key] = GameManager.max_dur(d.key)
			if d.key == "can": GameManager.flags["water"] = ToolActions.CAN_CAP[lv + 1]
			GameManager.emit_event("upgrade_tool", d.key, 1)
			QuestManager.refresh_stats()
			AudioManager.sfx("build")
		"repair":
			GameManager.spend(total)
			GameManager.tool_dur[d.key] = GameManager.max_dur(d.key)
			AudioManager.sfx("build")
		"house":
			GameManager.money += 0
			var msg := BuildingManager.upgrade_house() if d.key == "upgrade" else BuildingManager.expand_house() if d.key == "expand" else ""
			if d.key in ["coop", "barn", "sheep", "pond"]:
				pass
			if msg != "": return msg
		"housing":
			GameManager.spend(total)
			GameManager.animal_housing[d.key] = int(GameManager.animal_housing.get(d.key, 0)) + 1
			AudioManager.sfx("build")
		"farm":
			var msg := BuildingManager.expand_farm()
			if msg != "": return msg
	changed.emit()
	GameManager.money_changed.emit(GameManager.money)
	if d.kind == "item": AudioManager.sfx("coin")
	return ""

func sell(id: String, amount: int) -> String:
	if not Data.is_sellable(id): return "這個東西賣不掉。"
	var have := InventoryManager.count(id)
	amount = mini(amount, have)
	if amount <= 0: return "沒有這個物品。"
	var per := Data.sell_price(id)
	InventoryManager.remove(id, amount)
	GameManager.add_money(per * amount)
	GameManager.stat_add("sold_total", amount)
	GameManager.emit_event("sell", id, amount)
	AudioManager.sfx("sell")
	changed.emit()
	return ""

func sellable_stacks() -> Array:
	var seen := {}
	var out := []
	for s in InventoryManager.slots:
		if s != null and not seen.has(s.id) and Data.is_sellable(s.id):
			seen[s.id] = true
			out.append(s.id)
	return out
