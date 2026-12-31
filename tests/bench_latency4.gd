extends "res://tests/frame4.gd"
## Uncapped viewport E input, first draw, and three-frame settle for a live repair.
## Same Engineering route as frame4. Position and visitor travel are accelerated.
## Engine wall times only. GPU presentation and physical input latency are excluded.
## --models adds a live ticket swap. --capture saves a PNG after each sample.

var phase := ""
var last_tick := 0
var peaks := {}
var gaps := []
var tick := 0

func track():
	var now := Time.get_ticks_usec()
	var dt := .001 * (now - last_tick)
	if phase and dt > peaks.get(phase, 0.):
		peaks[phase] = snappedf(dt, .1)
	last_tick = now

func snap(label:String):
	await super.snap(label)
	# PNG encoding happens synchronously after frame_post_draw.
	# Exclude that fixture work from the next phase's interval.
	last_tick = Time.get_ticks_usec()

func node_tick(node:Node):
	var now := Time.get_ticks_usec()
	var dt := .001 * (now - tick)
	if dt >= 10.:
		gaps.append([str(node.name), snappedf(dt, .1)])
	tick = now

func enter_bench(tag:String, first:bool):
	if errors: return
	phase = tag + "-approach"
	var room = game.garage
	var pt:Vector2 = room.STATIONS.bench
	room.body.position = Vector3(pt.x, .002, pt.y + 1.4)
	room.body.rotation.y = 0.
	room.camera.rotation.x = -.20
	await frames(14)
	context = tag
	expect(game.mode == "walk" and room.station() == "bench", "bench in range")
	if errors: return
	var event := InputEventKey.new()
	event.keycode = KEY_E
	event.physical_keycode = KEY_E
	event.pressed = true
	event.echo = true
	root.push_input(event, true)
	expect(game.mode == "walk" and not is_instance_valid(game.bench), "held key ignored")
	event.echo = false
	var id:int = game.d.carried
	var ticket:Dictionary = game.shop.job(id)
	var before:Dictionary = ticket.repair.duplicate(true)
	var money:int = game.d.cents
	phase = tag
	gaps.clear()
	node_added.connect(node_tick)
	tick = Time.get_ticks_usec()
	var start := tick
	root.push_input(event, true)
	var setup := Time.get_ticks_usec()
	node_added.disconnect(node_tick)
	expect(game.mode == ("lesson" if first else "bench"), "E changed mode")
	event.pressed = false
	root.push_input(event, true)
	if errors: return
	await RenderingServer.frame_pre_draw
	var pre := Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	var post := Time.get_ticks_usec()
	var elapsed := []
	var last := start
	for i in 3:
		await process_frame
		var now := Time.get_ticks_usec()
		elapsed.append(snappedf(.001 * (now - last), .1))
		last = now
	print("ENTRY ",tag," ",ticket.kind," E to state %.1f pre-draw %.1f post-draw %.1f settle3 %.1f ms"%[.001*(setup-start),.001*(pre-start),.001*(post-start),.001*(last-start)]," frames ms ",elapsed," node gaps ms ",gaps)
	expect(game.d.carried == id and game.d.cents == money and game.bench.r == before, "ticket, money and repair unchanged")
	expect(root.get_camera_3d() == game.bench.camera and not room.is_inside_tree(), "repair camera active")
	phase = tag + "-in-use"
	await frames(10)
	print("RENDER ",tag," draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " primitives ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " texture bytes ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
	phase = ""
	if capture: await snap(tag)
	if first:
		phase = "tester"
		await button("Open Tests")
		await Meter.settle(self)
		expect(game.mode == "bench" and game.bench.dock_open, "first lesson leads to live instruments")
	phase = tag + "-exit"
	await leave_bench()
	await frames(8)
	expect(game.d.carried == id and game.d.cents == money and not is_instance_valid(game.bench), "same ticket after exit")

func other_model():
	phase = "switch"
	var primary:Dictionary = game.shop.job(1).repair.duplicate(true)
	await interact("shelf")
	await button("Store in bay 01")
	await skip(55.)
	await interact("intake")
	await button("Review everyone")
	await button("Take all")
	await interact("shelf")
	await button("Store the whole")
	await button("02")
	expect(game.d.carried == 2 and game.shop.job(2).kind != game.shop.job(1).kind, "switched model")
	if errors: return
	await enter_bench("other", false)
	await enter_bench("other-repeat", false)
	expect(game.shop.job(1).repair == primary, "original repair intact")

func run():
	tech = true
	if DisplayServer.get_name() == "headless":
		printerr("FAIL this fixture needs a graphics display")
		quit(2)
		return
	folder = "res://build/four/warm/" + str(OS.get_process_id()) + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game = Scene.instantiate()
	root.add_child(game)
	await frames(7)
	expect(game.shop.save_path == SAVE, "private profile")
	Engine.max_fps = 0
	print("DISPLAY ",root.size," adapter ",RenderingServer.get_video_adapter_name()," MSAA ",root.msaa_3d," render scale ",root.scaling_3d_scale," fixture ",folder)
	process_frame.connect(track)
	phase = "title"
	last_tick = Time.get_ticks_usec()
	await sample("title")
	phase = "play"
	await button("Play")
	phase = "start"
	await button("Start Engineering")
	phase = "skip"
	await key(KEY_ESCAPE)
	expect(game.mode == "walk" and game.garage.station() == "door", "door")
	phase = "indoor"
	await sample("indoor")
	phase = "door"
	await interact("door")
	phase = "door-animation"
	await skip(8.)
	var rm = game.garage
	rm.body.position = Vector3(-2.32,.002,-.25)
	rm.body.rotation.y = PI/2.
	rm.camera.rotation.x = -.085
	phase = "street"
	await sample("street")
	phase = "intake"
	await interact("intake")
	await button("Accept repair")
	await interact("shelf")
	await button("01")
	expect(game.d.carried == 1, "picked real job")
	await enter_bench("first", true)
	await enter_bench("repeat", false)
	await enter_bench("repeat2", false)
	if errors: return
	if "--models" in OS.get_cmdline_user_args():
		await other_model()
		if errors: return
	process_frame.disconnect(track)
	print("PEAK process-frame intervals ms ",peaks)
	await finish()
