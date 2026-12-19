extends Node
## 音效 / 背景音樂 / 環境音

var sfx_vol := 0.8
var bgm_vol := 0.6
var _pool: Array = []
var _bgm: AudioStreamPlayer
var _bgm2: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _cache := {}
var _cur_bgm := ""
var _cur_amb := ""
var _tw: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_bgm = AudioStreamPlayer.new(); add_child(_bgm)
	_amb = AudioStreamPlayer.new(); add_child(_amb)
	_apply_vol()

func _load(name: String):
	if _cache.has(name): return _cache[name]
	var s = null
	for ext in ["ogg", "wav"]:
		var p := "res://assets/audio/%s.%s" % [name, ext]
		if ResourceLoader.exists(p):
			s = load(p)
			break
	if s is AudioStreamOggVorbis:
		s.loop = name.begins_with("bgm") or name.begins_with("amb")
	_cache[name] = s
	return s

func sfx(name: String, pitch := 1.0) -> void:
	var s = _load(name)
	if s == null: return
	for p in _pool:
		if not p.playing:
			p.stream = s
			p.volume_db = linear_to_db(maxf(0.001, sfx_vol))
			p.pitch_scale = pitch
			p.play()
			return

func sfx_var(name: String, n: int) -> void:
	sfx("%s_%d" % [name, randi() % n], randf_range(0.95, 1.05))

func play_bgm(name: String) -> void:
	if name == _cur_bgm: return
	_cur_bgm = name
	var s = _load(name)
	if s == null: return
	if _tw and _tw.is_valid(): _tw.kill()
	_tw = create_tween()
	if _bgm.playing:
		_tw.tween_property(_bgm, "volume_db", -40.0, 0.8)
	_tw.tween_callback(func():
		_bgm.stream = s
		_bgm.volume_db = -40.0
		_bgm.play())
	_tw.tween_property(_bgm, "volume_db", linear_to_db(maxf(0.001, bgm_vol)), 1.2)

func play_amb(name: String) -> void:
	if name == _cur_amb: return
	_cur_amb = name
	if name == "":
		_amb.stop()
		return
	var s = _load(name)
	if s == null: return
	_amb.stream = s
	_amb.volume_db = linear_to_db(maxf(0.001, bgm_vol * 0.55))
	_amb.play()

func stop_bgm() -> void:
	_cur_bgm = ""
	_bgm.stop()

func _apply_vol() -> void:
	if _bgm:
		_bgm.volume_db = linear_to_db(maxf(0.001, bgm_vol))
	if _amb:
		_amb.volume_db = linear_to_db(maxf(0.001, bgm_vol * 0.55))

func set_vols(s: float, b: float) -> void:
	sfx_vol = s
	bgm_vol = b
	_apply_vol()
