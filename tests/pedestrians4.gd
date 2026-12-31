extends SceneTree
## Run with a display, --resolution 1600x900 -- --fixture. No profile or file I/O.
const Levels=preload("res://garage/people/street_lod.gd")
const Resident=preload("res://garage/people/resident.gd")
const Attendant=preload("res://garage/people/attendant.gd")
var camera:=Camera3D.new()
var errors:=0
var checks:=0
var samples:=0
var who:=""

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":
		printerr("Editor display --fixture required")
		camera.free()
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,detail:String):
	checks+=1
	if not ok:
		if errors<6:printerr("FAIL STREET LOD ",who," ",detail)
		errors+=1

func skinned(actor:Node)->MeshInstance3D:
	for part:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if part.skin:return part
	return null

func verify(source:ArrayMesh,full:ArrayMesh,walker:ArrayMesh):
	var original:Dictionary=source.get("_surfaces")[0]
	var regular:Dictionary=full.get("_surfaces")[0]
	var variant:Dictionary=walker.get("_surfaces")[0]
	var levels:Array=variant.get("lods",[])
	check(not levels.is_empty() and levels==original.get("lods"),"exact imported table")
	check(not regular.has("lods"),"intact full mesh cache")
	variant.erase("lods")
	check(regular==variant,"all packed fields except LOD unchanged")
	check(full.get_aabb()==walker.get_aabb() and full.custom_aabb==walker.custom_aabb,"bounds")
	var arrays:=full.surface_get_arrays(0)
	check(arrays==walker.surface_get_arrays(0),"identical base, UVs, colors, weights and indices")
	var verts:int=arrays[Mesh.ARRAY_VERTEX].size()
	var top:int=arrays[Mesh.ARRAY_INDEX].size()
	check(verts>0 and verts<=65535 and arrays[Mesh.ARRAY_COLOR].size()==verts,"fabric masks")
	check(arrays[Mesh.ARRAY_BONES].size()>=4*verts and arrays[Mesh.ARRAY_WEIGHTS].size()==arrays[Mesh.ARRAY_BONES].size(),"rig channels")
	var previous:=0.
	var tris:=[]
	for i in range(0,levels.size(),2):
		var t:float=levels[i]
		var stream:PackedByteArray=levels[i+1]
		check(is_finite(t) and t>previous,"threshold order")
		check(stream.size()>0 and stream.size()%6==0 and stream.size()<2*top,"decreasing triangle count")
		var largest:=0
		for k in range(0,stream.size(),2):largest=maxi(largest,stream.decode_u16(k))
		check(largest<verts,"index outside mesh")
		previous=t
		top=stream.size()>>1
		tris.append(floori(top/3.))
	print("SHAPE ",who," verts=",verts," lod_triangles=",tris)

func sample(part:MeshInstance3D,mesh:ArrayMesh)->Vector2i:
	part.mesh=mesh
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func trial(actor:Attendant):
	var source_actor:=Resident.actor(Resident.face(who))
	var source:=skinned(source_actor).mesh as ArrayMesh
	source_actor.free()
	var part:=skinned(actor)
	check(part!=null and source!=null,"skinned body")
	if errors:return
	var full:=Resident._fit(source,Resident.face(who))
	var override_before:=part.material_override
	var skin_before:=part.skin
	var rig:=part.get_node_or_null(part.skeleton) as Skeleton3D
	check(rig!=null and rig.get_bone_count()==33 and override_before is ShaderMaterial,"live skeleton and fabric")
	var walker:=part.mesh as ArrayMesh
	check(walker!=full,"no LOD copy, native keys "+str(source.get("_surfaces")[0].keys())+" dressed "+str(full.get("_surfaces")[0].keys()))
	if errors:return
	check(Levels.choose(who,source,full)==walker,"cached pedestrian")
	for client in ["Mei","Kit","Rosa","Malik"]:
		check(Levels.choose(client,source,full)==full,"unchanged "+client)
	verify(source,full,walker)
	if errors:return
	var high:int=floori(full.surface_get_array_index_len(0)/3.)
	# Same posed body, shader, skin and accessories on both sides.
	actor.wave()
	for i in 19:actor.advance(1./30.,Vector3(0,1.63,2),false)
	var prior:=0
	for distance in [1.7,11.32,19.68]:
		camera.position=Vector3(0.,1.63,distance)
		camera.look_at(Vector3(0.,.96,0.))
		var a:=await sample(part,full)
		var pixels:PackedByteArray=root.get_texture().get_image().get_data() if distance<2. else PackedByteArray()
		var b:=await sample(part,walker)
		var equal:bool=distance>=2. or pixels==root.get_texture().get_image().get_data()
		var c:=await sample(part,full)
		samples+=1
		print("DRAW ",who," distance=",distance," full=",a," street=",b," full_again=",c," saved=",a.y-b.y," near_pixels=",equal if distance<2. else "n/a")
		check(a==c and a.y>=high and b.x==a.x and b.y>0,"A/B/A visible and stable")
		check(part.material_override==override_before and part.skin==skin_before and part.get_node_or_null(part.skeleton)==rig,"material and skin references")
		if distance<2.:check(a==b and equal,"near image unchanged")
		else:check(a.y>b.y and a.y-b.y>=prior,"distant triangle reduction")
		prior=a.y-b.y

func run():
	root.add_child(camera)
	camera.fov=62.
	camera.far=62.
	camera.current=true
	var sun:=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-29.,-16.,0.)
	sun.shadow_enabled=false
	print("DISPLAY ",root.size," ",RenderingServer.get_video_adapter_name()," MSAA=",root.msaa_3d," threshold=",root.mesh_lod_threshold)
	for id in ["Sky","Mo","Pat"]:
		who=id
		var actor:=Attendant.new()
		actor.setup(who,Vector3.ZERO)
		root.add_child(actor)
		await trial(actor)
		actor.free()
		await process_frame
		if errors:break
	check(samples==9,"all render comparisons")
	if not errors:print("PASS STREET LOD ",checks," checks, ",samples," distance comparisons")
	sun.free()
	camera.free()
	await process_frame
	quit(int(errors>0))
