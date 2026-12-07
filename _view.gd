extends SceneTree
var n := 0
func _initialize() -> void:
	var root3 := Node3D.new()
	root.add_child.call_deferred(root3)
	var env := Environment.new()
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load("res://assets/hdri/kloofendal_48d_partly_cloudy_puresky_2k.hdr")
	sky.sky_material = pano
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	root3.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.shadow_enabled = true
	root3.add_child(sun)
	var f: String = OS.get_cmdline_user_args()[0]
	var s: Node3D = (load(f) as PackedScene).instantiate()
	s.position.y = float(OS.get_cmdline_user_args()[1])
	root3.add_child(s)
	var cam := Camera3D.new()
	root3.add_child(cam)
	cam.position = Vector3(2.6, 0.9, 0.9)
	cam.fov = 40
	cam.look_at_from_position.call_deferred(cam.position, Vector3(0, 0.6, 0))
func _process(_d: float) -> bool:
	n += 1
	if n == 40:
		root.get_texture().get_image().save_png("C:/Users/USER/AppData/Local/Temp/claude/s/466246811693/scratchpad/" + OS.get_cmdline_user_args()[2] + ".png")
		return true
	return false
