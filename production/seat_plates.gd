extends SceneTree
## Offline source pass for the casebook's second photo series. Export the
## playable model with the corresponding bay separated at native scale.
## No game state, player save, root scene, editor import or variant mutation.
const Writer=preload("res://production/model_plates.gd")
const Hardware=preload("res://bench/hardware.gd")
const Pad=preload("res://bench/controller.gd")
const Repair=preload("res://bench/repair.gd")
const Fit=preload("res://bench/service.gd")
const Deep=preload("res://bench/teardown.gd")
const Components=preload("res://bench/components.gd")
const Assembly=preload("res://bench/neighborhood/assembly.gd")
const Shell=preload("res://bench/neighborhood/enclosures.gd")
const Module=preload("res://bench/modules.gd")
const OUT:="res://build/three/seat_sources/"

func _initialize():
	run.call_deferred()

func write_model(kind:String)->bool:
	var frame:=Node3D.new()
	root.add_child(frame)
	var state:=Repair.fresh() if kind=="pad" else Fit.fresh(kind)
	state.stage="inside"
	state.turns=[0,0,0,0]
	state.connected=true
	state.routed=true
	state.casefile={"variant":7,"diagnosed":true}
	state.teardown=Deep.fresh(kind)
	var key:=Module.get_part(kind)
	var body:Node3D
	var part:Node3D
	var deck:float=0.
	var lift:float=1.
	if kind=="pad":
		var pad=Pad.new()
		pad.build(frame,state,true,true,-1)
		body=pad.pad
		part=pad.models[key]
	else:
		state.step=Fit.STEPS[kind].size()
		state.applied=true
		var hw=Hardware.new(kind)
		if kind in Shell.Devices.IDS:
			# The Parts mat normalizes scale for handling. Here each component
			# goes back on the original tray, with no jig transform applied.
			body=hw.group(frame)
			hw.pad=body
			hw.r=state
			Assembly.body(body,kind)
			deck=Shell.deck(kind)
			lift=Shell.lift(kind)
			var service:=hw.group(body,Vector3.UP*deck)
			service.scale.y=lift
			var groups:=Components.populate(hw,state,service)
			part=groups[key]
		else:
			# The production assemblies already have named surface groups for
			# the locator posts and auxiliary cards, including their materials.
			hw.build(frame,state,true,true,-1)
			body=hw.pad
	var box:=AABB()
	var lifted:=AABB()
	var rows:=[]
	var prefix:=OUT+kind
	var f:=FileAccess.open(prefix+".dat",FileAccess.WRITE)
	if not f: return false
	for child in body.find_children("*","MeshInstance3D",true,false):
		var m:=child as MeshInstance3D
		if not m.is_visible_in_tree() or not m.mesh: continue
		var is_part:bool=(m==part or part.is_ancestor_of(m)) if part!=null else ("td_"+str(m.name))==key
		if kind=="console" and m.name in ["Rotor","Lead"]: is_part=true
		if kind=="tv" and m.name=="Latch1": is_part=true
		var obj:=m.global_transform*m.mesh.get_aabb()
		box=box.merge(obj) if box.has_surface() else obj
		if is_part: lifted=lifted.merge(obj) if lifted.has_surface() else obj
		for i in m.mesh.get_surface_count():
			var row:=Writer.write_surface(f,m,i)
			row.moving=is_part
			rows.append(row)
	f.close()
	if not lifted.has_surface():
		push_error("No mesh for "+kind+" "+key)
		return false
	var spec:={"kind":kind,"purpose":key,"rows":rows,"targets":{key:Writer.vector(lifted.get_center())},
		"focus":Writer.vector(lifted.get_center()),"deck":deck,"lift":lift,
		"module_box":[Writer.vector(lifted.position),Writer.vector(lifted.end)],
		"box":[Writer.vector(box.position),Writer.vector(box.end)]}
	f=FileAccess.open(prefix+".json",FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify(spec,"  "))
	f.close()
	print(kind,"  ",key," / ",rows.size()," surfaces. ",lifted)
	frame.free()
	return true

func run():
	var args:=OS.get_cmdline_user_args()
	if "--fixture" not in args:
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))!=OK:
		quit(1)
		return
	for kind in Module.DATA:
		if "--one" in args and kind!=args[args.find("--one")+1]: continue
		if not write_model(kind):
			quit(1)
			return
		await process_frame
	print("Module plate sources ready.")
	quit()
