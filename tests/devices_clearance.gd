extends SceneTree
## Enumerate actual transformed meshes of each repair. Check mat contact, parked
## panels, cover clearance and active hit geometry across every service stage.
const Devices = preload("res://shop/new_devices.gd")
const Hardware = preload("res://bench/hardware.gd")
const Service = preload("res://bench/service.gd")
const Shell = preload("res://bench/neighborhood/enclosures.gd")
var checks := 0
var failures := 0
var inspected := 0
var motions := 0
var states := 0
var kind:String
var index:int
var library := {}

func _init() -> void:
	call_deferred("run")

func check(ok:bool,detail:String) -> void:
	checks += 1
	if ok: return
	if failures<60:
		print("FAIL ",kind," step ",index,"  ",detail)
	failures += 1

func mesh_bounds(mesh:Mesh,pose:Transform3D) -> AABB:
	var key := str(mesh.get_instance_id(),":",pose)
	if key in library: return library[key]
	var box := AABB()
	var start := true
	for surface in mesh.get_surface_count():
		var points:PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for p in pose*points:
			if start:
				box = AABB(p,Vector3.ZERO)
				start = false
			else:
				box = box.expand(p)
		inspected += points.size()
	library[key] = box
	return box

func probe(model:Node3D,service:bool) -> AABB:
	var heights := AABB()
	var first := true
	for node:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var b := mesh_bounds(node.mesh,node.global_transform)
		var message := str(node.name," ",b)
		check(b.is_finite() and b.has_surface(),message+" nonfinite or empty")
		check(b.position.y>=-.003,message+" under worktop")
		if first:
			heights = b
			first = false
		else:
			heights = heights.merge(b)
		if service:
			var ceiling:float = Devices.HEIGHT[kind]-Shell.lid_depth(kind)-.06
			var dims:Vector2 = Devices.EXTENT[kind]
			check(b.end.y<ceiling+.007,message+" above closed cover, ceiling="+str(ceiling))
			check(maxf(absf(b.position.x),absf(b.end.x))<dims.x-.06,message+" crosses sides")
			check(maxf(absf(b.position.z),absf(b.end.z))<dims.y-.06,message+" crosses ends")
	return heights

func inside(hw,parent:Node3D) -> void:
	var case_bounds := probe(hw.pad,false)
	var lid:Node3D = hw.models.rear
	var parked := probe(lid,false)
	var source:Node3D = hw.pad.get_node("Service")
	probe(source,true)
	check(not case_bounds.intersects(parked),"panel overlaps body")
	check(case_bounds.position.y<=.19,"device floats "+str(case_bounds))
	check(parked.position.y>=.1,"panel too low")
	var active := "cover" if index==Devices.STEPS[kind].size() else str(Devices.STEPS[kind][index][0])
	check(hw.target_key==active,"focus target is "+hw.target_key+" instead of "+active)
	for id in [active,Devices.DRAG[kind].get(active,"")]:
		if not id: continue
		var entries:Array = hw.targets.filter(func(entry): return entry[1]==id)
		check(entries.size()==1,"missing or repeated target "+id)
		if not entries: continue
		var hit:Array = entries[0]
		var world:Vector3 = hit[0].to_global(hit[2].get_center())
		var dir := Vector3(0.,-.973,-.232).normalized()
		var nearest:Array = hw.ray(world-dir*79.,dir)
		check(nearest[0]==id,"surface "+id+" intercepted by "+nearest[0])
		if id!="cover": check(hit[0]==hw.pad,"off-object target "+id)
	motions += hw.points.get("motions",[]).size()
	for move:Array in hw.points.get("motions",[]):
		var piece:MeshInstance3D = move[0]
		var before:Transform3D = move[1]
		for t in [.2,.4,.6,.8]:
			var pose:Transform3D = piece.get_parent().global_transform*before.interpolate_with(piece.transform,t)
			var sweep := mesh_bounds(piece.mesh,pose)
			check(sweep.position.y>=-.006,str(piece.name," clips desk at ",t," ",sweep))
	parent.free()

func visit(asset:String) -> void:
	kind = asset
	var hw := Hardware.new(kind)
	var r := Service.fresh(kind)
	r.turns = [0,0,0,0]
	r.stage = "inside"
	for i in range(Devices.STEPS[kind].size()+1):
		index = i
		r.step = i
		r.connected = Service.done(r)
		r.routed = Service.done(r)
		var parent := Node3D.new()
		root.add_child(parent)
		hw.build(parent,r,true,true,-1)
		inside(hw,parent)
		states += 1
	for phase in ["loosen","tighten","diagnose","test"]:
		var parent := Node3D.new()
		root.add_child(parent)
		r.stage = phase
		hw.build(parent,r,true,true,-1)
		var size := probe(hw.pad,false)
		check(size.position.y<=.19,"case floats")
		for i in 4:
			var targets:Array = hw.targets.filter(func(entry): return entry[1]=="screw"+str(i))
			check(targets.size()==1,"missing screw "+str(i))
			if not targets: continue
			var point:Vector3 = targets[0][0].to_global(targets[0][2].get_center())
			check(hw.ray(point+Vector3.UP*46.,Vector3.DOWN)[0]=="screw"+str(i),"blocked screw "+str(i))
		parent.free()
		states += 1

func run() -> void:
	for id in Devices.IDS: visit(id)
	print("Clearance checks %d, poses %d, transitions %d, sampled vertices %d, failures %d"%[
		checks,states,motions,inspected,failures])
	quit(1 if failures else 0)
