extends "res://tests/build3.gd"
## A warm, uncapped sample on the target GPU. No deadline or platform pass
## threshold. Use --disable-vsync and run outside the editor without fixed fps.
var count_frames:=30 if "--quick" in OS.get_cmdline_user_args() else 100

func sample(tag:String):
	await frames(18)
	var costs:PackedFloat64Array=[]
	var previous:=Time.get_ticks_usec()
	for i in count_frames:
		await process_frame
		var now:=Time.get_ticks_usec()
		costs.append(float(now-previous)*.001)
		previous=now
	costs.sort()
	print("FRAMES ",tag," median %.1f ms (%.1f fps) 95th %.1f ms"%[costs[count_frames/2],1000./costs[count_frames/2],costs[floori(count_frames*.95)]], " draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," textures MiB ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576)
	if capture:
		await RenderingServer.frame_post_draw
		var picture:=root.get_texture().get_image()
		picture.save_png(folder+"frames_"+tag+".png")

func run():
	folder="res://build/three/"+"perf"+("_low/" if "--low" in OS.get_cmdline_user_args() else "/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if "--low" in OS.get_cmdline_user_args():root.msaa_3d=Viewport.MSAA_DISABLED
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	var start:=Time.get_ticks_msec()
	game=Scene.instantiate()
	root.add_child(game)
	await frames(4)
	expect(game.shop.save_path==SAVE,"fixture")
	print("WINDOW ",root.size," render scale ",root.scaling_3d_scale," msaa ",root.msaa_3d," init ms ",Time.get_ticks_msec()-start)
	await sample("title")
	game.start(false)
	game.garage.skip_morning()
	await sample("room")
	await interact("door")
	await skip(60.)
	var room=game.garage
	room._process(1.96)
	room.body.position=Vector3(-2.32,.002,-.25)
	room.body.rotation.y=PI/2.
	room.camera.rotation.x=-.085
	await sample("line")
	if "--compare" in OS.get_cmdline_user_args():
		root.msaa_3d=Viewport.MSAA_DISABLED
		await sample("line1x")
		root.scaling_3d_scale=.8
		await sample("line08")
		root.msaa_3d=Viewport.MSAA_2X
		await sample("line08aa")
		root.scaling_3d_scale=1.
	game.shop.accept_all()
	game.shop.take(1)
	game.sync_world()
	room.body.position=Vector3(-.1,.002,-1.51)
	room.body.rotation.y=0.
	room.camera.rotation.x=-.31
	await sample("benchwall")
	var before:=Time.get_ticks_msec()
	game.open_bench()
	await frames(3)
	print("Bench to visible ms ",Time.get_ticks_msec()-before)
	expect(game.mode=="lesson","fresh orientation")
	await button("Open Tests")
	await Meter.settle(self)
	await Meter.press(self,"connect")
	await Meter.press(self,"response")
	await sample("dock")
	await key(KEY_G)
	await Meter.settle(self)
	await frames(10)
	await sample("driver")
	await leave_bench()
	await finish()
