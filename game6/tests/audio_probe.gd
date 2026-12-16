extends Node
## 驗證：四軌同步串流能在播放中即時改變單軌音量（漏音消音機制），且播放位置會前進。

var cap: AudioEffectCapture
var st: AudioStreamSynchronized
var p: AudioStreamPlayer
var t := 0.0
var rms := [[], []]


func _ready() -> void:
	var bus := AudioServer.get_bus_index("Music")
	cap = AudioEffectCapture.new()
	AudioServer.add_bus_effect(bus, cap)
	st = Game.make_song_stream("market")
	for i in [1, 2, 3]:
		st.set_sync_stream_volume(i, -80.0)  # 只留鼓
	p = AudioStreamPlayer.new()
	p.stream = st
	p.bus = "Music"
	add_child(p)
	p.play(30.0)


func _process(delta: float) -> void:
	t += delta
	var n := cap.get_frames_available()
	if n > 0:
		var buf := cap.get_buffer(n)
		var s := 0.0
		for v in buf:
			s += v.x * v.x
		if t > 0.5 and t < 2.0:
			rms[0].append(s / n)
		elif t > 2.6:
			rms[1].append(s / n)
	if t > 2.0 and t < 2.1:
		st.set_sync_stream_volume(0, -80.0)  # 鼓也消音
	if t > 4.0:
		var a := 0.0
		for v in rms[0]: a += v
		var b := 0.0
		for v in rms[1]: b += v
		a /= maxf(1, rms[0].size())
		b /= maxf(1, rms[1].size())
		print("PROBE pos=%.2f playing=%s rms_on=%.6f rms_muted=%.8f" % [p.get_playback_position(), p.playing, a, b])
		get_tree().quit()
