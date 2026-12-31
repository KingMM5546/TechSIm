extends "res://tests/build3.gd"
## Uncapped, wall-clock sample at the given window size. No fixed FPS.
## Uses a fresh rehearsal profile in the editor or guarded external driver.
var stamp:int
var results:={}
var measured:int=90

func stamp_now():
	stamp=Time.get_ticks_usec()

func reached(location:String):
	var ms:float=float(Time.get_ticks_usec()-stamp)*.001
	print("TRANSITION ",location," first visible including settling input frames %.1f ms"%ms)

func sample(tag:String,move:=false):
	if errors:return
	await frames(14)
	var costs:=PackedFloat64Array()
	var last:=Time.get_ticks_usec()
	for i in measured:
		if move:motion(Vector2(417.,340.)+Vector2.from_angle(TAU*i/measured)*135.)
		await process_frame
		var now:=Time.get_ticks_usec()
		costs.append(float(now-last)*.001)
		last=now
	costs.sort()
	var mid:=costs[floori(measured*.5)]
	var high:=costs[floori(measured*.95)]
	var draws:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var polys:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var mem:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	print("FRAMES ",tag," median %.1f ms (%.1f fps) 95th %.1f ms"%[mid,1000./mid,high]," draws ",draws," primitives ",polys," textures MiB ",int(mem/1048576.))
	results[tag]=[mid,high]
	if capture:await snap("fps-"+tag)

func run():
	tech=true
	if DisplayServer.get_name()=="headless" or Engine.get_frames_per_second()<0:
		printerr("FAIL run this fixture with a graphics display")
		quit(2)
		return
	folder="res://build/four/runtime"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(7)
	expect(game.shop.save_path==SAVE,"private profile")
	Engine.max_fps=0
	print("DISPLAY ",root.size," adapter ",RenderingServer.get_video_adapter_name()," MSAA ",root.msaa_3d," render scale ",root.scaling_3d_scale," samples=",measured)
	await sample("title")
	await button("Play")
	await button("Start Engineering")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and game.garage.station()=="door","door")
	await sample("indoor")
	await interact("door")
	await skip(8.)
	var rm=game.garage
	rm.body.position=Vector3(-2.32,.002,-.25)
	rm.body.rotation.y=PI/2.
	rm.camera.rotation.x=-.085
	await sample("street")
	if "--compare" in OS.get_cmdline_user_args():
		root.msaa_3d=Viewport.MSAA_DISABLED
		await sample("street1x")
		root.scaling_3d_scale=.8
		await sample("street08")
		root.msaa_3d=Viewport.MSAA_2X
		await sample("street08aa")
		root.scaling_3d_scale=1.
	await interact("intake")
	await button("Accept repair")
	await interact("shelf")
	await button("01")
	expect(game.d.carried==1,"picked real job")
	if errors:return
	stamp_now()
	game.open_bench()
	await frames(3)
	reached("bench")
	expect(game.mode=="lesson","first use")
	await button("Open Tests")
	await Meter.settle(self)
	await Meter.press(self,"connect")
	await Meter.press(self,"response")
	expect(game.dock.instruments.operating(),"active input test")
	await sample("joysticks",true)
	await Meter.measure(self,"response")
	await Meter.press(self,"record")
	await Meter.test(self,"supply")
	await Meter.test(self,"visual")
	await Meter.diagnose(self,0)
	await frames(4)
	await button("Back to the repair")
	if errors:return
	expect(game.mode=="bench" and game.bench.r.stage=="loosen","real diagnosis")
	await key(KEY_1)
	await sample("driver",true)
	stamp_now()
	await key(KEY_B)
	reached("tool caddy")
	expect(game.mode=="caddy","tool caddy")
	await sample("caddy")
	await key(KEY_ESCAPE)
	for i in 4:await turn("screw"+str(i))
	await key(KEY_2)
	var b=game.bench
	var path:PackedVector2Array=b.seam_path(false,measured)
	expect(not path.is_empty(),"visible rim")
	if errors:return
	var costs:=PackedFloat64Array()
	motion(path[0])
	mouse(path[0],true)
	var now:=Time.get_ticks_usec()
	for i in range(1,path.size()):
		motion(path[i],MOUSE_BUTTON_MASK_LEFT)
		await process_frame
		var n:=Time.get_ticks_usec()
		costs.append(.001*float(n-now))
		now=n
		if b.r.stage=="inside":break
	mouse(active_cursor,false)
	expect(b.r.stage=="inside" and costs.size()>=30,"actual rim release")
	costs.sort()
	print("FRAMES moving-pick median %.1f ms (%.1f fps) 95th %.1f ms"%[costs[floori(costs.size()*.5)],1000./costs[floori(costs.size()*.5)],costs[floori(costs.size()*.95)]])
	await key(KEY_V)
	expect(b.parts,"entered Parts")
	await sample("board",true)
	await key(KEY_V)
	await key(KEY_ESCAPE)
	await frames(4)
	if errors:return
	print("PASS uncapped sample ",results.size()," scenes and live seam")
	await finish()

