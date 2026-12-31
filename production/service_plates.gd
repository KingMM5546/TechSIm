extends SceneTree
## These are isolated examples. No account, ticket or imported asset is written.
## Extract the bench's own assembled geometry, keeping the roles of each layer.
const Writer=preload("res://production/model_plates.gd")
const Jig=preload("res://bench/jig.gd")
const Hardware=preload("res://bench/hardware.gd")
const Return=preload("res://bench/return_side.gd")
const Deep=preload("res://bench/teardown.gd")
const OUT:="res://build/four/service_sources/"
const SAMPLES=["j1","j1_ok","l1","l1_ok","l1_clip","l1_clip_ok","p1","p1_ok","c1","c1_lift"]

func _initialize():extract.call_deferred()

func extract():
	if "--fixture" not in OS.get_cmdline_user_args() or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))!=OK:
		quit(1)
		return
	if Return.TERMINALS!=13 or Return.PAD_COUNT!=22 or Jig.new().stock.WIRE_COLORS.size()!=3:
		quit(2)
		return
	for kind in SAMPLES:
		if not save(kind):
			quit(3)
			return
		await process_frame
	print("Matched teaching assemblies ready")
	quit()

func save(id:String)->bool:
	var hw:=Hardware.new("keyboard")
	var table:=Node3D.new()
	root.add_child(table)
	var j:=Jig.new()
	j.hw=hw
	j.kind="keyboard"
	j.root=table
	var point:=id.get_slice("_",0)
	var v:int={"j1":2,"l1":3,"p1":1,"c1":4}[point]
	var good:=id.ends_with("_ok")
	j.r={"casefile":{"variant":v,"serial":12},"kind":"keyboard","teardown":Deep.fresh("keyboard"),"joint_mount":not id.contains("clip")}
	if good:j.r.teardown.work=Deep.required(j.r).duplicate()
	hw.r=j.r
	var chosen:Node3D
	if point=="j1":
		chosen=hw.group(table,Vector3(0,0,-6.901))
		j._plug(chosen)
	else:
		j.r.teardown.out=["td_main"]
		j.r.teardown.unlock=id=="c1_lift"
		j._underside(table)
		chosen=hw.models.td_main
		var inverse:=chosen.global_transform.affine_inverse()
		table.transform=inverse
		if id=="c1_lift":
			var lifted:Node3D=hw.models.td_card
			lifted.rotation.x=-.267
			lifted.position+=Vector3(.0,1.163,-.642)
			hw.models["stud_card_0"].get_parent().hide()
	var rows:=[]
	var prefix:=OUT+id
	var f:=FileAccess.open(prefix+".dat",FileAccess.WRITE)
	if not f:return false
	var bounds:=AABB()
	for m:MeshInstance3D in chosen.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree() or not m.mesh or m.name=="P1":continue
		var aabb:AABB=m.global_transform*m.mesh.get_aabb()
		bounds=bounds.merge(aabb) if bounds.has_surface() else aabb
		for surface in m.mesh.get_surface_count():
			var row:=Writer.write_surface(f,m,surface)
			var pigment:=m.get_active_material(surface) as ShaderMaterial
			if pigment and pigment.shader==preload("res://bench/stock.gdshader"):
				var base:Vector3=pigment.get_shader_parameter("tint")
				var response:Vector4=pigment.get_shader_parameter("coating")
				row.albedo=Color(base.x,base.y,base.z).linear_to_srgb().to_html(false)
				row.vertex=true
				row.srgb=true
				row.metal=response.x
				row.rough=response.y
			row.moving=true
			rows.append(row)
	f.close()
	if not rows:return false
	var spec:={"kind":id,"rows":rows,"focus":[0,0,0],"lift":1.,"deck":0.,"purpose":point,
		"box":[Writer.vector(bounds.position),Writer.vector(bounds.end)],"fingers":Writer.vector(Jig.FINGERS_AT),
		"count":Return.TERMINALS,"spacing":Return.SPACING,"start":Return.TERMINAL_X,"clean":good}
	f=FileAccess.open(prefix+".json",FileAccess.WRITE)
	f.store_string(JSON.stringify(spec))
	f.close()
	print(id," · ",rows.size()," surfaces · ",bounds)
	table.free()
	return true
