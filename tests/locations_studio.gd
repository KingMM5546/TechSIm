extends SceneTree
## Isolated in-engine clay and material review from fixed standing cameras.
## Run through the private authoring runner with --fixture and --capture.
const Manager=preload("res://locations/manager.gd")
const Address=preload("res://locations/address.gd")
const Finishes=preload("res://garage/finishes.gd")
var scene:=Node3D.new()
var camera:=Camera3D.new()
var place:Address
var checks:=0
var errors:=0
var shots:=0
var folder:=""
var capture:=false
var clay:=false
var wire:=false
var args:=OS.get_cmdline_user_args()

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in args:
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,note:String):
	checks+=1
	if ok:return
	if errors<12:printerr("FAIL ",note)
	errors+=1

func photo(label:String,eye:Vector3,focus:Vector3,field:=62.):
	if not capture:return
	camera.global_position=place.position+eye
	camera.look_at(place.position+focus)
	camera.fov=field
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var dest:=folder+str(place.plan.index)+"-"+label+".jpg"
	var picture:=root.get_texture().get_image()
	check(picture.save_jpg(dest,.96)==OK,"capture "+label)
	shots+=1
	print("Photo ",dest," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func edition():
	if wire:
		RenderingServer.set_debug_generate_wireframes(true)
		root.debug_draw=Viewport.DEBUG_DRAW_WIREFRAME
	if clay:
		var white:=StandardMaterial3D.new()
		white.albedo_color=Color("dccfb9")
		white.roughness=.752
		for node:MeshInstance3D in place.find_children("*","MeshInstance3D",true,false):
			for i in node.mesh.get_surface_count():
				if node.get_active_material(i) is ShaderMaterial:continue
				node.set_surface_override_material(i,white)

func run():
	capture="--capture" in args
	clay="--clay" in args
	wire="--wire" in args
	var revision:="LocationStudio"
	for arg in args:
		if arg.begins_with("--revision="):revision=arg.trim_prefix("--revision=")
	if not revision.is_valid_identifier() or (capture and DisplayServer.get_name()=="headless"):
		quit(2)
		return
	folder="res://build/four/art/"+revision+"/"
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	root.add_child(scene)
	scene.add_child(camera)
	camera.current=true
	camera.near=.025
	camera.far=60.
	Finishes.lighting(scene)
	if wire:RenderingServer.set_debug_generate_wireframes(true)
	for number in [1,2]:
		var at:=Time.get_ticks_usec()
		place=Address.new()
		scene.add_child(place)
		place.build(number)
		place.sync({"career":{"machines":5,"optics":4,"auto":true,"load":.5}},true,true)
		print("Site ",number," cold ",.001*(Time.get_ticks_usec()-at)," ms")
		check(place.plan.index==number,"address")
		for shape:MeshInstance3D in place.find_children("*","MeshInstance3D",true,false):
			if not shape.mesh:continue
			var b:=shape.mesh.get_aabb()
			check(b.position.is_finite() and b.size.is_finite() and b.size.length()>.0001,"bounds "+str(shape.name))
		edition()
		if number==1:
			await photo("entry",Vector3(-3.161,1.64,2.45),Vector3(.201,1.338,-3.517))
			await photo("counter",Vector3(.472,1.632,.414),Vector3(-4.983,1.51,-.011))
			await photo("side",Vector3(-3.409,1.639,-1.739),Vector3(1.44,1.504,2.37))
			await photo("pavement",Vector3(-10.825,1.29,5.528),Vector3(-4.673,1.453,.578),48.)
		else:
			await photo("entry",Vector3(-2.916,1.636,2.619),Vector3(7.021,1.911,-.831))
			await photo("counter",Vector3(3.164,1.628,3.171),Vector3(-4.421,1.528,.0))
			await photo("lab",Vector3(6.854,1.632,-2.038),Vector3(9.762,1.461,-5.517))
			await photo("landing",Vector3(2.384,4.853,5.172),Vector3(9.471,1.145,-1.71))
			await photo("trusses",Vector3(12.416,1.633,-2.605),Vector3(5.636,2.628,4.213))
			await photo("stair",Vector3(-4.612,1.631,5.991),Vector3(1.917,2.951,6.47))
			await photo("pavement",Vector3(-12.583,1.816,6.816),Vector3(-4.987,2.547,.716),53.)
		place.free()
	scene.free()
	print("PASS" if not errors else "FAIL"," here ",checks," checks ",shots," captures ",errors," errors")
	quit(int(errors>0))
