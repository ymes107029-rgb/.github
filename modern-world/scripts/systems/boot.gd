extends Node3D
func _ready():
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0,1,4)
	var m := MeshInstance3D.new(); m.mesh = SphereMesh.new(); add_child(m)
	var l := DirectionalLight3D.new(); add_child(l); l.rotation_degrees = Vector3(-45,30,0)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/972818946985/scratchpad/shot0.png")
	get_tree().quit()
