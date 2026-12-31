# Copy this script to a disposable Godot project's root, then run
# godot --headless --fixed-fps 60 -s verify_table.gd -- --fixture
extends SceneTree
const Table=preload("res://bench/furniture.gd")
var count:=0
var failed:=false
var camera:=Camera3D.new()
var racks=Table.new()
var table=Table.new()
var holder:Node3D

func _initialize():
	test.call_deferred()

func check(cond:bool,tag:String):
	count+=1
	if not cond:
		push_error("FAIL "+tag)
		failed=true

func pose(target:Vector3,pitch:float,size:float):
	camera.rotation_degrees=Vector3(-pitch,0,0)
	camera.position=target+camera.basis.z*100
	camera.size=size

func check_rays(builder):
	for hit in builder.targets:
		if hit[1].begins_with("drawer"):continue
		var world=hit[0].to_global(hit[2].get_center())
		var p=camera.unproject_position(world)
		var found=builder.ray(camera.project_ray_origin(p),camera.project_ray_normal(p))
		check(found[0]==hit[1],hit[1]+" masked by "+found[0])
		check(p.y>=78 and p.y<=603,hit[1]+" outside active region")

func show_rack(slots,tool,drawer,arrange,wide=false):
	if holder:holder.free()
	holder=Node3D.new()
	root.add_child(holder)
	racks.tools(holder,slots,tool,false,drawer,arrange,wide)

func test():
	root.size=Vector2i(1280,720)
	await process_frame
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	var bench=Node3D.new()
	root.add_child(bench)
	table.build(bench)
	pose(Vector3(0,0,-2),45,50)
	check_rays(table)
	table.set_meter("4.11")
	check(table._lcd.visible and table.display.text=="4.11","segment readout")
	table.set_meter("ERR")
	check(table.display.visible and not table._lcd.visible,"letter display")
	table.set_lamp(false)
	check(not table.task_light.visible,"lamp off")
	table.set_lamp(true)
	check(table.task_light.visible,"lamp on")
	var slots={"driver":0,"pick":1,"tweezers":2,"insert":5}
	for i in 2:
		pose(Vector3(0,-4.25-i*5,21.8),56,30.7)
		show_rack(slots,"hand",i,false)
		check_rays(racks)
	show_rack(slots,"meter",0,false)
	check(not racks.models.has("meter"),"held meter leaves probe home")
	slots={"driver":8,"pick":9,"tweezers":10,"insert":11}
	var initial=slots.duplicate()
	table.set_wide(true)
	check(not table.work_mat.visible and table.wide_mat.visible,"cleared surface")
	show_rack(slots,"hand",0,false,true)
	check(initial==slots,"staged positions preserved")
	for key in initial:
		check(racks.models.has(key),"wide "+key+" reachable")
	table.set_wide(false)
	for key in Table.NAMES.keys()+Table.CONSUMABLES.keys():
		var item=Table.tool_mesh(key,true)
		check(item.get_aabb().size.z>2,key+" exposed tool shape")
		item.free()
	pose(Vector3(0,3,-2.52),81,40.5)
	for i in 4:
		for idx in 12:
			var mods={"driver":0,"pick":1,"tweezers":2,"insert":3}
			var key=mods.keys()[i]
			var occupied=mods.find_key(idx)
			if occupied!=null:mods[occupied]=i
			mods[key]=idx
			show_rack(mods,"hand",-1,true)
			check(racks.targets.size()==12,"arrange 12 anchors")
			check(racks.models.has(key),"visible at "+str(idx))
			check_rays(racks)
	bench.free()
	holder.free()
	print("Table interaction checks ",count," pass=",not failed)
	quit(1 if failed else 0)

