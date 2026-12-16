extends Node
## 音訊：建立 Music／SFX 匯流排、音效池、背景音樂。

const SFX_NAMES := ["tick", "click", "hover", "back", "miss", "combo", "fork", "fail", "clear", "buy", "deny",
	"count", "go", "pause", "unlock", "secret", "rank", "meow"]

var music: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _sfx := {}
var _music_id := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
	for n in SFX_NAMES:
		_sfx[n] = load("res://assets/audio/sfx/%s.wav" % n)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)


func set_volumes(master: float, mus: float, sfx: float) -> void:
	_set_bus("Master", master)
	_set_bus("Music", mus)
	_set_bus("SFX", sfx)


func _set_bus(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


func play(name: String, pitch := 1.0, vol_db := 0.0) -> void:
	if not _sfx.has(name):
		return
	for p in _pool:
		if not p.playing:
			p.stream = _sfx[name]
			p.pitch_scale = pitch
			p.volume_db = vol_db
			p.play()
			return
	_pool[0].stream = _sfx[name]
	_pool[0].play()


## 播放循環背景音樂（title / workshop / ending）
func play_music(id: String, loop := true) -> void:
	if _music_id == id and music.playing:
		return
	_music_id = id
	var st = load("res://assets/audio/music/%s.ogg" % id)
	if st is AudioStreamOggVorbis:
		st = st.duplicate()
		st.loop = loop
	music.stream = st
	music.volume_db = 0.0
	music.play()


## 播放某首歌的試聽（四軌同步）
func play_preview(song_id: String) -> void:
	var key := "preview:" + song_id
	if _music_id == key and music.playing:
		return
	_music_id = key
	music.stream = Game.make_song_stream(song_id)
	var ch := Game.load_chart(song_id)
	var start := float(ch.get("length", 60.0)) * 0.3
	music.volume_db = -40.0
	music.play(start)
	create_tween().tween_property(music, "volume_db", 0.0, 0.8)


func stop_music() -> void:
	_music_id = ""
	music.stop()
