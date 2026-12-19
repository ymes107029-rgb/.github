class_name Level
extends Node3D
## 遊戲關卡根節點：組裝世界、玩家、環境、NPC、動物、載具、建造與介面。

signal ready_to_play

var world: World
var player: Player
var sky: SkyWeather
var loading := true
var _region_timer := 0.0
var builder: BuildSystem

func start_new(on_progress: Callable = Callable()) -> void:
	await _build(on_progress)
	Game.reset_state()
	Inventory.clear()
	Quests.reset()
	_spawn_player(Vector3(8, 0, 30), true)
	for it in [["bread", 2], ["water", 2], ["flashlight", 1]]:
		Inventory.add(it[0], it[1], true)
	Game.in_game = true
	loading = false
	Quests.accept("q_welcome")
	ready_to_play.emit()

func start_loaded(data: Dictionary, on_progress: Callable = Callable()) -> void:
	SaveSystem.pre_apply(data)
	await _build(on_progress)
	SaveSystem.apply(self, data)
	Game.in_game = true
	loading = false
	ready_to_play.emit()

func _build(on_progress: Callable) -> void:
	world = World.new()
	world.name = "World"
	add_child(world)
	if on_progress.is_valid():
		world.progress.connect(on_progress)
	await world.build_all()
	builder = BuildSystem.new()
	builder.name = "Builder"
	add_child(builder)
	sky = SkyWeather.new()
	sky.name = "Sky"
	add_child(sky)
	sky.setup(world)
	if on_progress.is_valid():
		on_progress.call(0.96, "放置居民與動物…")
	await get_tree().process_frame
	Populate.spawn_all(self)
	if on_progress.is_valid():
		on_progress.call(1.0, "完成")

func _spawn_player(pos_xz: Vector3, snap: bool) -> void:
	player = Player.new()
	player.name = "Player"
	add_child(player)
	Game.player = player
	var y: float = world.wd.height_at(pos_xz.x, pos_xz.z) + 1.2 if snap else pos_xz.y
	player.global_position = Vector3(pos_xz.x, y, pos_xz.z)
	player.spawn_point = player.global_position
	player.cam_yaw = PI

func spawn_player_at(p: Vector3) -> void:
	_spawn_player(p, false)

func _process(delta: float) -> void:
	if loading or player == null:
		return
	_region_timer -= delta
	if _region_timer <= 0.0:
		_region_timer = 0.5
		var r: int = world.wd.region_at(player.global_position.x, player.global_position.z)
		if r != Game.current_region:
			Game.current_region = r
			if not (r in Game.visited_regions):
				Game.visited_regions.append(r)
				Game.notify("首次抵達：%s" % WorldData.REGION_NAMES[r], "discover")
				AudioFX.play("discover")
			Game.region_changed.emit(r)
