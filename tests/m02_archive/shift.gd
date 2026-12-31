extends SceneTree
# Godot -s tests/shift.gd -- --fixture [--capture]
# Station approach and elapsed time are fixtures. Key and pointer events go through the viewport.
var game
var failed := false
var capture := "--capture" in OS.get_cmdline_user_args()
var path := "user://m01_test.save"

func _initialize():
	if "--fixture" not in OS.get_cmdline_user_args() or not OS.has_feature("editor"):
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,detail:String):
	if not ok:
		printerr("FAIL ",detail)
		failed = true
		quit(1)
	else:
		print("OK  ",detail)

func frames(n:=3):
	for i in n: await process_frame

func snap(id:String):
	await frames()
	if is_instance_valid(game.ui.modal):
		var box:Rect2 = game.ui.board.get_global_rect()
		check(Rect2(0,0,1280,720).encloses(box),id + " fits")
	if capture:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		check(img.save_png("res://build/"+id+".png")==OK,"wrote "+id)

func key(code:int):
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	root.push_input(ev,true)
	ev.pressed = false
	root.push_input(ev,true)
	await frames()

func click(p:Vector2,end:=Vector2.INF):
	var e := InputEventMouseButton.new()
	e.position = p
	e.global_position = p
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	root.push_input(e,true)
	if end != Vector2.INF:
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = end
		motion.relative = end-p
		root.push_input(motion,true)
		e.position = end
		e.global_position = end
	e.pressed = false
	root.push_input(e,true)
	await frames()

func until_contact():
	if game.mode!="approach": return
	for _n in 1600:
		if game.mode!="approach": break
		# Accelerate only the approach for these menu fixtures.
		game.garage._clients._process(.06)
		await process_frame
	check(game.mode!="approach","counter reached")
	await frames()

func button(copy:String):
	await until_contact()
	await frames()
	for b in game.ui.body.get_children():
		if b is Button and copy in b.text and not b.disabled:
			await click(b.get_global_rect().get_center())
			return
	check(false,"could not find button "+copy)

func enter(station:String):
	var garage = game.garage
	var pos:Vector2 = garage.STATIONS[station]
	var offset:Vector2 = {"intake":Vector2.RIGHT,"pickup":Vector2.RIGHT,"sofa":Vector2.LEFT}.get(station,Vector2.DOWN)
	var target := pos+offset*1.55
	garage.body.position = Vector3(target.x,0.002,target.y)
	garage.body.rotation.y = atan2(offset.x,offset.y)
	garage.camera.rotation.x = -.25
	await frames()
	check(garage.station()==station,"arrived at "+station)
	await key(KEY_E)
	await until_contact()

func setup():
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(6)
	check(game.shop.save_path==path,"isolated save")
	await snap("title")
	await button("Start Tech" if tech else "Start Cozy")
	check(game.mode=="walk","start with pointer")
	await snap("garage")
	await key(KEY_ESCAPE)
	await snap("pause")
	await button("Continue")
	await enter("intake")
	await snap("intake")
	await button("Issue")
	await key(KEY_E)
	await button("Issue")
	check(game.tray_count()==2,"two orders")
	await enter("shelf")
	await button("Store drop")
	await snap("shelf")
	await button("Maya")
	check(game.d.carried==1,"collect Maya")
	await snap("workwall")

func run():
	await setup()
	await enter("phone")
	await snap("phone")
	await key(KEY_ESCAPE)
	await enter("sofa")
	await snap("lounge")
	await key(KEY_ESCAPE)
	await enter("bench")
	await snap("table")
	await repair("manual")
	await settle(1)
	check(game.d.cents==5575,"manual payment")
	await enter("phone")
	await button("Order for tomorrow")
	await enter("sofa")
	await button("Sleep until")
	check(game.d.powered and game.d.cents==3075,"morning upgrade")
	await enter("shelf")
	await button("Eli")
	await enter("bench")
	await repair("powered")
	await settle(2)
	check(game.d.cents==7450 and game.d.rep==45,"$74.50 and -5 reputation for overnight second ticket")
	await key(KEY_ESCAPE)
	game.cues.muted = true
	await frames(12)
	await button("Save and quit")

var tech:bool = "--tech" in OS.get_cmdline_user_args()

func point(id:String)->Vector2:
	var b = game.bench
	for builder in [b.model,b.table,b.racks]:
		for part in builder.targets:
			if part[1] != id:
				continue
			var pos:Vector2 = b.camera.unproject_position(part[0].to_global(part[2].get_center()))
			for delta in [Vector2.ZERO,Vector2.UP*7,Vector2.RIGHT*10,Vector2.DOWN*6,Vector2.LEFT*10,Vector2.UP*22]:
				if b.at(pos+delta)==id:
					return pos+delta
			print("occlusion ",id," at ",pos," hit ",b.at(pos))
	check(false,"cannot find "+id+" in "+b.view)
	return Vector2.ZERO

func repair(label:String):
	var b = game.bench
	var r:Dictionary = b.r
	await key(KEY_Z)
	await snap(label+"_face")
	await click(point("power"))
	check(r.stage=="loosen","diagnostic")
	await key(KEY_D)
	await snap("drawer")
	await click(point("driver"))
	await key(KEY_X)
	await snap("screws")
	for i in 4:
		for turn in (1 if game.d.powered else 2):
			var p := point("screw"+str(i))
			await click(p,p-Vector2(0,40) if tech else Vector2.INF)
	check(r.turns==[0,0,0,0],"all screws parked")
	await key(KEY_2)
	await click(point("rear"))
	check(r.stage=="inside","rear cover lifted")
	await key(KEY_T)
	await snap("tray")
	await key(KEY_X)
	await snap("device")
	await key(KEY_J)
	await snap("sheet")
	await key(KEY_3)
	check(b.tool=="pick","job sheet blocks tools")
	await key(KEY_ESCAPE)
	await key(KEY_Z)
	await key(KEY_C)
	var wheel := InputEventMouseButton.new()
	wheel.position = Vector2(640,360)
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	root.push_input(wheel,true)
	await key(KEY_ESCAPE)
	check(b.view=="device" and not b.rear and b.zoom==1.0,"front scope return")
	await key(KEY_X)
	await key(KEY_D)
	await key(KEY_C)
	await key(KEY_ESCAPE)
	check(b.view=="drawer" and b.rear,"drawer scope return")
	await key(KEY_X)
	await key(KEY_C)
	await key(KEY_3)
	await snap("scope")
	await click(point("plug"),point("socket") if tech else Vector2.INF)
	check(r.connected,"plug seated")
	await key(KEY_2)
	await click(point("lead"))
	check(r.routed,"lead stowed")
	await key(KEY_ESCAPE)
	check(b.view=="device" and b.tool=="pick","scope restores device and tool")
	await key(KEY_T)
	await key(KEY_SPACE)
	await click(point("cover"))
	check(r.stage=="tighten","cover refitted")
	await key(KEY_1)
	for i in 4:
		for turn in (1 if game.d.powered else 2):
			if tech and turn==0:
				await click(point("slot"+str(i)))
			await click(point("screw"+str(i)))
	await key(KEY_Z)
	await key(KEY_SPACE)
	for id in ["power","left","right","dpad","buttons","led"]:
		if tech and id in ["left","right","dpad","buttons"]:
			var p := point(id)
			for dir in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
				if id in ["left","right"]:
					await click(p,p+dir*38)
				else:
					await click(p+dir*36)
				if id=="right" and dir==Vector2.UP: await snap("telemetry")
			check(id in r.checks,id+" all channels pass")
		else:
			await click(point(id))
	check(r.tested and r.checks.size()==5,"all checks")
	await snap("verified")
	await key(KEY_J)
	await snap("sheet_verified")
	await key(KEY_J)
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	check(game.mode=="walk" and not game.save_error,"saved on return")

func settle(id:int):
	await enter("shelf")
	await button("Preview")
	await snap("preview")
	await button("Back")
	await button("Store and notify")
	game.shop.tick(31.)
	game.sync_world()
	await enter("shelf")
	await button(game.shop.job(id).name)
	await enter("pickup")
	check(game.garage._clients.at_counter(game.shop.job(id).name,true),"at pickup "+game.shop.job(id).name)
	await snap("claim")
	await button("Match")
	await snap("paid")
	await button("Back")
	check(game.shop.job(id).paid,"paid ticket %d" % id)
