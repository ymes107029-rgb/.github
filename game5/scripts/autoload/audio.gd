extends Node
## 音樂與音效管理：Music / SFX 兩條匯流排、音樂淡入淡出、音效播放池。

const SFX_NAMES := ["click", "place", "sell", "upgrade", "shoot", "hit", "pulse", "freeze", "flame",
	"chomp", "mortar", "beam", "buzz", "pop", "leak", "wave", "season", "win", "lose", "seed",
	"skill", "roar", "error", "coin"]
const MUSIC_NAMES := ["menu", "spring", "summer", "autumn", "winter", "boss", "night"]

var _sfx: Dictionary = {}
var _music: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current_music := ""
var _last_play := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	for n in SFX_NAMES:
		var path := "res://assets/audio/sfx_%s.wav" % n
		if ResourceLoader.exists(path):
			_sfx[n] = load(path)
	for n in MUSIC_NAMES:
		var path := "res://assets/audio/music_%s.ogg" % n
		if ResourceLoader.exists(path):
			var s: AudioStream = load(path)
			if s is AudioStreamOggVorbis:
				s.loop = true
			_music[n] = s
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_music_a = AudioStreamPlayer.new()
	_music_b = AudioStreamPlayer.new()
	for m in [_music_a, _music_b]:
		m.bus = "Music"
		add_child(m)
	Game.settings_changed.connect(apply_volumes)
	apply_volumes()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


func _db(v: float) -> float:
	return linear_to_db(maxf(v, 0.0001))


func apply_volumes() -> void:
	var s: Dictionary = Game.settings
	AudioServer.set_bus_volume_db(0, _db(s.master))
	AudioServer.set_bus_mute(0, s.master <= 0.001)
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_volume_db(mi, _db(s.music))
	AudioServer.set_bus_mute(mi, s.music <= 0.001)
	AudioServer.set_bus_volume_db(si, _db(s.sfx))
	AudioServer.set_bus_mute(si, s.sfx <= 0.001)


func play(sfx_name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _sfx.has(sfx_name):
		return
	# 同一音效 40 毫秒內不重複，避免大量攻擊時爆音
	var now := Time.get_ticks_msec()
	if now - int(_last_play.get(sfx_name, -1000)) < 40:
		return
	_last_play[sfx_name] = now
	for p in _players:
		if not p.playing:
			p.stream = _sfx[sfx_name]
			p.volume_db = volume_db
			p.pitch_scale = pitch * randf_range(0.95, 1.05)
			p.play()
			return


func play_music(music_name: String) -> void:
	if music_name == _current_music or not _music.has(music_name):
		return
	_current_music = music_name
	var old := _music_a if _music_a.playing else _music_b
	var new := _music_b if old == _music_a else _music_a
	new.stream = _music[music_name]
	new.volume_db = -30.0
	new.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(new, "volume_db", 0.0, 1.2)
	if old.playing:
		tw.tween_property(old, "volume_db", -40.0, 1.2)
		tw.chain().tween_callback(old.stop)


func stop_music() -> void:
	_current_music = ""
	_music_a.stop()
	_music_b.stop()
