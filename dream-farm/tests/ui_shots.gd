extends Node
## 開發用：開啟各畫面並截圖到指定資料夾
var main
func shot(path: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "/tmp"
	main = load("res://scenes/main/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	for i in 3: await get_tree().process_frame
	await shot(dir + "/ui_title.png")
	UI.close_all()
	main.start_new("小明")
	InventoryManager.add("carrot", 12); InventoryManager.add("egg", 5); InventoryManager.add("fish_carp", 3); InventoryManager.add("f_sofa", 1); InventoryManager.add("salad_veg", 2); InventoryManager.add("coal", 8)
	GameManager.money = 12345
	var AM := AnimalManager
	AM.buy_animal("chicken"); UI.close_all(); AM.buy_animal("cow"); UI.close_all(); AM.adopt_pet("cat"); UI.close_all()
	for n in ["inventory", "quests", "map", "build", "animals", "book", "cook", "pause", "stats", "help", "settings", "saveload"]:
		UI.open(n)
		await shot(dir + "/ui_%s.png" % n)
		UI.close_all()
	UI.open_shop("shop_seed"); await shot(dir + "/ui_shop_seed.png"); UI.close_all()
	UI.open_shop("shop_tool"); await shot(dir + "/ui_shop_tool.png"); UI.close_all()
	UI.open_dialogue("mei"); await shot(dir + "/ui_dialogue.png"); UI.close_all()
	UI.day_summary(); await shot(dir + "/ui_summary.png"); UI.close_all()
	print("done")
	get_tree().quit()
