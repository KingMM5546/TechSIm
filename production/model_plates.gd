extends SceneTree
## Export render data from the actual interactive fault pose. Synthetic ticket
## only. The sibling model_plates.py script handles Cycles camera and lighting.
const Hardware=preload("res://bench/hardware.gd")
const Fit=preload("res://bench/service.gd")
const STEPS={"pc":6,"console":2,"tv":3,"radio":0,"mouse":2,"router":0,"player":0,
	"camera":2,"keyboard":1,"speaker":1,"reader":1,"phone":1,"tablet":2,"arcade":3,
	"handheld":3,"synth":3,"laptop":3,"mini":3,"gpu":5}
const OUT:="res://build/three/model_sources/"

func _initialize():
	run.call_deferred()

static func vector(p:Vector3)->Array:
	return [p.x,p.y,p.z]

static func write_surface(f:FileAccess,m:MeshInstance3D,i:int)->Dictionary:
	var mesh:=m.mesh
	var a:=mesh.surface_get_arrays(i)
	var row:={"name":str(m.name),"pos":vector(m.global_position),"matrix":[vector(m.global_basis.x),vector(m.global_basis.y),vector(m.global_basis.z)]}
	var material:=m.get_active_material(i) as StandardMaterial3D
	if material:
		row.rough=material.roughness
		row.metal=material.metallic
		row.albedo=material.albedo_color.to_html(false)
		row.srgb=material.vertex_color_is_srgb
		row.vertex=material.vertex_color_use_as_albedo
		row.base_map=material.albedo_texture.resource_path if material.albedo_texture else ""
		row.normal=material.normal_texture.resource_path if material.normal_texture else ""
		row.triplanar=material.uv1_triplanar
		row.normal_level=material.normal_scale
		row.tag=material.resource_name
	var channels:={"co":Mesh.ARRAY_VERTEX,"n":Mesh.ARRAY_NORMAL,"uv":Mesh.ARRAY_TEX_UV,"col":Mesh.ARRAY_COLOR,"f":Mesh.ARRAY_INDEX}
	for name_id in channels:
		var data:Variant=a[channels[name_id]]
		if data==null or data.is_empty(): continue
		var bytes:PackedByteArray=data.to_byte_array()
		row[name_id]=[f.get_position(),bytes.size()]
		f.store_buffer(bytes)
	return row

func write_model(kind:String):
	var frame:=Node3D.new()
	root.add_child(frame)
	var hw=Hardware.new(kind)
	var state:=Fit.fresh(kind)
	state.stage="inside"
	state.turns=[0,0,0,0]
	state.step=STEPS[kind]
	hw.build(frame,state,true,true,-1)
	var box:=AABB()
	var rows:=[]
	var prefix:=OUT+kind
	var f:=FileAccess.open(prefix+".dat",FileAccess.WRITE)
	for child in hw.pad.find_children("*","MeshInstance3D",true,false):
		var m:=child as MeshInstance3D
		if not m.is_visible_in_tree() or not m.mesh: continue
		var obj:=m.global_transform*m.mesh.get_aabb()
		box=box.merge(obj) if box.has_surface() else obj
		for i in m.mesh.get_surface_count():
			rows.append(write_surface(f,m,i))
	f.close()
	var marks:={}
	for item in hw.targets:
		if item[1].begins_with("slot") or item[1]=="cover": continue
		marks[item[1]]=vector(item[0].to_global(item[2].get_center()))
	var spec:={"kind":kind,"rows":rows,"targets":marks,"focus":vector(hw.target_world()),"purpose":hw.target_key,
		"box":[vector(box.position),vector(box.end)]}
	f=FileAccess.open(prefix+".json",FileAccess.WRITE)
	f.store_string(JSON.stringify(spec,"  "))
	f.close()
	print(kind,"   ",rows.size()," surfaces / ",hw.target_key," at ",hw.target_world(),"  ",box)
	frame.free()

func run():
	var args:=OS.get_cmdline_user_args()
	if "--fixture" not in args:
		quit(2)
		return
	var result:=DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if result!=OK:
		quit(1)
		return
	for kind in STEPS:
		if "--surface-pass" in args and kind not in ["gpu","mouse","reader","phone","handheld","laptop","mini"]: continue
		if "--one" in args and kind!=args[args.find("--one")+1]: continue
		write_model(kind)
		await process_frame
	print("Plate sources ready.")
	quit()
