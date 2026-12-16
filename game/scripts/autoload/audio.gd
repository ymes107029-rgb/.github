extends Node
## 音樂（交叉淡入淡出）與音效池。

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const POOL_SIZE := 14

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active: AudioStreamPlayer
var current_track := ""
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _last_play := {}
var _fades := {}   # 每個音樂播放器目前的淡入淡出補間

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	_active = _music_a
	for i in POOL_SIZE:
		_pool.append(_make_player("SFX"))
	apply_volumes()

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")

func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func _vol_db(v: float) -> float:
	return linear_to_db(maxf(v, 0.0001))

func apply_volumes() -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	var s: Dictionary = get_node("/root/Game").settings
	AudioServer.set_bus_volume_db(0, _vol_db(float(s["master"])))
	AudioServer.set_bus_mute(0, float(s["master"]) <= 0.001)
	var mi := AudioServer.get_bus_index("Music")
	AudioServer.set_bus_volume_db(mi, _vol_db(float(s["music"])))
	AudioServer.set_bus_mute(mi, float(s["music"]) <= 0.001)
	var si := AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_volume_db(si, _vol_db(float(s["sfx"])))
	AudioServer.set_bus_mute(si, float(s["sfx"]) <= 0.001)

func play_music(track: String, fade := 1.2) -> void:
	if track == current_track:
		return
	current_track = track
	var old := _active
	var nxt := _music_b if _active == _music_a else _music_a
	_active = nxt
	# 先取消兩個播放器上還在進行的淡入淡出，避免舊的「淡出後停止」關掉新音樂
	for p in [old, nxt]:
		if _fades.has(p) and _fades[p].is_valid():
			_fades[p].kill()
		_fades.erase(p)
	if track != "":
		var stream = load(MUSIC_DIR + track + ".ogg")
		if stream is AudioStreamOggVorbis:
			stream.loop = true
		nxt.stream = stream
		nxt.volume_db = -40.0
		nxt.play()
		var t := create_tween()
		t.tween_property(nxt, "volume_db", 0.0, fade)
		_fades[nxt] = t
	else:
		nxt.stop()
	if old.playing:
		var t2 := create_tween()
		t2.tween_property(old, "volume_db", -40.0, fade)
		t2.tween_callback(func():
			if old != _active:
				old.stop())
		_fades[old] = t2

func stop_music(fade := 1.0) -> void:
	play_music("", fade)

func play(sfx_name: String, pitch_var := 0.0, volume_db := 0.0, pitch := 1.0) -> void:
	# 同一音效 30 毫秒內不重複，避免爆音
	var now := Time.get_ticks_msec()
	if _last_play.has(sfx_name) and now - int(_last_play[sfx_name]) < 30:
		return
	_last_play[sfx_name] = now
	if not _cache.has(sfx_name):
		var path := SFX_DIR + sfx_name + ".wav"
		if not ResourceLoader.exists(path):
			return
		_cache[sfx_name] = load(path)
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = _cache[sfx_name]
	p.pitch_scale = maxf(0.05, pitch + randf_range(-pitch_var, pitch_var))
	p.volume_db = volume_db
	p.play()
