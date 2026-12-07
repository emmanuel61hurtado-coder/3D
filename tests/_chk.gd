extends SceneTree
func _init():
	for id in ["street_125","super_600","hiper_1000","halcon_1300","crucero_1200","pique_2t_115"]:
		var s = load("res://assets/motorcycles/source/%s.glb" % id).instantiate()
		var aabb = AABB(); var first = true
		for m in s.find_children("*", "MeshInstance3D", true, false):
			var b = m.global_transform * m.get_aabb() if m.is_inside_tree() else m.transform * m.get_aabb()
			aabb = b if first else aabb.merge(b); first = false
		print(id, " size=", aabb.size)
	quit()
