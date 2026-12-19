extends SceneTree
func _init():
	var wd := WorldData.new(20250101)
	wd.generate()
	for pt in [[0,0],[-470,0],[570,0],[0,-520],[-520,-480],[0,480],[300,300],[-300,300],[700,700],[0,-300],[-250,-250]]:
		print(pt, " h=", snapped(wd.height_at(pt[0], pt[1]), 0.1), " reg=", wd.region_at(pt[0], pt[1]))
	quit()
