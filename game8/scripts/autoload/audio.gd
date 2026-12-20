extends Node
## 音樂淡入淡出與音效池（隨機音高、同幀限制）。

const MUSIC_DIR := "res://assets/na/Musics/"
const SFX := {
	"hit": ["Sounds/Game/Hit.wav", "Sounds/Game/Hit2.wav", "Sounds/Game/Hit3.wav"],
	"hit_heavy": ["Sounds/Game/Hit5.wav", "Sounds/Game/Hit6.wav"],
	"kill": ["Sounds/Game/Kill.wav"],
	"slash": ["Sounds/Game/Sword.wav", "Sounds/Game/Sword2.wav"],
	"throw": ["Sounds/Game/MiniImpact.wav"],
	"fire": ["Sounds/Game/Fireball.wav", "Sounds/Game/Fireball2.wav"],
	"explode": ["Sounds/Game/Explosion.wav", "Sounds/Game/Explosion2.wav", "Sounds/Game/Explosion4.wav"],
	"big_explode": ["Sounds/Game/Explosion3.wav"],
	"thunder": ["Sounds/Game/Magic3.wav"],
	"ice": ["Sounds/Game/Magic2.wav"],
	"spirit": ["Sounds/Game/Spirit.wav"],
	"magic": ["Sounds/Game/Magic1.wav"],
	"xp": ["Sounds/Game/Coin.wav"],
	"gold": ["Sounds/Game/Gold1.wav", "Sounds/Game/Gold2.wav"],
	"gold_big": ["Sounds/Game/Gold3.wav"],
	"levelup": ["Sounds/Game/PowerUp1.wav"],
	"powerup": ["Sounds/Game/PowerUp2.wav"],
	"bonus": ["Sounds/Game/Bonus.wav"],
	"hurt": ["Sounds/Game/Hit4.wav"],
	"dash": ["Sounds/Game/Jump.wav"],
	"alert": ["Sounds/Game/Alert.wav"],
	"alert2": ["Sounds/Game/Alert2.wav"],
	"secret": ["Sounds/Game/Secret1.wav"],
	"success": ["Sounds/Game/Success1.wav", "Sounds/Game/Success2.wav"],
	"success_big": ["Sounds/Game/Success3.wav"],
	"gameover": ["Sounds/Game/GameOver.wav"],
	"voice": ["Sounds/Game/Voice1.wav", "Sounds/Game/Voice2.wav", "Sounds/Game/Voice3.wav", "Sounds/Game/Voice4.wav"],
	"strange": ["Sounds/Game/Strange.wav"],
	"fx": ["Sounds/Game/Fx.wav"],
	"ui_move": ["Sounds/Menu/Menu1.wav"],
	"ui_ok": ["Sounds/Menu/Accept.wav"],
	"ui_ok2": ["Sounds/Menu/Accept2.wav"],
	"ui_back": ["Sounds/Menu/Cancel.wav"],
	"ui_open": ["Sounds/Menu/Menu5.wav"],
	"ui_buy": ["Sounds/Menu/Menu9.wav"],
}

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current_music := ""
var _played_this_frame := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 24:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_music_a = AudioStreamPlayer.new()
	_music_a.bus = "Music"
	add_child(_music_a)
	_music_b = AudioStreamPlayer.new()
	_music_b.bus = "Music"
	add_child(_music_b)


func _process(_d: float) -> void:
	_played_this_frame.clear()


func _stream(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(DB.NA + path)
	return _streams[path]


func play(id: String, volume_db: float = 0.0, pitch_var: float = 0.08, pitch: float = 1.0) -> void:
	if G.test_mode or not SFX.has(id):
		return
	var cnt: int = _played_this_frame.get(id, 0)
	if cnt >= 2:
		return
	_played_this_frame[id] = cnt + 1
	var list: Array = SFX[id]
	var path: String = list[randi() % list.size()]
	for p in _players:
		if not p.playing:
			p.stream = _stream(path)
			p.volume_db = volume_db - 2.0 * cnt
			p.pitch_scale = pitch * (1.0 + randf_range(-pitch_var, pitch_var))
			p.play()
			return


func music(name: String, fade: float = 0.8) -> void:
	if G.test_mode or name == _current_music:
		return
	_current_music = name
	var old := _music_a
	_music_a = _music_b
	_music_b = old
	if name != "":
		var st := load(MUSIC_DIR + name + ".ogg") as AudioStreamOggVorbis
		if st:
			st.loop = true
			_music_a.stream = st
			_music_a.volume_db = -30.0
			_music_a.play()
			create_tween().tween_property(_music_a, "volume_db", 0.0, fade)
	if _music_b.playing:
		var tw := create_tween()
		tw.tween_property(_music_b, "volume_db", -40.0, fade)
		tw.tween_callback(_music_b.stop)


func music_pitch(p: float) -> void:
	_music_a.pitch_scale = p
