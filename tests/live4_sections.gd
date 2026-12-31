extends "res://tests/live4.gd"
## Compare projected module data with a fresh full parts jig. The first pass
## mounts one part before the rest have been built. Later passes deliberately
## reverse the order and reload the initial ticket after the repaired ticket.
const Components=preload("res://bench/components.gd")
const Modules=preload("res://bench/modules.gd")
const Hardware=preload("res://bench/hardware.gd")
const Controller=preload("res://bench/controller.gd")
var fresh_us:=[]
var prior_us:=[]

func describe(node:Node3D)->Array:
	var signature:=[node.transform,node.visible]
	if node is MeshInstance3D:
		var mesh:Mesh=node.mesh
		signature.append(node.material_override)
		signature.append(node.layers)
		for i in mesh.get_surface_count():
			signature.append(mesh.surface_get_arrays(i))
			signature.append(mesh.surface_get_material(i))
			signature.append(node.get_surface_override_material(i))
	for obj in node.get_children():
		if obj is Node3D:signature.append(describe(obj))
	return signature

func compare(kind:String):
	var id:String=Modules.DATA[kind][Modules.PART]
	var hw=Controller.new() if kind=="pad" else Hardware.new(kind)
	var start_data:=[]
	for pass_id in 3:
		context=kind+" "+id+" step "+str(pass_id)
		var r:=Bench.new_repair() if kind=="pad" else Fit.fresh(kind)
		r.casefile=Diagnosis.fresh(7,true,false,count+1)
		r.teardown=Teardown.fresh(kind)
		if pass_id==1:
			r.stage="test"
			r.connected=true
			r.routed=true
			r.casefile.diagnosed=true
			if kind!="pad":r.step=Fit.STEPS[kind].size()
		var before:Dictionary=r.duplicate(true)
		var mount:=Node3D.new()
		root.add_child(mount)
		expect(Components.populate(hw,r,mount,"td_unknown").is_empty() and mount.get_child_count()==0,"reject unknown part")
		var full:Dictionary={}
		if pass_id==1:full=Components.populate(hw,r,mount)
		var single:=Node3D.new()
		mount.add_child(single)
		var began:=Time.get_ticks_usec()
		var subset:=Components.populate(hw,r,single,id)
		var duration:=Time.get_ticks_usec()-began
		if pass_id==0:fresh_us.append(duration)
		else:prior_us.append(duration)
		expect(subset.keys()==[id] and single.get_child_count()==1,"single part")
		if pass_id==0:
			for key in Components._focused:
				expect(not Components.sliced.has(key),"focused geometry never entered the assembly cache")
		if not full:full=Components.populate(hw,r,mount)
		expect(Components._focused.is_empty(),"full lookup released partial caches")
		expect(full.has(id) and full.has("td_main") and full.td_main.get_child_count()>0,"whole jig available")
		expect(full[id].get_child_count()>0,"module has geometry")
		if errors:
			mount.free()
			return
		var scan:=describe(subset[id])
		expect(scan==describe(full[id]),"same mesh channels, poses and materials")
		expect(r==before,"ticket unchanged")
		if pass_id==0:start_data=scan
		if pass_id==2:expect(scan==start_data,"no stale repair pose")
		mount.free()
		if errors:return

func run():
	for kind in Catalog.MODEL:
		compare(kind)
		if errors:return
	fresh_us.sort()
	prior_us.sort()
	print("First section us p50=",fresh_us[10]," max=",fresh_us.back())
	print("Repeat section us p50=",prior_us[20]," max=",prior_us.back())
	await frames(2)
	print("PASS section equivalence ",count," checks on 60 builds, errors ",errors)
	quit()
