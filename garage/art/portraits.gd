## Real character rigs in a transparent, warmly lit studio. Source models remain
## untouched. 3× supersampling keeps hat edges legible in small dialogue badges.
extends SceneTree

const Attendant := preload("res://garage/people/attendant.gd")
var studio := SubViewport.new()
var stage := Node3D.new()
var camera := Camera3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _light(position: Vector3, tint: String, energy: float) -> void:
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.position = position
	sun.light_color = Color(tint)
	sun.light_energy = energy
	sun.light_specular = .416
	sun.look_at(Vector3(0.,1.56,0.))


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--fixture"):
		quit(1)
		return
	studio.transparent_bg = true
	studio.size = Vector2i(768,768)
	studio.own_world_3d = true
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	studio.msaa_3d = Viewport.MSAA_4X
	root.add_child(studio)
	studio.add_child(stage)
	var env := WorldEnvironment.new()
	stage.add_child(env)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color.TRANSPARENT
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("ffebd8")
	sky.ambient_light_energy = .716
	sky.tonemap_mode = Environment.TONE_MAPPER_ACES
	sky.tonemap_exposure = .834
	env.environment = sky
	_light(Vector3(-1.63,3.18,2.367),"ffdfc2",.733)
	_light(Vector3(1.18,1.84,1.611),"d0e3ff",.554)
	_light(Vector3(1.133,2.58,-1.469),"ffd584",1.481)
	stage.add_child(camera)
	camera.fov = 19.
	camera.near = .1
	camera.far = 6.
	camera.current = true
	var cast := ["Kit","Rosa"]
	if OS.get_cmdline_user_args().has("--cast"):
		cast = ["Maya","Eli","Jo","Sam","Nina","Tess","Noah","June","Diego","Mei","Lena","Arlo","Eva","Malik","Ren"]
	var reverse := ["Rosa","Maya","Tess","Diego","Mei","Sam","Ren","Arlo","Malik"]
	var distance := {"Kit":1.629,"Maya":1.525,"Sam":1.544,"Noah":1.544,"Eva":1.525,"Malik":1.544,"June":1.525,"Jo":1.644,"Mei":1.644,"Lena":1.644,"Ren":1.471,"Tess":1.494,"Arlo":1.612}
	for name in cast:
		var person := Attendant.new()
		person.setup(name,Vector3.ZERO,.036 if name in reverse else -.049)
		stage.add_child(person)
		var eye := person.pose.eye_line
		camera.position = Vector3(-.07 if name in reverse else .08,eye+.064,distance.get(name,1.391))
		var offset := .063
		if name in ["Jo","Mei","Lena","Kit"]: offset = .03
		if name in ["Eli","Diego","Sam","Noah","Malik","Ren","Arlo","Tess"]: offset = .042
		camera.look_at(Vector3(.0,eye-offset,.03))
		for i in (19 if name=="Malik" else 28):
			person.advance(.025,camera.position,false)
		person.pose.greet()
		person.advance(.123,camera.position,false)
		person.advance(.097,camera.position,false)
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		var im := studio.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(256,256,Image.INTERPOLATE_LANCZOS)
		var dest := "res://garage/portraits" if OS.get_cmdline_user_args().has("--install") else "res://build/two"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
		var path := ProjectSettings.globalize_path(dest+"/"+name.to_lower()+".png")
		var code := im.save_png(path)
		print(name," ",code," ",im.get_used_rect()," ",path)
		if code!=OK or im.get_pixel(0,0).a>.001 or im.get_pixel(128,128).a<.997:
			printerr("FAIL avatar alpha")
			quit(1)
			return
		person.free()
	studio.free()
	quit(0)
