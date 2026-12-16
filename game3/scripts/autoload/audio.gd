extends Node
## 音效與音樂管理：Music / SFX 兩條匯流排、音樂交叉淡入、3D 音效。

var _streams := {}
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_name := ""
var _pool: Array[AudioStreamPlayer] = []
var _fades := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	if AudioServer.get_bus_index("SFX") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	for i in 12:
		_pool.append(_make_player("SFX"))
	apply_volumes()

func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func stream(name: String) -> AudioStream:
	if _streams.has(name):
		return _streams[name]
	var path := "res://assets/audio/%s.ogg" % name
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
	_streams[name] = s
	return s

func _db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)

func apply_volumes() -> void:
	var s: Dictionary = Game.settings
	AudioServer.set_bus_volume_db(0, _db(s["master"]))
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	if mi >= 0:
		AudioServer.set_bus_volume_db(mi, _db(s["music"]))
	if si >= 0:
		AudioServer.set_bus_volume_db(si, _db(s["sfx"]))

func play_music(name: String, fade := 1.2) -> void:
	if name == _music_name:
		return
	_music_name = name
	var s := stream(name)
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	if s is AudioStreamOggVorbis:
		s.loop = true
	if old.playing:
		_fade_out(old, fade)
	if _fades.has(_music_a) and _fades[_music_a].is_valid():
		_fades[_music_a].kill()
	if s:
		_music_a.stream = s
		_music_a.volume_db = -40.0
		_music_a.play()
		var tw2 := create_tween()
		tw2.tween_property(_music_a, "volume_db", 0.0, fade)
		_fades[_music_a] = tw2

func _fade_out(p: AudioStreamPlayer, fade: float) -> void:
	if _fades.has(p) and _fades[p].is_valid():
		_fades[p].kill()
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -40.0, fade)
	tw.tween_callback(p.stop)
	_fades[p] = tw

func stop_music(fade := 1.0) -> void:
	_music_name = ""
	for p in [_music_a, _music_b]:
		if p.playing:
			_fade_out(p, fade)

func current_music() -> String:
	return _music_name

func sfx(name: String, volume_db := 0.0, pitch_var := 0.0) -> void:
	var s := stream(name)
	if s == null:
		return
	var p: AudioStreamPlayer = null
	for c in _pool:
		if not c.playing:
			p = c
			break
	if p == null:
		p = _pool[0]
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()

## 在世界中某一點播放 3D 音效（節點掛在 parent 底下，播完自動釋放）。
func sfx_at(name: String, pos: Vector3, parent: Node, volume_db := 0.0, pitch_var := 0.05) -> void:
	var s := stream(name)
	if s == null or parent == null or not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = "SFX"
	p.volume_db = volume_db
	p.unit_size = 6.0
	p.max_distance = 40.0
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
