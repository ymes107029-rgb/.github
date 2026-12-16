class_name Entity
extends Node2D
## 所有潛航中物件的基底：可見度（聲納／照明／自體發光）、生命、碰撞半徑。

var dive: Node = null
var kind := ""
var radius := 12.0
var hp := 10.0
var max_hp := 10.0
var dead := false
var glow := 0.0            # 自體發光：永遠可見的程度
var sonar_time := -100.0   # 上次被聲納照到的時間
var flash := 0.0           # 受擊閃白
var t := 0.0
var vel := Vector2.ZERO
var is_enemy := false
var contact_damage := 0.0
var hearing := 0.0         # 聽力範圍（0 = 聽不到）

func sonar_alpha() -> float:
	if dive == null:
		return 0.0
	var a: float = 1.0 - (dive.now - sonar_time) / 3.2
	return clamp(a, 0.0, 1.0)

func visibility() -> float:
	var la := 0.0
	if dive:
		la = dive.light_at(global_position)
	return clamp(max(max(sonar_alpha(), la * 1.3), glow), 0.0, 1.0)

func on_sonar() -> void:
	sonar_time = dive.now
	if Game.BESTIARY.has(kind) and Game.discover(kind):
		dive.toast("圖鑑新增：%s" % Game.BESTIARY[kind][0])

func _process(delta: float) -> void:
	t += delta
	flash = max(flash - delta * 5.0, 0.0)
	modulate.a = visibility()
	queue_redraw()

func hit(dmg: float, dir: Vector2) -> void:
	if dead:
		return
	hp -= dmg
	flash = 1.0
	sonar_time = max(sonar_time, dive.now - 1.5)
	vel += dir.normalized() * 120.0
	if hp <= 0:
		die()

func die() -> void:
	dead = true
	if is_enemy and dive:
		dive.on_enemy_killed(self)
	queue_free()

func hit_test(p: Vector2, r: float) -> bool:
	return global_position.distance_to(p) < radius + r

func touch_player(dmg: float) -> void:
	if dive == null or dive.player == null or dive.player.dead:
		return
	if player_dist() < radius + dive.player.radius:
		dive.player.take_damage(dmg, dive.player.global_position - global_position)

func move(delta: float) -> bool:
	var res: Array = dive.terrain.move_circle(position, vel * delta, radius)
	position = res[0]
	if res[1]:
		var n: Vector2 = res[2]
		if n != Vector2.ZERO:
			vel = vel - n * vel.dot(n) * 1.2
		return true
	return false

## 聲音事件（聲納、魚叉擊中、誘餌等）。子類別覆寫。
func hear(_pos: Vector2, _loud: float) -> void:
	pass

func player_dist() -> float:
	if dive == null or dive.player == null:
		return 99999.0
	return global_position.distance_to(dive.player.global_position)
