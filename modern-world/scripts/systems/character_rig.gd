class_name CharacterRig
extends Node3D
## 人形角色骨架（節點樞軸動畫）：站立／走路／跑步／跳躍／落地／蹲下／游泳。

var body: Node3D        # 髖部樞軸
var torso: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var knee_l: Node3D
var knee_r: Node3D

var state := "idle"   # idle walk run jump fall land crouch crouch_walk swim swim_idle sit
var speed := 0.0
var _t := 0.0
var _land_timer := 0.0
var _blend := 0.0
var hip_height := 0.95

func set_state(s: String, spd: float = 0.0) -> void:
	if s == "land" and state != "land":
		_land_timer = 0.25
	state = s
	speed = spd

func _process(delta: float) -> void:
	_t += delta * (1.0 + speed * 0.0)
	_apply(delta)

func _pose(target: Node3D, rx: float, rz := 0.0, ry := 0.0, k := 14.0, delta := 0.016) -> void:
	var cur := target.rotation
	var w := clampf(k * delta, 0.0, 1.0)
	target.rotation = Vector3(lerp_angle(cur.x, rx, w), lerp_angle(cur.y, ry, w), lerp_angle(cur.z, rz, w))

func _apply(delta: float) -> void:
	var s := state
	if _land_timer > 0.0:
		_land_timer -= delta
		if s == "idle" or s == "walk" or s == "run":
			s = "land"
	var body_y := hip_height
	var body_rx := 0.0
	var la := 0.0   # 左腿擺角
	var ra := 0.0
	var lk := 0.0
	var rk := 0.0
	var al := 0.0
	var ar := 0.0
	var el := 0.1
	var er := 0.1
	var az := 0.08
	var head_rx := 0.0
	var sway := 0.0
	match s:
		"idle":
			var br := sin(_t * 1.8)
			body_y += br * 0.006
			al = sin(_t * 1.2) * 0.03
			ar = -al
			el = 0.15 + br * 0.02
			er = el
		"walk", "crouch_walk":
			var f := _t * (5.5 + speed * 0.9)
			var amp := clampf(speed * 0.14, 0.25, 0.7)
			la = sin(f) * amp
			ra = -la
			lk = maxf(0.0, -sin(f + 0.8)) * amp * 1.3
			rk = maxf(0.0, sin(f + 0.8)) * amp * 1.3
			al = -la * 0.75
			ar = -ra * 0.75
			el = 0.25
			er = 0.25
			body_y += absf(sin(f)) * 0.025 - 0.01
			sway = sin(f) * 0.04
		"run":
			var f2 := _t * (8.5 + speed * 0.35)
			var amp2 := 0.95
			la = sin(f2) * amp2
			ra = -la
			lk = maxf(0.0, -sin(f2 + 0.9)) * 1.5 + 0.2
			rk = maxf(0.0, sin(f2 + 0.9)) * 1.5 + 0.2
			al = -la * 0.9
			ar = -ra * 0.9
			el = 1.25
			er = 1.25
			body_rx = 0.2
			body_y += absf(sin(f2)) * 0.05 - 0.04
			sway = sin(f2) * 0.06
			head_rx = -0.12
		"jump":
			la = -0.6
			ra = 0.2
			lk = 0.9
			rk = 0.5
			al = -2.4
			ar = -2.4
			az = 0.5
			body_rx = -0.05
		"fall":
			la = 0.25
			ra = -0.3
			lk = 0.3
			rk = 0.4
			al = -1.5
			ar = -1.5
			az = 0.9
		"land":
			la = -0.6
			ra = -0.6
			lk = 1.3
			rk = 1.3
			al = -0.5
			ar = -0.5
			body_y -= 0.28
			body_rx = 0.25
		"crouch":
			la = -1.0
			ra = -1.0
			lk = 1.9
			rk = 1.9
			body_y -= 0.42
			body_rx = 0.32
			al = -0.6
			ar = -0.6
			el = 0.9
			er = 0.9
			head_rx = -0.2
		"swim":
			var f3 := _t * 4.0
			body_rx = 1.35
			body_y = 0.0
			la = sin(f3 * 1.6) * 0.35
			ra = -la
			lk = 0.2
			rk = 0.2
			al = -2.6 + sin(f3) * 1.5
			ar = -2.6 - sin(f3) * 1.5
			el = 0.2
			er = 0.2
			head_rx = -0.9
		"swim_idle":
			var f4 := _t * 2.0
			body_rx = 1.2
			body_y = 0.0
			la = sin(f4) * 0.25
			ra = -la
			al = -1.2 + sin(f4) * 0.4
			ar = -1.2 - sin(f4) * 0.4
			head_rx = -0.8
		"sit":
			la = -1.5
			ra = -1.5
			lk = 1.5
			rk = 1.5
			body_y -= 0.48
			al = -0.5
			ar = -0.5
			el = 0.8
			er = 0.8
		"drive":
			la = -1.25
			ra = -1.25
			lk = 1.3
			rk = 1.3
			body_y -= 0.45
			al = -1.1
			ar = -1.1
			el = 0.5
			er = 0.5
	body.position.y = lerpf(body.position.y, body_y, clampf(18.0 * delta, 0, 1))
	_pose(body, body_rx, sway, 0.0, 12.0, delta)
	_pose(leg_l, la, 0.04, 0.0, 16.0, delta)
	_pose(leg_r, ra, -0.04, 0.0, 16.0, delta)
	_pose(knee_l, lk, 0, 0, 16.0, delta)
	_pose(knee_r, rk, 0, 0, 16.0, delta)
	_pose(arm_l, al, az, 0, 16.0, delta)
	_pose(arm_r, ar, -az, 0, 16.0, delta)
	_pose(elbow_l, -el, 0, 0, 16.0, delta)
	_pose(elbow_r, -er, 0, 0, 16.0, delta)
	_pose(head, head_rx, 0, 0, 10.0, delta)
