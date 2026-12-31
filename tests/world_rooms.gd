extends SceneTree
## Isolated garage presentation and progression probes. No save files or album edits.
const Garage=preload("res://garage/garage.gd")
const Decor=preload("res://garage/decor.gd")
const NAMES=["Maya","Eli","Jo","Sam","Nina"]
var room:=Garage.new()
var data:={"day":1,"tickets":{},"tray_ids":[],"bays":["","","","",""],"upgrades":[],"decor":Decor.fresh()}
var count:=0
var failed:=false
var destination:="res://build/playtest/world/"
var args:=OS.get_cmdline_user_args()


func _initialize():
	run.call_deferred()


func check(condition: bool, label: String):
	count+=1
	if not condition:
		failed=true
		printerr("FAIL "+label)


func frame(id: String, eye:=Vector3.ZERO, target:=Vector3.ZERO, fov:=62.):
	if eye!=Vector3.ZERO:
		room.camera.global_position=eye
		room.camera.look_at(target)
		room.camera.fov=fov
	for i in 4: await process_frame
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var err:=image.save_png(destination+id+".png")
	check(err==OK,"write "+id)
	print("Captured ",id,"  draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"  triangles ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func decor():
	var save:=Decor.fresh()
	check(Decor.valid(save),"starter")
	for key in Decor.ITEMS:
		var bad:=save.duplicate(true)
		bad.places[key]="aisle"
		check(not Decor.valid(bad),"invalid slot "+key)
		check(not Decor.move_item(save,key,"vinyl",Vector2.ZERO),"move "+key)
		check(save.places[key]=="vinyl","new pad "+key)
		check(Decor.valid(save),"after move")
		var before:=save.duplicate(true)
		check(Decor.undo(save,Decor.PADS[Decor.DEFAULT[key]])!="","player in way")
		check(save==before,"rejected undo is atomic")
		check(not Decor.undo(save,Vector2.ZERO),"undo")
		check(save==Decor.fresh(),"restored")
		check(Decor.move_item(save,key,"leaf",Vector2.ZERO)!="","same or occupied")
		check(Decor.move_item(save,key,"vinyl",Decor.PADS.vinyl)!="","blocked by player")
		check(save==Decor.fresh(),"failed layout change is atomic")
	check(not Decor.valid({"places":save.places,"prior":{"plant":"bad"}}),"reject corrupt undo state")
	check(not Decor.valid(2),"reject bad type")


func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination))
	decor()
	data.queue=NAMES
	root.add_child(room)
	room.sync(data)
	room.set_active(true)
	check(not room.station_enabled("design"),"no second bay at start")
	await frame("opening")
	await frame("lounge",Vector3(1.219,1.418,-.14),Vector3(4.865,1.251,1.576),55.)
	await frame("arcade",Vector3(3.104,1.52,2.37),Vector3(4.77,.82,3.06),55.)
	await frame("workwall",Vector3(-1.741,1.499,1.11),Vector3(.344,1.391,-3.774),53.)
	await frame("plant",Vector3(1.218,1.63,-1.542),Vector3(5.45,1.26,-2.24))
	data.upgrades=["UP23","UP24","UP26","UP28","UP29","UP30","UP31","UP32","UP33","UP34"]
	data.mail_tags=["P01  •  BENCH","P02  •  NEW"]
	room.sync(data)
	await frame("lounge-up",Vector3(1.219,1.418,-.14),Vector3(4.865,1.251,1.576),55.)
	await frame("dog-start",Vector3(3.57,1.112,.97),Vector3(4.713,.724,.824),57.)
	room.lounge.serve()
	for i in 5:
		room.lounge.update(.34)
		await frame("dog-"+str(i))
	await frame("display",Vector3(3.28,1.38,1.482),Vector3(3.81,.966,4.076),51.)
	await frame("storage",Vector3(-2.45,1.33,-1.949),Vector3(-2.45,1.26,-4.038),71.)
	check(not Decor.move_item(data.decor,"arcade","lounge",Vector2.ZERO),"move upright")
	room.sync(data)
	check(room.lounge.arcade_at==Decor.PADS.lounge,"arcade target follows placement")
	await frame("moved",Vector3(.3,1.63,-.17),Vector3(2.388,1.16,3.021))
	if "--hands" in args:
		for i in 5:
			data.carried=i+1
			room.sync(data)
			await frame("hands-"+NAMES[i],Vector3(.445,1.63,-.59),Vector3(.565,1.262,-3.833),62.)
		data.carried=0
		data.mail_held="P12"
		room.sync(data)
		await frame("hands-package")
		data.mail_held=""
	if "--bay" in args: await expansion()
	print("FAIL" if failed else "PASS"," • ",count," author checks")
	room.queue_free()
	for i in 4: await process_frame
	quit(1 if failed else 0)


func expansion():
	data.expanded=true
	data.product={"brand":"Pine & Oak","model":"Grove","revision":3,"finish":"ae863f","stock":4,"sold":18,"returned":0,"score":5,"launched":true}
	data.cell="idle"
	room.sync(data)
	await frame("growth",Vector3(-1.741,1.499,1.11),Vector3(.344,1.391,-3.774),53.)
	await frame("upgrades",Vector3(-1.847,1.585,2.464),Vector3(2.98,1.36,-3.193))
	await frame("threshold",Vector3(2.035,1.63,-1.932),Vector3(7.422,1.36,-2.58))
	await frame("annex",Vector3(6.155,1.63,-2.31),Vector3(12.115,1.193,-.081))
	await frame("design",Vector3(9.41,1.63,-.89),Vector3(8.7,1.24,-3.868))
	await frame("shipping",Vector3(7.383,1.63,.793),Vector3(8.7,1.265,3.913))
	await frame("assembly",Vector3(9.56,1.63,-1.979),Vector3(12.6,1.19,-.18))
	await frame("home",Vector3(8.08,1.63,-2.53),Vector3(3.8,1.263,-2.263))
	for i in 5:
		data.bays[i]="#%03d CELL"%(i+1)
		data.cell_job=i+1
		data.cell="running"
		data.cell_phase="Transfer"
		room.sync(data)
		for k in 6: await process_frame
		data.cell_phase="Service"
		room.sync(data)
		for k in 35: await process_frame
		check(not room._bays[i].part.visible,"no duplicate in bay "+str(i))
		await frame("service-"+NAMES[i],Vector3(10.935,1.63,-.61),Vector3(12.75,1.26,-.22),58.)
		data.bays[i]=""
	data.cell="stopped"
	room.sync(data)
	await frame("interlock")
	data.cell="idle"
	data.cell_job=0
	room.sync(data)
	await frame("idle")
	var plan:=Camera3D.new()
	room.add_child(plan)
	plan.position=Vector3(4.1,11.,0)
	plan.near=8.39
	plan.rotation.x=-PI*.5
	plan.projection=Camera3D.PROJECTION_ORTHOGONAL
	plan.size=11.3
	plan.current=true
	await frame("floorplan")

