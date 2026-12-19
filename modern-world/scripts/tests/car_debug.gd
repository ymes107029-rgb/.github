extends Node
func _ready() -> void:
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 2, 400)
	cs.shape = bx
	ground.add_child(cs)
	ground.position.y = -1
	ground.collision_layer = 1
	add_child(ground)
	for ef in [30.0, 150.0, 600.0, 4200.0]:
		var car := Car.new()
		car.setup("sedan", 0, Transform3D(Basis(), Vector3(0, 1.0, 0)))
		add_child(car)
		car.set_physics_process(false)
		for i in 60: await get_tree().physics_frame
		var p0 := car.global_position
		car.engine_force = ef
		for i in 180:
			car.engine_force = ef
			await get_tree().physics_frame
		print("ef=", ef, " moved=", snappedf(car.global_position.distance_to(p0), 0.1), " speed=", snappedf(car.linear_velocity.length() * 3.6, 0.1), " y=", snappedf(car.global_position.y, 0.01))
		car.queue_free()
		await get_tree().physics_frame
	get_tree().quit()
