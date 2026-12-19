class_name AnimalRig
extends Node3D
## 動物骨架動畫：四足、鳥、魚。

var kind := "quad"       # quad / bird / fish / hop
var legs: Array[Node3D] = []   # FL FR BL BR
var head: Node3D
var tail: Node3D
var ears: Array[Node3D] = []
var wings: Array[Node3D] = []
var body_node: Node3D
var jaw: Node3D
var leg_len := 0.4
var state := "idle"    # idle walk run rest eat fly swim
var speed := 0.0
var _t := randf() * 10.0
var _rest_blend := 0.0
var base_y := 0.0

func _process(delta: float) -> void:
	_t += delta
	match kind:
		"quad", "hop": _quad(delta)
		"bird": _bird(delta)
		"fish": _fish(delta)

func _rot(n: Node3D, rx: float, delta: float, rz := 0.0, k := 12.0) -> void:
	if n == null: return
	var w := clampf(k * delta, 0.0, 1.0)
	n.rotation.x = lerp_angle(n.rotation.x, rx, w)
	n.rotation.z = lerp_angle(n.rotation.z, rz, w)

func _quad(delta: float) -> void:
	var moving := state == "walk" or state == "run"
	var f := _t * (6.0 if state == "walk" else 11.0)
	var amp := 0.5 if state == "walk" else 0.85
	var rest_target := 1.0 if state == "rest" else 0.0
	_rest_blend = lerpf(_rest_blend, rest_target, clampf(4.0 * delta, 0.0, 1.0))
	if kind == "hop":
		var hop := maxf(0.0, sin(_t * 9.0)) if moving else 0.0
		if body_node: body_node.position.y = hop * 0.18
		for i in legs.size():
			var back := i >= 2
			_rot(legs[i], (-0.9 * hop if back else 0.6 * hop) if moving else 0.0, delta)
		if body_node: body_node.rotation.x = lerpf(body_node.rotation.x, -0.25 * hop if moving else 0.0, clampf(10 * delta, 0, 1))
	else:
		for i in legs.size():
			var phase := 0.0 if (i == 0 or i == 3) else PI
			var a := sin(f + phase) * amp if moving else 0.0
			var fold := 0.0
			if _rest_blend > 0.01:
				fold = (1.2 if i < 2 else -1.2) * _rest_blend
			_rot(legs[i], a + fold, delta)
	position.y = base_y - leg_len * 0.55 * _rest_blend
	if moving and kind == "quad" and body_node:
		body_node.position.y = absf(sin(f)) * 0.02
	if head:
		var hx := 0.0
		if state == "eat":
			hx = 0.9 + sin(_t * 8.0) * 0.08
		elif state == "rest":
			hx = 0.3
		elif state == "idle":
			hx = sin(_t * 0.8) * 0.12
		else:
			hx = -0.05 + sin(f * 2.0) * 0.04
		_rot(head, hx, delta, sin(_t * 0.5) * 0.1 if state == "idle" else 0.0, 6.0)
	if tail:
		var wag := sin(_t * (14.0 if state == "idle" else 6.0)) * (0.5 if state != "rest" else 0.15)
		tail.rotation.y = wag
	for e in ears:
		e.rotation.z = lerp_angle(e.rotation.z, (0.0 if state != "rest" else -0.3) * signf(e.position.x) + sin(_t * 0.9 + e.position.x * 9.0) * 0.04, clampf(6 * delta, 0, 1))

func _bird(delta: float) -> void:
	var flying := state == "fly"
	for i in wings.size():
		var sgn := 1.0 if i == 0 else -1.0
		if flying:
			wings[i].rotation.z = sin(_t * 18.0) * 0.9 * sgn
		elif state == "walk" or state == "run":
			wings[i].rotation.z = lerp_angle(wings[i].rotation.z, 0.0 * sgn, clampf(8 * delta, 0, 1))
		else:
			wings[i].rotation.z = lerp_angle(wings[i].rotation.z, -0.0 * sgn, clampf(8 * delta, 0, 1))
	for i in legs.size():
		if flying:
			_rot(legs[i], -1.0, delta)
		else:
			var a := sin(_t * 12.0 + i * PI) * 0.6 if state == "walk" or state == "run" else 0.0
			_rot(legs[i], a, delta)
	if head:
		var hx := sin(_t * 3.0) * 0.1
		if state == "eat":
			hx = 0.7 + sin(_t * 10.0) * 0.2
		head.rotation.x = lerp_angle(head.rotation.x, hx, clampf(10 * delta, 0, 1))
		head.rotation.y = sin(_t * 0.7) * 0.4 if state == "idle" else 0.0
	if tail:
		tail.rotation.x = sin(_t * 2.0) * 0.08 + (-0.3 if flying else 0.0)

func _fish(_delta: float) -> void:
	var s := 0.6 + speed * 0.3
	if tail:
		tail.rotation.y = sin(_t * 8.0 * s) * 0.5
	if body_node:
		body_node.rotation.y = sin(_t * 8.0 * s - 0.8) * 0.08
	for i in wings.size():
		wings[i].rotation.z = sin(_t * 4.0 + i * PI) * 0.25 * (1.0 if i == 0 else -1.0)
