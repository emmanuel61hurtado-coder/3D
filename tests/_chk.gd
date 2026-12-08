extends SceneTree
func _initialize():
	for id in ["naked_street","street_125","super_600","hiper_1000","halcon_1300","crucero_1200","pique_2t_115"]:
		var r: Dictionary = ModelRig.get_rig("res://assets/motorcycles/source/%s.glb" % id)
		print(id, " wb=%.2f r=%.2f seat=%s grip=%s rearTris=%d frontTris=%d" % [r.wheelbase, r.radius, r.seat, r.grip, r.wheel_rear.get_faces().size()/3, r.wheel_front.get_faces().size()/3])
	quit()
