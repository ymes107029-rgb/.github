extends Node
## 音樂（交叉淡入淡出）與音效池。

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current_music := ""
var _pool: Array[AudioStreamPlayer] = []
var _cache := {}
var _last_play := {}
var listener := Vector3.ZERO
var listener_active := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_a = _make_music()
	_music_b = _make_music()
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)

func _make_music() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = -80
	add_child(p)
	return p

func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
	_cache[path] = s
	return s

var _tweens := {}

func _fade(p: AudioStreamPlayer, to_db: float, t: float, stop_after: bool) -> void:
	if _tweens.has(p) and _tweens[p] and (_tweens[p] as Tween).is_valid():
		(_tweens[p] as Tween).kill()
	var tw := create_tween()
	tw.tween_property(p, "volume_db", to_db, t)
	if stop_after:
		tw.tween_callback(p.stop)
	_tweens[p] = tw

func music(name: String, fade: float = 1.5) -> void:
	if name == _current_music:
		return
	_current_music = name
	var s := _load("res://assets/audio/music/%s.ogg" % name)
	var cur := _music_b
	var nxt := _music_a
	if cur.playing:
		_fade(cur, -60.0, fade, true)
	if s:
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		nxt.stream = s
		nxt.volume_db = -40
		nxt.play()
		_fade(nxt, 0.0, fade, false)
	_music_a = cur
	_music_b = nxt

func stop_music(fade: float = 1.0) -> void:
	_current_music = ""
	for p in [_music_a, _music_b]:
		if p.playing:
			_fade(p, -60.0, fade, true)

func sfx(name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var now := Time.get_ticks_msec()
	if _last_play.has(name) and now - int(_last_play[name]) < 35:
		return
	_last_play[name] = now
	var s := _load("res://assets/audio/sfx/%s.wav" % name)
	if s == null:
		return
	var p: AudioStreamPlayer = null
	for c in _pool:
		if not c.playing:
			p = c
			break
	if p == null:
		p = _pool[0]
		_pool.push_back(_pool.pop_front())
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()

## 依與聽者（玩家）距離衰減的音效。
func sfx_at(name: String, pos: Vector3, volume_db: float = 0.0, pitch: float = 1.0, max_dist: float = 600.0) -> void:
	if listener_active:
		var d := pos.distance_to(listener)
		if d > max_dist:
			return
		volume_db += linear_to_db(clamp(1.0 - d / max_dist, 0.05, 1.0))
	sfx(name, volume_db, pitch)

# ── 持續循環音（風聲等），由飛行場景每格更新音量與音高 ──
var _loops := {}

func loop(name: String, volume_db: float, pitch: float = 1.0) -> void:
	var p: AudioStreamPlayer = _loops.get(name)
	if p == null:
		var s := _load("res://assets/audio/sfx/%s.wav" % name)
		if s == null:
			return
		p = AudioStreamPlayer.new()
		p.bus = "SFX"
		p.stream = s
		add_child(p)
		p.finished.connect(p.play)  # 結束就重播，形成循環
		_loops[name] = p
	if volume_db <= -59.0:
		if p.playing:
			p.stop()
		return
	p.volume_db = volume_db
	p.pitch_scale = clampf(pitch, 0.3, 3.0)
	if not p.playing:
		p.play()

func stop_loops() -> void:
	for p in _loops.values():
		(p as AudioStreamPlayer).stop()
