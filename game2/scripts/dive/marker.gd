extends Entity
## 互動標記：回收信標（返回母艦）、深淵閘門（前往下一區）、誘餌補給站。

var mtype := "beacon"
var cd := 0.0
var label := ""

func _ready() -> void:
	kind = "marker_" + mtype
	radius = 30.0
	glow = 0.75 if mtype != "gate" else 0.5
	z_index = 0
	match mtype:
		"beacon": label = "按 E：返回母艦（保留所有共鳴晶）"
		"gate": label = "按 E：通過深淵閘門，往更深處前進"
		"boss_gate": label = "按 E：進入「無聲之淵」（頭目戰）"
		"dispenser": label = "按 E：補充誘餌浮標至 3 個"
		"whale_end": label = ""

func on_sonar() -> void:
	sonar_time = dive.now
	if mtype in ["gate", "boss_gate"] and not dive.gate_found:
		dive.gate_found = true
		dive.toast("聲納偵測到深淵閘門的訊號！")

func _physics_process(delta: float) -> void:
	cd -= delta

func prompt() -> String:
	if mtype == "dispenser" and cd > 0.0:
		return "補給站充能中……（%d 秒）" % int(ceil(cd))
	return label

func interact() -> void:
	match mtype:
		"beacon":
			dive.finish("return")
		"gate", "boss_gate":
			dive.finish("clear")
		"dispenser":
			if cd > 0.0:
				Audio.sfx("empty")
				return
			cd = 12.0
			Game.data["decoys"] = max(int(Game.data["decoys"]), 3)
			Audio.sfx("pickup", 0.0, 0.8)
			dive.toast("誘餌浮標已補充")

func _draw() -> void:
	match mtype:
		"beacon":
			var p := 0.6 + 0.4 * sin(t * 3.0)
			draw_circle(Vector2.ZERO, 44, Color(0.3, 1.0, 0.6, 0.06 * p))
			draw_line(Vector2(0, -60), Vector2(0, -400), Color(0.4, 1.0, 0.7, 0.25), 2.0)
			draw_rect(Rect2(-10, -16, 20, 28), Color(0.2, 0.3, 0.3))
			draw_rect(Rect2(-10, -16, 20, 28), Color(0.4, 1.0, 0.7), false, 1.5)
			draw_circle(Vector2(0, -22), 5.0, Color(0.4, 1.0, 0.7, p))
			for i in 3:
				var k := fmod(t * 0.7 + i / 3.0, 1.0)
				draw_arc(Vector2(0, -22), 8 + k * 40, -PI * 0.85, -PI * 0.15, 12, Color(0.4, 1.0, 0.7, 1.0 - k), 1.5)
		"gate", "boss_gate":
			var col := Color(0.7, 0.5, 1.0) if mtype == "boss_gate" else Color(1.0, 0.85, 0.4)
			for i in 3:
				var r := 26.0 + i * 9.0
				draw_arc(Vector2.ZERO, r, t * (0.8 + i * 0.4) * (1 if i % 2 == 0 else -1), t * (0.8 + i * 0.4) * (1 if i % 2 == 0 else -1) + TAU * 0.7, 32, Color(col.r, col.g, col.b, 0.75 - i * 0.18), 3.0 - i * 0.6)
			draw_circle(Vector2.ZERO, 18.0, Color(0.02, 0.0, 0.05))
			draw_circle(Vector2.ZERO, 12.0 + sin(t * 2.0) * 2.0, Color(col.r, col.g, col.b, 0.35))
			draw_circle(Vector2.ZERO, 70.0, Color(col.r, col.g, col.b, 0.05))
			for i in 10:
				var k := fmod(t * 0.35 + i / 10.0, 1.0)
				var ang := i * 2.4 + t * 1.5
				var rr := 70.0 * (1.0 - k)
				draw_circle(Vector2.from_angle(ang) * rr, 2.2 * (1.0 - k) + 0.6, Color(col.r, col.g, col.b, k * 0.9))
		"dispenser":
			var ready := cd <= 0.0
			var c2 := Color(1.0, 0.6, 0.3) if ready else Color(0.4, 0.3, 0.25)
			draw_circle(Vector2.ZERO, 36, Color(c2.r, c2.g, c2.b, 0.06))
			draw_rect(Rect2(-14, -14, 28, 28), Color(0.15, 0.12, 0.1))
			draw_rect(Rect2(-14, -14, 28, 28), c2, false, 2.0)
			draw_circle(Vector2(-5, 2), 4.0, c2)
			draw_circle(Vector2(5, 2), 4.0, c2)
			draw_line(Vector2(0, -2), Vector2(0, -10), c2, 1.5)
