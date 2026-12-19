extends Node
## 開發用：進入各室內場景與區域並截圖
var main
func shot(path: String) -> void:
	for i in 20: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func _ready() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	main = load("res://scenes/main/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	for i in 3: await get_tree().process_frame
	UI.close_all()
	main.start_new("測試")
	TimeManager.minute = 11 * 60
	for id in ["house", "shop_seed", "shop_tool", "restaurant", "home_hua", "cave", "shop_animal"]:
		main.enter_interior(id, Vector2i(63, 40))
		await get_tree().create_timer(1.2).timeout
		await shot(dir + "/in_%s.png" % id)
		main.exit_interior()
		await get_tree().create_timer(1.0).timeout
	var spots := {"village": [70, 14], "lake": [31, 14], "forest": [20, 44], "mountain": [108, 12], "beach": [66, 82], "secret": [20, 85], "pasture": [100, 55]}
	for k in spots:
		GameManager.unlocked_regions[k] = true
		main.player.place_at_cell(Vector2i(spots[k][0], spots[k][1]))
		await get_tree().create_timer(0.8).timeout
		await shot(dir + "/at_%s.png" % k)
	print("done")
	get_tree().quit()
