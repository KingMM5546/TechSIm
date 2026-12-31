extends SceneTree
## Offscreen catalog photography. All twenty shots come from the actual
## local game models. --portraits outputs game PNGs, otherwise only studies
## are written under build/two. Run with a graphics device, not headless.
const Assembly = preload("res://bench/neighborhood/assembly.gd")
const Devices = preload("res://shop/new_devices.gd")
const CLASSIC := {"pad":"gamepad","console":"console","pc":"pc","tv":"tv"}
const POSE := {
	"pad":[52.,-18.], "console":[27.,-26.], "pc":[13.,-28.], "tv":[11.,-18.],
	"radio":[57.,-15.], "player":[58.,-14.], "camera":[53.,-16.], "speaker":[52.,-14.],
	"mouse":[46.,-22.], "reader":[51.,-14.], "phone":[49.,-18.], "tablet":[48.,-16.],
	"keyboard":[48.,-12.], "synth":[53.,-12.], "laptop":[39.,-19.], "mini":[44.,-24.],
	"gpu":[49.,-15.], "arcade":[56.,-15.], "handheld":[57.,-14.], "router":[45.,-20.]
}
const SIZE := Vector2i(480,300)
const STUDY := "res://build/two/portraits"
const OUTPUT := "res://ui/device_pics"
var view := SubViewport.new()
var room := Node3D.new()
var camera := Camera3D.new()
var failed := 0
var gallery:Image

func _init() -> void:
	call_deferred("run")

func illuminate(angle:Vector3,col:String,energy:float,shadow:=false) -> void:
	var key := DirectionalLight3D.new()
	key.light_color = Color(col)
	key.light_energy = energy
	key.rotation_degrees = angle
	key.shadow_enabled = shadow
	key.directional_shadow_max_distance = 182.
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.shadow_bias = .29
	key.shadow_normal_bias = .96
	room.add_child(key)

func studio() -> void:
	view.size = SIZE*2
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(room)
	room.add_child(camera)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 25.
	camera.far = 320.
	camera.near = .3
	camera.current = true
	var env := Environment.new()
	env.sky = Sky.new()
	var material := PanoramaSkyMaterial.new()
	material.panorama = preload("res://assets/maps/studio_small_08_1k.hdr")
	env.sky.sky_material = material
	env.sky_rotation.y = .94
	env.background_energy_multiplier = .81
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("fff5ec")
	env.ambient_light_energy = .54
	camera.environment = env
	illuminate(Vector3(-54,-34,0),"ffebd3",.57,true)
	illuminate(Vector3(-29,117,0),"cef1ff",.33)
	illuminate(Vector3(-11,38,0),"fff0d9",.22)

func load_model(kind:String) -> Node3D:
	if kind in Devices.IDS:
		return Assembly.display_model(kind)
	var model := (load("res://assets/props/"+CLASSIC[kind]+".glb") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE*100.
	for piece in model.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh = piece.mesh
		for i in mesh.get_surface_count():
			var material := mesh.surface_get_material(i) as StandardMaterial3D
			if material:
				material.vertex_color_use_as_albedo = bool(mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_COLOR)
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return model

func compose(model:Node3D,kind:String) -> void:
	var pose:Array = POSE[kind]
	var pitch := deg_to_rad(pose[0])
	model.rotate_y(deg_to_rad(pose[1]))
	camera.position = Vector3(0.,sin(pitch),cos(pitch))
	camera.look_at(Vector3.ZERO)
	var field := tan(deg_to_rad(camera.fov)*.5)
	var ratio := float(SIZE.y)/SIZE.x
	# Project the mesh vertices first. Device shape and perspective, not a
	# nominal class size, decide the exact camera framing.
	var points := PackedVector3Array()
	var bounds := AABB()
	for piece in model.find_children("*","MeshInstance3D",true,false):
		var to_view:Transform3D = Transform3D(camera.basis.transposed(),Vector3.ZERO)*piece.global_transform
		for i in piece.mesh.get_surface_count():
			var src:PackedVector3Array = piece.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			points.append_array(to_view*src)
	for point in points: bounds = bounds.expand(point)
	var center := bounds.get_center()
	var depth := 0.
	for i in 4:
		depth = 0.
		for p in points:
			var d := p-center
			depth = maxf(depth,d.z+maxf(absf(d.x)*ratio,absf(d.y))/(field*.906))
		var low := Vector2(INF,INF)
		var high := -low
		for p in points:
			var d := p-center
			var q := Vector2(d.x,d.y)/(depth-d.z)
			low = low.min(q)
			high = high.max(q)
		var offset := (low+high)*depth*.5
		center += Vector3(offset.x,offset.y,0.)
	camera.position = camera.basis*(center+Vector3.BACK*depth)

func shoot(kind:String,out:String,index:int) -> void:
	var model := load_model(kind)
	room.add_child(model)
	compose(model,kind)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_LANCZOS)
	image.fix_alpha_edges()
	var rect := image.get_used_rect()
	var fill := maxf(float(rect.size.x)/SIZE.x,float(rect.size.y)/SIZE.y)
	var center := Vector2(rect.get_center())/Vector2(SIZE)
	if fill<.88 or fill>.942 or center.distance_to(Vector2.ONE*.5)>.038 or image.get_pixel(0,0).a>0.:
		print("FAIL framing ",kind," ",rect," fill=",fill)
		failed += 1
	if image.save_png(out+"/"+kind+".png") != OK:
		print("FAIL writing ",kind)
		failed += 1
	print(kind,"  ",rect)
	model.free()
	image.resize(320,200,Image.INTERPOLATE_LANCZOS)
	gallery.blend_rect(image,Rect2i(0,0,320,200),Vector2i((index%5)*320,200*floori(index/5.)))

func run() -> void:
	studio()
	var export_images := "--portraits" in OS.get_cmdline_user_args()
	var out := OUTPUT if export_images else STUDY
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var ids := CLASSIC.keys()+Devices.IDS
	gallery = Image.create_empty(1600,800,false,Image.FORMAT_RGBA8)
	gallery.fill(Color("f0e4ca"))
	for i in ids.size():
		if i%2: gallery.fill_rect(Rect2i((i%5)*320,200*floori(i/5.),320,200),Color("194644"))
	for i in ids.size():
		await shoot(ids[i],out,i)
	gallery.save_png("res://build/two/device_portraits.png")
	print(ids.size()," game model portraits, failures ",failed)
	quit(1 if failed else 0)
