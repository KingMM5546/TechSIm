extends "res://tests/build2.gd"
## A warm, uncapped sample on the target GPU. No deadline or platform pass
## threshold. Use --disable-vsync and run outside the editor without fixed fps.
var count_frames:=80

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
	print("FRAMES ",tag," median %.1f ms (%.1f fps) 95th %.1f ms"%[costs[40],1000./costs[40],costs[76]], " draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," textures MiB ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576)
	if capture:
		await RenderingServer.frame_post_draw
		var picture:=root.get_texture().get_image()
		picture.save_png("res://build/two/frames_"+tag+".png")

func run():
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
	await sample("driver")
	await key(KEY_G)
	await sample("dock")
	game.close_bench()
	await finish()
