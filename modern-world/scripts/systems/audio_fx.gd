extends Node
## 程式生成的音效與音樂（Autoload: AudioFX）。所有聲音皆由程式合成，無外部素材。

const RATE := 22050
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _loops: Dictionary = {}
var _ready_flag := false
var _music_player: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_generate_all()
	_ready_flag = true

# ---------------- 合成工具 ----------------
func _wav(data: PackedFloat32Array, loop := false, rate := RATE) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = data.size()
	return w

func _noise(n: int, seed_v := 1) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var d := PackedFloat32Array()
	d.resize(n)
	for i in n:
		d[i] = rng.randf() * 2.0 - 1.0
	return d

func _lowpass(d: PackedFloat32Array, a: float) -> PackedFloat32Array:
	var y := 0.0
	var out := PackedFloat32Array()
	out.resize(d.size())
	for i in d.size():
		y += a * (d[i] - y)
		out[i] = y
	return out

func _env(d: PackedFloat32Array, attack: float, decay_pow: float) -> PackedFloat32Array:
	var n := d.size()
	for i in n:
		var t := float(i) / n
		var e := minf(t / maxf(attack, 0.0001), 1.0) * pow(1.0 - t, decay_pow)
		d[i] *= e
	return d

func _tone(freq: float, dur: float, kind := "sine", vol := 0.5, decay := 3.0) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var d := PackedFloat32Array()
	d.resize(n)
	for i in n:
		var t := float(i) / RATE
		var ph := t * freq
		var s := 0.0
		match kind:
			"sine": s = sin(TAU * ph)
			"tri": s = 2.0 * absf(2.0 * (ph - floor(ph + 0.5))) - 1.0
			"saw": s = 2.0 * (ph - floor(ph + 0.5))
			"square": s = 1.0 if fposmod(ph, 1.0) < 0.5 else -1.0
		d[i] = s * vol
	return _env(d, 0.02, decay)

func _mix(a: PackedFloat32Array, b: PackedFloat32Array, offset := 0) -> PackedFloat32Array:
	var n := maxi(a.size(), b.size() + offset)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in a.size():
		out[i] = a[i]
	for i in b.size():
		out[i + offset] += b[i]
	return out

func _generate_all() -> void:
	# 腳步
	var step := _env(_lowpass(_noise(int(RATE * 0.12), 3), 0.18), 0.02, 4.0)
	for i in step.size(): step[i] *= 1.3
	_streams["step"] = _wav(step)
	var step2 := _env(_lowpass(_noise(int(RATE * 0.14), 5), 0.3), 0.02, 3.0)
	_streams["step_grass"] = _wav(step2)
	var run := _env(_lowpass(_noise(int(RATE * 0.1), 7), 0.35), 0.02, 3.0)
	for i in run.size(): run[i] *= 1.4
	_streams["run"] = _wav(run)
	# 跳躍/落地
	var jump := PackedFloat32Array()
	jump.resize(int(RATE * 0.25))
	for i in jump.size():
		var t := float(i) / RATE
		jump[i] = sin(TAU * (180.0 + 500.0 * t) * t) * 0.3
	_streams["jump"] = _wav(_env(jump, 0.05, 2.0))
	var land := _env(_lowpass(_noise(int(RATE * 0.2), 9), 0.08), 0.01, 3.5)
	for i in land.size(): land[i] *= 2.0
	_streams["land"] = _wav(land)
	# 互動 / 拾取 / 發現 / 任務
	_streams["interact"] = _wav(_mix(_tone(660.0, 0.08, "sine", 0.4, 4.0), _tone(880.0, 0.1, "sine", 0.3, 4.0), int(RATE * 0.04)))
	_streams["pickup"] = _wav(_mix(_tone(784.0, 0.1, "sine", 0.35, 4.0), _tone(1175.0, 0.16, "sine", 0.3, 4.0), int(RATE * 0.07)))
	var arp := PackedFloat32Array()
	for k in 4:
		arp = _mix(arp, _tone([523.0, 659.0, 784.0, 1047.0][k], 0.35, "tri", 0.3, 2.5), int(RATE * 0.12 * k))
	_streams["discover"] = _wav(arp)
	var q := PackedFloat32Array()
	for k in 3:
		q = _mix(q, _tone([440.0, 554.0, 659.0][k], 0.3, "sine", 0.35, 2.5), int(RATE * 0.1 * k))
	_streams["quest"] = _wav(q)
	var qd := PackedFloat32Array()
	for k in 5:
		qd = _mix(qd, _tone([523.0, 659.0, 784.0, 1047.0, 1319.0][k], 0.4, "tri", 0.3, 2.0), int(RATE * 0.1 * k))
	_streams["quest_done"] = _wav(qd)
	_streams["eat"] = _wav(_env(_lowpass(_noise(int(RATE * 0.25), 11), 0.25), 0.05, 2.0))
	_streams["ui_click"] = _wav(_tone(900.0, 0.05, "sine", 0.3, 5.0))
	_streams["ui_back"] = _wav(_tone(500.0, 0.07, "sine", 0.3, 5.0))
	_streams["build"] = _wav(_mix(_env(_lowpass(_noise(int(RATE * 0.12), 13), 0.12), 0.01, 3.0), _tone(160.0, 0.12, "sine", 0.4, 4.0)))
	_streams["remove"] = _wav(_env(_lowpass(_noise(int(RATE * 0.2), 14), 0.1), 0.01, 2.5))
	_streams["chop"] = _wav(_mix(_env(_lowpass(_noise(int(RATE * 0.1), 15), 0.2), 0.005, 4.0), _tone(120.0, 0.1, "sine", 0.5, 5.0)))
	_streams["mine"] = _wav(_mix(_env(_noise(int(RATE * 0.06), 16), 0.002, 6.0), _tone(1400.0, 0.1, "sine", 0.2, 6.0)))
	_streams["splash"] = _wav(_env(_lowpass(_noise(int(RATE * 0.5), 17), 0.15), 0.03, 2.0))
	_streams["door"] = _wav(_door_creak())
	_streams["horn"] = _wav(_mix(_tone(392.0, 0.5, "saw", 0.18, 0.7), _tone(494.0, 0.5, "saw", 0.18, 0.7)))
	_streams["bark"] = _wav(_env(_lowpass(_mix(_tone(300.0, 0.15, "saw", 0.4, 4.0), _noise(int(RATE * 0.15), 18), 0), 0.3), 0.02, 3.0))
	_streams["meow"] = _wav(_meow())
	for i in 3:
		_streams["bird%d" % i] = _wav(_chirp(i))
	# 循環音
	_streams["engine"] = _wav(_engine_loop(), true)
	_streams["rain"] = _wav(_lowpass(_noise(RATE * 2, 21), 0.55), true)
	_streams["rain_heavy"] = _wav(_scale(_lowpass(_noise(RATE * 2, 22), 0.7), 1.6), true)
	_streams["wind"] = _wav(_wind_loop(), true)
	_streams["waves"] = _wav(_waves_loop(), true)
	_streams["crickets"] = _wav(_crickets_loop(), true)
	_streams["music"] = _wav(_music(), true, 16000)

func _scale(d: PackedFloat32Array, k: float) -> PackedFloat32Array:
	for i in d.size(): d[i] *= k
	return d

func _door_creak() -> PackedFloat32Array:
	var n := int(RATE * 0.6)
	var d := PackedFloat32Array()
	d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var f := 110.0 + 60.0 * sin(t * 9.0) + 40.0 * t
		ph += f / RATE
		d[i] = (2.0 * (ph - floor(ph + 0.5))) * 0.18 * sin(PI * t)
	return d

func _meow() -> PackedFloat32Array:
	var n := int(RATE * 0.5)
	var d := PackedFloat32Array()
	d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var f := 500.0 + 350.0 * sin(PI * t) - 150.0 * t
		ph += f / RATE
		d[i] = (sin(TAU * ph) + 0.4 * sin(TAU * ph * 2.0)) * 0.25 * sin(PI * t)
	return d

func _chirp(v: int) -> PackedFloat32Array:
	var n := int(RATE * 0.5)
	var d := PackedFloat32Array()
	d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var pulse := 1.0 if fposmod(t * (3.0 + v * 2.0), 1.0) < 0.5 else 0.0
		var f := (2200.0 + 800.0 * v) + 900.0 * sin(t * 18.0) * pulse
		ph += f / RATE
		d[i] = sin(TAU * ph) * 0.12 * pulse * sin(PI * t)
	return d

func _engine_loop() -> PackedFloat32Array:
	var n := int(RATE * 0.5)
	var d := PackedFloat32Array()
	d.resize(n)
	for i in n:
		var t := float(i) / RATE
		var base := 55.0
		var s := sin(TAU * base * t) + 0.6 * sin(TAU * base * 2.0 * t) + 0.4 * sin(TAU * base * 3.0 * t) + 0.25 * sin(TAU * base * 5.0 * t + 1.0)
		var tremolo := 0.8 + 0.2 * sin(TAU * 20.0 * t)
		d[i] = s * 0.18 * tremolo
	return d

func _wind_loop() -> PackedFloat32Array:
	var n := RATE * 4
	var raw := _lowpass(_noise(n, 31), 0.04)
	for i in n:
		var t := float(i) / n
		raw[i] *= 5.0 * (0.6 + 0.4 * sin(TAU * t * 2.0))
	return raw

func _waves_loop() -> PackedFloat32Array:
	var n := RATE * 6
	var raw := _lowpass(_noise(n, 32), 0.12)
	for i in n:
		var t := float(i) / n
		var swell := pow(0.5 + 0.5 * sin(TAU * t * 1.0 - 1.2), 2.0)
		raw[i] *= 3.2 * (0.25 + 0.75 * swell)
	return raw

func _crickets_loop() -> PackedFloat32Array:
	var n := RATE * 2
	var d := PackedFloat32Array()
	d.resize(n)
	for i in n:
		var t := float(i) / RATE
		var gate := 1.0 if fposmod(t * 6.0, 1.0) < 0.55 else 0.0
		d[i] = sin(TAU * 4300.0 * t) * 0.06 * gate
	return d

## 輕柔的環境音樂：五聲音階琶音 + 長音墊（24 秒循環，16 kHz）
func _music() -> PackedFloat32Array:
	var rate := 16000
	var dur := 24.0
	var n := int(rate * dur)
	var d := PackedFloat32Array()
	d.resize(n)
	var chords := [[261.63, 329.63, 392.0], [220.0, 261.63, 329.63], [174.61, 220.0, 261.63], [196.0, 246.94, 293.66]]
	var penta := [0, 2, 4, 7, 9, 12, 14]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# 長音墊
	for c in 4:
		var start := int(rate * c * 6.0)
		for note in chords[c]:
			for i in int(rate * 6.0):
				var t := float(i) / rate
				var env := sin(PI * t / 6.0)
				d[(start + i) % n] += sin(TAU * note * 0.5 * t) * 0.045 * env + sin(TAU * note * t) * 0.02 * env
	# 琶音旋律
	for k in 48:
		var tstart := k * 0.5
		var base: float = chords[int(tstart / 6.0) % 4][0]
		var semi: int = penta[rng.randi() % penta.size()]
		var f: float = base * pow(2.0, semi / 12.0)
		if rng.randf() < 0.3:
			continue
		var s0 := int(tstart * rate)
		for i in int(rate * 1.4):
			var t2 := float(i) / rate
			d[(s0 + i) % n] += sin(TAU * f * t2) * 0.08 * exp(-t2 * 3.2)
	return d

# ---------------- 播放 ----------------
func play(name: String, volume := 1.0, pitch := 1.0) -> void:
	if not _ready_flag or not _streams.has(name):
		return
	for p in _pool:
		if not p.playing:
			p.stream = _streams[name]
			p.volume_db = linear_to_db(maxf(0.0001, volume * Game.settings["sfx_volume"]))
			p.pitch_scale = pitch
			p.play()
			return

func play_at(name: String, pos: Vector3, volume := 1.0, pitch := 1.0) -> void:
	if not _ready_flag or not _streams.has(name):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _streams[name]
	p.volume_db = linear_to_db(maxf(0.0001, volume * Game.settings["sfx_volume"]))
	p.pitch_scale = pitch
	p.unit_size = 8.0
	p.max_distance = 90.0
	get_tree().current_scene.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()

## 循環音（引擎、雨、浪、風、音樂）：設定音量與音調，音量為 0 時停止。
func set_loop(name: String, volume: float, pitch := 1.0) -> void:
	if not _ready_flag or not _streams.has(name):
		return
	var p: AudioStreamPlayer = _loops.get(name)
	var bus_vol: float = Game.settings["music_volume"] if name == "music" else Game.settings["sfx_volume"]
	if p == null:
		p = AudioStreamPlayer.new()
		p.stream = _streams[name]
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_loops[name] = p
	if volume <= 0.001:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(maxf(0.0001, volume * bus_vol))
	p.pitch_scale = pitch
	if not p.playing:
		p.play()

func stop_all_loops() -> void:
	for k in _loops:
		_loops[k].stop()
