extends Node
## 開發用：啟動新遊戲並截圖  godot --path . tests/shot.tscn -- out.png [x y] [season] [hour] [weather]
var main
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/shot.png"
	main = load("res://scenes/main/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	UI.close_all()
	main.start_new("測試")
	if args.size() > 3:
		TimeManager.season = int(args[3]); main.world.apply_season(TimeManager.season)
	if args.size() > 2:
		main.player.place_at_cell(Vector2i(int(args[1]), int(args[2])))
	if args.size() > 4:
		TimeManager.minute = int(args[4]) * 60
	if args.size() > 5:
		WeatherManager.set_weather(int(args[5]))
	for i in 30: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()
