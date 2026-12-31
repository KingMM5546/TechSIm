extends SceneTree
## Matched lighting study for all available devices. A contact sheet scales
## objects to fit their cells. Physical dimensions are tested separately.
const Devices = preload("res://shop/new_devices.gd")
const Assembly = preload("res://bench/neighborhood/assembly.gd")
const Interventions = preload("res://bench/neighborhood/interventions.gd")
const Hardware = preload("res://bench/hardware.gd")
const Shell = preload("res://bench/neighborhood/enclosures.gd")
var room := Node3D.new()
var stand := Node3D.new()
var camera := Camera3D.new()

func _init() -> void:
	call_deferred("run")

func light() -> void:
	root.add_child(room)
	room.add_child(stand)
	room.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 360.
	camera.current = true
	var env := Environment.new()
	env.sky = Sky.new()
	var material := PanoramaSkyMaterial.new()
	material.panorama = preload("res://assets/maps/studio_small_08_1k.hdr")
	env.sky.sky_material = material
	env.sky_rotation.y = .67
	env.background_energy_multiplier = .68
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("392818")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("fff5ec")
	env.ambient_light_energy = .58
	camera.environment = env
	var key := DirectionalLight3D.new()
	key.light_color = Color("ffe7c5")
	key.light_energy = .46
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 272
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.shadow_bias = .52
	key.shadow_normal_bias = 1.07
	key.rotation_degrees = Vector3(-61,-32,0)
	room.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("d4eafa")
	fill.light_energy = .187
	fill.rotation_degrees = Vector3(-37,137,0)
	room.add_child(fill)
	var mat := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(300.,1.,300.)
	mat.mesh = plane
	mat.position.y = -.5
	mat.material_override = StandardMaterial3D.new()
	mat.material_override.albedo_color = Color("21473f")
	room.add_child(mat)

func exhibit(kind:String,side:String) -> Node3D:
	if side=="face":
		return Assembly.display_model(kind,"--lod" in OS.get_cmdline_user_args())
	var model := Node3D.new()
	Assembly.body(model,kind)
	if side in ["open","work","fixed"]:
		var viewer := Hardware.new(kind)
		viewer.pad = model
		var steps:int = Devices.STEPS[kind].size()
		var moment := int(steps*.5) if side=="work" else (steps if side=="fixed" else 0)
		viewer.r = {"kind":kind,"step":moment,"partial":false}
		Interventions.new().show(viewer,viewer.r)
	if side=="lid":
		var lid := Assembly.cover(model,kind)
		lid.position.y = Devices.HEIGHT[kind]
		var shell := Shell.new()
		shell.part(lid,kind+"_shipped",shell.draw_shipped.bind(kind))
	return model

func sheet(side:String,first:String) -> void:
	var single := first in Devices.IDS
	var ids:Array = [first] if single else Devices.IDS
	camera.size = 29. if single else 112.
	camera.position = Vector3(0.,157.,74.) if side=="face" else Vector3(0.,163.,42.)
	camera.look_at(Vector3(0.,2.,0.))
	for item in stand.get_children():
		item.free()
	for i in ids.size():
		var kind:String = ids[i]
		var model := exhibit(kind,side)
		var dims:Vector2 = Devices.EXTENT[kind]
		var factor := minf(17.3/dims.x,11.43/dims.y)
		stand.add_child(model)
		model.scale = Vector3.ONE*factor
		if not single:
			model.position = Vector3((i%4-1.5)*45.63,0.,(floorf(i/4.)-1.5)*29.13)
		model.rotation.y = -.11 if not single else -.09
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var base := "res://build/two/devices_lod_" if "--lod" in OS.get_cmdline_user_args() else "res://build/two/devices_"
	var path := base+side+("_"+first if single else "")+".png"
	if img.save_png(path)!=OK:
		print("FAIL writing ",path)
	else: print("Study ",path)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var first := args[args.find("--one")+1] if "--one" in args else ""
	light()
	var sides := ["open","work","fixed"] if "--inside" in args else ["face","lid"]
	for side in sides:
		await sheet(side,first)
	quit()
