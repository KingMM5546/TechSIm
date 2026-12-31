extends SceneTree
const Devices=preload("res://shop/new_devices.gd")
const Assembly=preload("res://bench/neighborhood/assembly.gd")
const Shell=preload("res://bench/neighborhood/enclosures.gd")
var room:=Node3D.new()
var stand:=Node3D.new()
var camera:=Camera3D.new()

## Compare service side, public face, and the enclosure as mounted.
## No private data. Studio and actual bench fixtures serve different roles.
var failed:=0
var written:=0
var folder:=""
var clay:=StandardMaterial3D.new()
var wire:=StandardMaterial3D.new()
var checks:=0
var bare:=false

func _initialize()->void:
	run.call_deferred()

func light():
	root.add_child(room)
	room.add_child(stand)
	room.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.current=true
	var env:=Environment.new()
	var pano:=PanoramaSkyMaterial.new()
	pano.panorama=preload("res://assets/maps/studio_small_08_1k.hdr")
	env.sky=Sky.new()
	env.sky.sky_material=pano
	env.sky_rotation.y=.67
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("1e302e")
	env.background_energy_multiplier=.68
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.50
	camera.environment=env
	for i in 2:
		var key:=DirectionalLight3D.new()
		key.light_color=Color("ffe7c5" if not i else "d4eafa")
		key.light_energy=.46 if not i else .174
		key.rotation_degrees=Vector3(-52,-32,0) if not i else Vector3(-37,137,0)
		key.shadow_enabled=i==0
		key.directional_shadow_max_distance=275.
		key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
		room.add_child(key)

func exhibit(kind:String,side:String)->Node3D:
	if side=="face":return Assembly.display_model(kind)
	var model:=Node3D.new()
	Assembly.body(model,kind)
	var lid:=Assembly.cover(model,kind)
	lid.position.y=Devices.HEIGHT[kind]
	if not bare:
		var shell:=Shell.new()
		shell.part(lid,kind+"_shipped",shell.draw_shipped.bind(kind))
	return model

func verify(ok:bool,why:String):
	checks+=1
	if ok:return
	if failed<16:printerr("FAIL ",why)
	failed+=1

func verify_seats(mesh:Mesh,kind:String):
	# Cast vertical feelers onto the centre and four quadrants of each
	# empty screw seat. Covers, badges and grips must leave these clear.
	var studs:Vector3=Devices.SCREWS[kind]
	var feelers:=PackedVector3Array()
	for x in [-studs.x,studs.x]:
		for z in [studs.y,studs.z]:
			feelers.append(Vector3(x,1.,z))
			for j in 4:feelers.append(Vector3(x,1.,z)+Vector3.RIGHT.rotated(Vector3.UP,j*PI*.5)*.238)
	var top:=PackedFloat32Array()
	top.resize(feelers.size())
	top.fill(-1.)
	for i in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(i)
		var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var tri:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		for j in range(0,tri.size(),3):
			var u:=p[tri[j]]
			var v:=p[tri[j+1]]
			var w:=p[tri[j+2]]
			if maxf(u.y,maxf(v.y,w.y))<.003:continue
			if maxf(absf(u.x),maxf(absf(v.x),absf(w.x)))<studs.x-.25:continue
			for k in feelers.size():
				var hit=Geometry3D.ray_intersects_triangle(feelers[k],Vector3.DOWN,u,v,w)
				if hit!=null:top[k]=maxf(top[k],hit.y)
	for k in feelers.size():
		verify(absf(top[k]-.032)<.002,str(kind," recessed fastener ",feelers[k]," at ",top[k]))

func show_edges(geom:MeshInstance3D):
	var strokes:=ArrayMesh.new()
	for i in geom.mesh.get_surface_count():
		var a:=geom.mesh.surface_get_arrays(i)
		var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var tri:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var edges:=PackedInt32Array()
		edges.resize(tri.size()*2)
		for j in p.size():p[j]+=n[j]*.004
		for j in range(0,tri.size(),3):
			for k in 3:
				edges[(j+k)*2]=tri[j+k]
				edges[(j+k)*2+1]=tri[j+(k+1)%3]
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=p
		arrays[Mesh.ARRAY_INDEX]=edges
		strokes.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,arrays)
	var outline:=MeshInstance3D.new()
	outline.mesh=strokes
	outline.material_override=wire
	outline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	geom.add_child(outline)

func verify_control(parts:Dictionary,key:String,extent:Vector2):
	verify(key in parts,"missing control "+key)
	if not key in parts:return
	var size:Vector3=parts[key].get_aabb().size
	verify(Vector2(size.x,size.z).distance_to(extent)<.01,str(key," travels with stray geometry ",size))

func verify_controls(source:MeshInstance3D,kind:String):
	# Inspect the actual split meshes. Input tests alone cannot tell if a
	# pad grabbed the cheek beside it or if a stick took its socket along.
	const Parts=preload("res://bench/live/parts.gd")
	const Inputs=preload("res://bench/live/inputs.gd")
	const SignalDeck=preload("res://bench/live/signals.gd")
	const SELECTORS:={"synth":"_synth_key","arcade":"_arcade_key","player":"_transport_selector","speaker":"_cone_selector","radio":"_tuner_selector"}
	if not kind in SELECTORS:return
	var rig:=Node3D.new()
	var driver:RefCounted=Inputs.new() if kind in ["synth","arcade"] else SignalDeck.new()
	var parts:=Parts.split(source,rig,Callable(driver,SELECTORS[kind]),"shape_check_"+kind)
	source.visible=true
	match kind:
		"synth":
			for i in 8:verify_control(parts,"tone"+str(i),Vector2(2.524,2.247))
			for i in 25:
				var black:=i%12 in [1,3,6,8,10]
				verify_control(parts,"note"+str(i),Vector2(1.104,5.036) if black else Vector2(1.948,8.647))
		"arcade":
			verify_control(parts,"joystick",Vector2.ONE*1.872)
			for key in ["fire","jump"]:verify_control(parts,key,Vector2.ONE*1.756)
		"player":
			for key in ["rewind","play","forward","stop","pause"]:
				verify_control(parts,key,Vector2(1.614,1.907))
		"speaker":
			for key in ["plus","minus","channel"]:verify_control(parts,key,Vector2.ONE*1.487)
		"radio":
			verify_control(parts,"tuner",Vector2.ONE*4.352)
	rig.free()

func measure(root3:Node3D,kind:String):
	var surfaces:=0
	var tris:=0
	var points:=0
	var size:Vector2=Devices.EXTENT[kind]
	for geom in root3.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh=geom.mesh
		if geom.name.ends_with("_lid"):verify_seats(mesh,kind)
		if geom.name.ends_with("_face"):
			verify_controls(geom,kind)
			verify(mesh.get_aabb().end.y<=Shell.CASE[kind][4]+.002,kind+" face within fixture")
		var box:AABB=root3.global_transform.affine_inverse()*geom.global_transform*mesh.get_aabb()
		verify(box.position.x>=-size.x-.22 and box.end.x<=size.x+.22,str(kind," ",geom.name," width ",box))
		verify(box.position.z>=-size.y-.22 and box.end.z<=size.y+.22,str(kind," ",geom.name," depth ",box))
		verify(box.position.y>-.008,str(kind," ",geom.name," underside ",box))
		verify(box.end.y<Devices.HEIGHT[kind]+.63,str(kind," ",geom.name," profile ",box))
		for i in mesh.get_surface_count():
			var a:=mesh.surface_get_arrays(i)
			var n:int=a[Mesh.ARRAY_VERTEX].size()
			var ni:int=a[Mesh.ARRAY_INDEX].size()
			verify(n>=3 and ni>=3 and ni%3==0 and mesh.surface_get_material(i)!=null,kind+" topology")
			var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
			var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
			verify(normals.size()==n and colors.size()==n,kind+" vertex channels")
			for k in range(0,n,11):
				verify(absf(normals[k].length_squared()-1.)<.003,kind+" unit normals")
			surfaces+=1
			tris+=int(ni/3.)
			points+=n
	print("Skin ",kind," ",surfaces," surfaces ",points," points ",tris," triangles")

func portrait(page:int,side:String,style:String):
	var face:=side=="face"
	camera.size=52.
	camera.position=Vector3(-22.,149.,81.) if face else Vector3(22.,147.,82.)
	camera.look_at(Vector3(0.,2.,0.))
	for item in stand.get_children():item.free()
	for i in 4:
		var kind:String=Devices.IDS[page*4+i]
		var body:=exhibit(kind,side)
		var e:Vector2=Devices.EXTENT[kind]
		stand.add_child(body)
		if style=="clay" and not face:measure(body,kind)
		if style!="paint":
			for mesh in body.find_children("*","MeshInstance3D",true,false):
				mesh.material_override=clay
				if style=="wire":show_edges(mesh)
			for text3 in body.find_children("*","Label3D",true,false):
				text3.visible=false
		var scale_factor:=minf(17.48/e.x,11.14/e.y)
		body.scale=Vector3.ONE*scale_factor
		body.global_position=Vector3(0.,1.9,0.)+camera.basis.x*((i%2-.5)*45.2)-camera.basis.y*((floori(i/2.)-.5)*25.62)
		body.global_position.y=0.
		body.global_position.z/=.872
		body.rotation.y=-.25 if face else .275
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var filename:=folder+style+"-"+side+str(page)+".jpg"
	verify(img.save_jpg(filename,.97)==OK,"writing "+filename)
	written+=1
	print("Studio ",filename)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or "--fixture" not in args or DisplayServer.get_name()=="headless":
		quit(2)
		return
	var revision:="ShellStudio"
	bare="--bare" in args
	var styles:=["clay","paint"]
	if "--wire" in args:styles.append("wire")
	for arg in args:
		if arg.begins_with("--revision="):revision=arg.trim_prefix("--revision=")
	if not revision.is_valid_identifier():
		quit(2)
		return
	folder="res://build/four/art/"+revision+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	light()
	clay.albedo_color=Color("aaa69c")
	clay.roughness=.549
	wire.albedo_color=Color("253e42")
	wire.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for page in 4:
		for side in ["lid","face"]:
			for style in styles:
				await portrait(page,side,style)
	room.free()
	print("PASS" if not failed else "FAIL"," shell survey ",checks," checks ",written," frames ", failed," errors")
	quit(1 if failed else 0)
