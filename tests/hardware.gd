extends "res://bench/bench_test.gd"
## Viewport events including a full isolation cycle, every fastener and consumable.
const Fit=preload("res://bench/service.gd")
const Catalog=preload("res://shop/catalog.gd")
var station:=""
var capture:bool="--capture" in OS.get_cmdline_user_args()
var captures:=0

func shot(id:String):
	if not capture: return
	if tech and not "--both" in OS.get_cmdline_user_args(): return
	await create_timer(.314).timeout
	await RenderingServer.frame_post_draw
	var name_id:="res://build/two/bench-"+station+("_T_" if tech else "_")+id+".png"
	var image=root.get_texture().get_image()
	check(image.save_png(name_id)==OK,"capture "+id)
	captures+=1

func target(id:String)->Vector2:
	for builder in [b.model,b.table,b.racks]:
		for part in builder.targets:
			if part[1]!=id: continue
			var pos:Vector2=b.camera.unproject_position(part[0].to_global(part[2].get_center()))
			for delta in [Vector2.ZERO,Vector2.UP*8,Vector2.RIGHT*8,Vector2.DOWN*7,Vector2.LEFT*8,Vector2.RIGHT*20]:
				if b.at(pos+delta)==id: return pos+delta
			print("miss ",id," ",pos," hit ",b.at(pos))
	check(false,station+" / target "+id+" over "+str(b.r.step))
	return Vector2(-1,-1)

func action(id:String):
	if B.Fasteners.is_thread(id):
		turn(id)
		return
	var start=target(id)
	if start.x<0.: return
	var end:Vector2=start
	if tech:
		if b.tool=="swab":
			check(preload("res://tests/swab4_input.gd").trace(b),station+" swab over "+id)
			return
		var destination:=Fit.drag_target(station,id)
		if destination: end=target(destination)
	button(start,true)
	if end!=start: motion(end)
	button(end,false)

func run():
	await process_frame
	var args:=OS.get_cmdline_user_args()
	var list:Array=["console","pc","tv"]
	if "--all" in args: list.append_array(Catalog.New.IDS)
	if args.has("--one"): list=[args[args.find("--one")+1]]
	for name_id in list:
		for detailed in [false,true]:
			if fail: break
			tech=detailed
			station=name_id
			print("start ",name_id," tech=",tech)
			await perform()
	print("Hardware checks ",passes,", captures ",captures,", failed ",fail)
	quit(1 if fail else 0)

func perform():
	b=B.new()
	root.add_child(b)
	var state=Fit.fresh(station)
	var supplies=Catalog.INITIAL.duplicate()
	supplies.ribbon=1
	b.start(state,B.new_layout(),tech,tech,supplies)
	b.changed.connect(commit)
	b.feedback.connect(func(why:String,ok:bool):
		if not ok: print("rejected ",why))
	attach_dock()
	open_dock()
	await shot("connection")
	dock_click("power")
	check(state.stage=="isolate",station+" fault reproduced")
	await shot("fault")
	dock_click("isolate")
	key(KEY_X)
	await shot("screws")
	key(KEY_1)
	for i in 4:
		action("screw"+str(i))
		if fail: return
	check(state.turns==[0,0,0,0],station+" fasteners parked")
	key(KEY_2)
	check(preload("res://tests/seam4_input.gd").trace(b),"continuous seam")
	check(state.stage=="inside",station+" open")
	if fail: return
	key(KEY_SPACE)
	await shot("open")
	key(KEY_C)
	await shot("lens")
	key(KEY_C)
	var step:=0
	for entry in Fit.STEPS[station]:
		var id:String=entry[0]
		var tool:String=entry[1]
		if b.tool!=tool: b.equip(tool)
		if tool in Catalog.ITEMS or id in ["fan_in","lift","refit","strip","lock1","bolt0"]:
			motion(target(id))
			await shot(id)
		action(id)
		if fail: return
		step+=1
		check(state.step==step,station+" / "+id)
		if fail: return
	check(state.routed and state.connected,station+" repair complete")
	key(KEY_SPACE)
	await shot("repaired")
	action("cover")
	if fail: return
	check(state.stage=="tighten",station+" closed")
	key(KEY_1)
	for i in 4:
		if tech: action("slot"+str(i))
		action("screw"+str(i))
		if fail: return
	check(state.turns==[2,2,2,2],station+" reassembled")
	open_dock()
	dock_click("isolate")
	dock_click("power")
	check(state.tested,"test restored")
	for test in Fit.CHECKS: dock_click(test)
	await shot("tested")
	check(state.checks.size()==2,"fully verified")
	hud.free()
	root.remove_child(b)
	b.free()
	await process_frame
