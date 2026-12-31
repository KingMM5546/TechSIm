extends SceneTree
## Drives the shipping scene. Only station placement, elapsed time and walk-up
## duration are compressed. All UI and repairs use viewport input events.
const Scene=preload("res://main.tscn")
const LiveInstruments4=preload("res://tests/live4_driver.gd")
const Fault4=preload("res://bench/diagnosis.gd")
const Fit=preload("res://bench/service.gd")
const Catalog=preload("res://shop/catalog.gd")
const New=preload("res://shop/new_devices.gd")
const Bindings=preload("res://ui/bindings.gd")
const Journal=preload("res://shop/journal.gd")
const Fasteners=preload("res://bench/fasteners.gd")
const SAVE:="user://build2_test.save"
var game
var tech:bool=OS.get_cmdline_user_args().has("--tech")
var capture:bool=OS.get_cmdline_user_args().has("--capture")
var long_week:bool=OS.get_cmdline_user_args().has("--week")
var smoke:bool=OS.get_cmdline_user_args().has("--smoke")
var folder:="res://build/two/"+("tech" if tech else "cozy")+"/"
var errors:=0
var count:=0
var buttons_seen:=0
var context:="start"
var test_end:=false
var tall:=[]
var active_cursor:=Vector2.ZERO

func _initialize():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	call_deferred("run")

func expect(pass_test:bool,detail:String):
	count+=1
	if not pass_test:
		errors+=1
		if errors>1: return
		printerr("FAIL ",context," ",detail)
		if is_instance_valid(game):
			print("mode ",game.mode," save error ",game.save_error, " last toast ",game.ui.result.text)
			if is_instance_valid(game.bench):
				print(game.bench.r, " ",game.bench.hud())
		quit(1)

func frames(n:=2):
	for i in n: await process_frame

func mouse(p:Vector2,down:bool,idx:=MOUSE_BUTTON_LEFT):
	var e:=InputEventMouseButton.new()
	e.position=p
	e.global_position=p
	e.button_index=idx
	e.pressed=down
	root.push_input(e,true)
	active_cursor=p

func motion(p:Vector2,mask:=0):
	var e:=InputEventMouseMotion.new()
	e.position=p
	e.global_position=p
	e.relative=p-active_cursor
	e.screen_relative=e.relative
	e.button_mask=mask
	root.push_input(e,true)
	active_cursor=p

func click(p:Vector2,end:=Vector2.INF):
	if errors: return
	motion(p)
	mouse(p,true)
	if end.is_finite(): motion(end,MOUSE_BUTTON_MASK_LEFT)
	mouse(active_cursor,false)
	await frames()

func key(k:int):
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=true
	root.push_input(ev,true)
	ev.pressed=false
	root.push_input(ev,true)
	await frames()

func snap(label:String):
	if errors: return
	context=label
	await frames(3)
	var ui=game.ui
	if game.mode=="slip" and capture:
		await frames(18)
	if is_instance_valid(ui.modal) and is_instance_valid(ui.board) and ui.board.is_inside_tree():
		var viewport:=Rect2(-.51,-.51,1281.02,721.02)
		expect(viewport.encloses(ui.board.get_global_rect()),label+" bounds "+str(ui.board.get_global_rect()))
		for b in ui.modal.find_children("*","Button",true,false):
			if b.visible and b.is_visible_in_tree():
				buttons_seen+=1
				var face:Font=b.get_theme_font("font")
				var size:int=b.get_theme_font_size("font_size")
				var need:float=face.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
				if b.icon: need+=b.get_theme_constant("icon_max_width")+b.get_theme_constant("h_separation")
				expect(need<=b.size.x-7.,"button overflow "+b.text+" "+str(need)+"/"+str(b.size.x))
		if is_instance_valid(ui.scroll) and ui.scroll.is_visible_in_tree():
			if ui.scroll.get_v_scroll_bar().visible:
				tall.append(label)
	if game.started:
		expect(game.save_error.is_empty() and Journal.valid(game.d),"valid save")
	if capture:
		await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		expect(shot.save_png(folder+label+".png")==OK,"wrote "+label)
	print("Checked ",label," ",game.mode)

func button(label:String):
	if errors: return
	if game.mode=="title" and label in ["Start Cozy","Start Engineering","Practice"]:
		await button("Play")
		if errors:return
	if game.mode=="title" and label=="Settings":label="Options"
	await frames(2)
	var possible:=[]
	for b in game.ui.modal.find_children("*","Button",true,false):
		if not b.is_visible_in_tree() or b.disabled: continue
		possible.append(b.text)
		if not b.text.strip_edges().begins_with(label): continue
		context="click "+label
		if is_instance_valid(game.ui.scroll) and game.ui.scroll.is_ancestor_of(b):
			game.ui.scroll.ensure_control_visible(b)
			await frames()
		await click(b.get_global_rect().get_center())
		return
	expect(false,"button '"+label+"' unavailable from "+str(possible))

func interact(k:String):
	if errors: return
	context="reach "+k
	var garage=game.garage
	expect(game.mode=="walk","expected free movement, saw "+game.mode)
	var pt:Vector2=garage.STATIONS[k]
	var offset:Vector2=Vector2.RIGHT if k in ["intake","pickup","rent","delivery"] else (Vector2.LEFT if k in ["sofa","door"] else Vector2.DOWN)
	var target:=pt+offset*(1.70 if k=="door" else 1.4)
	garage.body.position=Vector3(target.x,.002,target.y)
	garage.body.rotation.y=atan2(offset.x,offset.y)
	garage.camera.rotation.x=-.20
	await frames(2)
	expect(garage.station()==k,"station selected "+garage.station())
	await key(KEY_E)
	for i in 180:
		if game.mode!="approach": break
		for _j in 2: garage._clients._process(.065)
		await process_frame
	expect(game.mode!="approach","visitor arrived")
	await frames(2)

func skip(seconds:float):
	game.shop.tick(seconds)
	game.garage._process(2.)
	game.garage._clients.advance_clock(seconds)
	for i in 60: game.garage._clients._process(.08)
	game.receive_events()
	await frames()

func check_data():
	expect(not game.save_error and Journal.valid(game.d),"in-memory data valid")
	var mirror=game.Shop.new()
	mirror.save_path=SAVE
	expect(mirror.load_game()=="","resumed")
	expect(mirror.data.jobs==game.d.jobs and mirror.data.cents==game.d.cents,"resumed tickets and cash")

# Regression scenarios with specified second/third customers use the archived
# schedule inside the test harness. All other runs exercise the live calendar.
func historic_schedule():
	var account:Dictionary=game.d
	expect(game.fixture and account.phase=="open" and not account.queue,"fixture appointment setup")
	if errors:return
	account.cursor-=game.Dispatch.count(account.visits)
	account.visits=game.Dispatch.from_door(account)
	account.cursor+=game.Dispatch.count(account.visits)
	game.sync_world()
	game.persist()
	expect(Journal.valid(account),"validated historical appointment list")

func intro():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE,"isolated fixture")
	await snap("00_title")
	await button("Start Engineering" if tech else "Start Cozy")
	expect(game.mode=="intro","first cup")
	game.garage._process(1.15)
	await snap("01_morning")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and game.d.phase=="morning","skipped to closed garage")
	await snap("02_walk")
	expect(game.garage.station()=="door","ready at couch wall switch")
	await key(KEY_TAB)
	await snap("03_planner")
	await button("Home bill")
	await snap("04_bill")
	await key(KEY_ESCAPE)
	await button("Repairs")
	await snap("05_book")
	await button("Next")
	await snap("05_book2")
	await key(KEY_ESCAPE)
	await button("Pin a destination")
	await snap("06_map")
	await button("Garage switch")
	expect(game.ui.pinned=="door","pin switch")
	await key(KEY_ESCAPE)
	await snap("07_pause")
	await button("Options")
	await snap("08_settings")
	await button("Next")
	await button("Controls")
	await button("Off")
	expect(game.reduced and game.cues.track==1,"radio and motion")
	await button("Change keys")
	await snap("09_keys")
	await button("Views")
	await button("Tests")
	await key(KEY_P)
	await button("Apply")
	expect(game.key(KEY_G)=="P","custom binding saved")
	await button("Change keys")
	await button("Defaults")
	await button("Apply")
	expect(game.key(KEY_G)=="G","default binding restored")
	await button("On")
	await key(KEY_M)
	expect(game.cues.muted,"muted")
	await key(KEY_M)
	await key(KEY_ESCAPE)
	await button("Back to the garage")
	expect(game.garage.station()=="door","couch wall switch in reach without a walk")
	await key(KEY_E)
	expect(game.d.phase=="open","switch opened")
	game.garage._process(2.)
	await skip(4.)
	await snap("10_arrival")
	expect(game.cues.played.get("bell",0)>=1 and game.cues.voices.bell[0].stream.resource_path.ends_with("arrival.wav"),"approved chrome bell")
	await interact("door")
	await snap("11_early_close")
	await button("Meet the next")
	expect(game.mode=="walk" and game.ui.pinned=="intake","shortcut points to counter")
	expect(not game.cues.played.has(game.Lines.path("Maya",game.speech_id("Maya",0))),"no offscreen greeting")
	await interact("intake")
	await snap("12_intake")
	expect(game.cues.played.get(game.Lines.path("Maya",game.speech_id("Maya",0)),0)==1,"Maya greeted once")
	await button("Accept repair")
	expect(game.d.jobs.size()==1,"accepted first job")
	await skip(50.)
	await interact("intake")
	await button("Review everyone")
	await snap("13_batch")
	await button("Take all")
	expect(game.shop.tray_count()==5,"took all waiting")
	check_data()
	await interact("shelf")
	await snap("14_tray")
	await button("Store the whole")
	await snap("15_shelf")
	await button("01")
	expect(game.d.carried==1,"took controller")
	await interact("bench")
	await snap("16_bench")
	expect(not game.bench.powered and game.bench.has_tester(),"input dock and hand driver")
	if game.mode=="lesson":
		await button("Open Tests")
		await key(KEY_G)
	await key(KEY_J)
	await snap("17_ticket")
	await key(KEY_J)
	var before_guide:bool=game.bench.lesson.showing(game.bench)
	await click(Vector2(1177,658))
	expect(before_guide!=game.bench.lesson.showing(game.bench),"target guide toggled on the bench")
	await key(KEY_F1)
	await snap("18_help")
	await button("Tools and")
	await snap("19_caddy")
	await button("Return to bench")
	expect(game.mode=="bench","back to bench")

func run():
	await intro()
	if not smoke:
		await do_pad()
		await first_sale()
		await shop_and_sleep()
		await gear("41_mouse")
		await loan()
		await arrival()
		if long_week and not errors: await sunday()
	if errors: return
	await finish()

func finish():
	if errors: return
	game.persist()
	check_data()
	print("Scrolling sheets ",tall)
	print("PASS integrated ",("Tech" if tech else "Cozy")," ",count," checks incl ",buttons_seen," visible buttons")
	game.cues.shutdown()
	# --fixed-fps advances the game clock faster than the audio worker.
	# Let the mixer actually flush its final two buffers before teardown.
	var until:=Time.get_ticks_msec()+200
	while Time.get_ticks_msec()<until:
		OS.delay_msec(8)
		await process_frame
	game.free()
	await frames(3)
	quit()

func target(id:String) -> Vector2:
	var b=game.bench
	var point:Vector2=b.target_at(id)
	if not point.is_finite():
		for builder in [b.model,b.table,b.racks]:
			for part in builder.targets:
				if part[1]!=id: continue
				var pos:Vector2=b.camera.unproject_position(part[0].to_global(part[2].get_center()))
				for delta in [Vector2.ZERO,Vector2.UP*8,Vector2.RIGHT*8,Vector2.DOWN*7,Vector2.LEFT*8,Vector2.RIGHT*20]:
					if b.at(pos+delta)==id: point=pos+delta
	expect(point.is_finite(),"real, clickable "+id)
	expect(game.ui.paper.over(point)=="","unoccluded "+id+" "+str(point))
	return point

func turn(id:String,wrong:=false):
	var b=game.bench
	var start:=target(id)
	if errors: return
	if b.powered:
		await click(start)
		return
	var sign_dir:=-1. if Fasteners.loosens(b.r,id) else 1.
	if wrong: sign_dir*=-1.
	motion(start)
	mouse(start,true)
	for i in 35:
		motion(start+Vector2.from_angle(i*TAU*sign_dir/33.)*27.,MOUSE_BUTTON_MASK_LEFT)
	mouse(active_cursor,false)
	await frames()

func tester(id:String):
	context="using "+id
	var dock=game.dock
	dock._process(.31)
	await frames(1)
	var targets:Dictionary=dock.targets()
	expect(targets.has(id),"visible control "+id+" "+str(targets.keys()))
	if errors: return
	var p:Vector2=dock.position+targets[id].get_center()
	if tech and id in ["left","right","dpad","buttons"]:
		var center:Vector2=dock.position+dock.tester.center(id)
		for i in 4:
			var edge:=center+Vector2.from_angle(i*PI*.5)*22.
			if id in ["left","right"]: await click(center,edge)
			else: await click(edge)
	else:
		await click(p)
	if id in ["power","load","signal","led","left","right","dpad","buttons"]:
		dock._process(1.99)
		await frames(2)
	expect(game.save_error.is_empty(),"state written")

func do_pad():
	var b=game.bench
	var r:Dictionary=b.r
	await tester("tab")
	await snap("20_tests")
	await LiveInstruments4.press(self,"connect")
	await LiveInstruments4.test(self,"supply")
	await LiveInstruments4.test(self,"visual")
	await LiveInstruments4.diagnose(self,0)
	await frames(3)
	if game.mode=="lesson":await button("Back to the repair")
	expect(r.stage=="loosen" and not b.dock_open,"confirmed no power")
	await key(KEY_D)
	b.racks.advance(1.)
	await snap("21_tools")
	await click(target("driver"))
	expect(b.tool=="driver","physical selection")
	await key(KEY_X)
	await turn("screw0",true)
	expect(r.turns[0]==2,"wrong direction rejected")
	await snap("22_wrong")
	for i in 4: await turn("screw"+str(i))
	expect(r.turns==[0,0,0,0],"circular gestures")
	check_data()
	await key(KEY_2)
	expect(preload("res://tests/seam4_input.gd").trace(game.bench),"continuous seam")
	await process_frame
	expect(r.stage=="inside","case opened")
	await snap("23_inside")
	await key(KEY_C)
	await key(KEY_3)
	await snap("24_magnified")
	await click(target("plug"),target("socket") if tech else Vector2.INF)
	expect(r.connected,"battery connected")
	await key(KEY_2)
	await click(target("lead"))
	expect(r.routed,"routed")
	await key(KEY_ESCAPE)
	await key(KEY_T)
	await key(KEY_SPACE)
	await click(target("cover"))
	await key(KEY_X)
	await key(KEY_1)
	expect(r.stage=="tighten","ready to close")
	await click(target("slot2"))
	await turn("screw0")
	expect(r.turns[0]==0 and game.ui.result.text=="Incorrect screw.","wrong pitch refused")
	await snap("25_wrong_type")
	await click(target("slot1"))
	await turn("screw0")
	expect(r.turns[0]==2 and Fasteners.owner(r,0)==1,"compatible screw from different slot")
	check_data()
	for i in [1,2,3]:
		if tech: await click(target("slot"+str(Fasteners.owner(r,i))))
		await turn("screw"+str(i))
	expect(r.stage=="test","fully installed")
	await key(KEY_G)
	await LiveInstruments4.press(self,"connect")
	await snap("26_power")
	for id in Fault4.requirements(r):
		await LiveInstruments4.test(self,id)
	expect(b.complete(),"all five checks passed")
	check_data()
	await snap("27_pass")
	await tester("done")
	await key(KEY_J)
	await snap("28_complete")
	await key(KEY_J)
	await leave_bench()

func leave_bench():
	for i in 5:
		if game.mode!="bench": break
		await key(KEY_ESCAPE)
	expect(game.mode=="walk","back in the garage")
	check_data()

func first_sale():
	await interact("shelf")
	await button("Preview Shop Slip")
	await snap("29_preview")
	await key(KEY_ESCAPE)
	await button("Store and notify")
	await skip(20.)
	await interact("pickup")
	await snap("30_need")
	await key(KEY_ESCAPE)
	await interact("shelf")
	await button("01")
	await interact("pickup")
	await snap("31_match")
	await button("Return device")
	expect(game.d.cents==5575,"earned $43.75")
	await snap("32_paid")
	expect(game.cues.played.get(game.Lines.path("Maya",game.speech_id("Maya",1,game.d.last.serial)),0)==1,"no repeated greeting at pickup")
	expect(game.cues.played.get(game.Lines.path("Maya",game.d.last.voice),0)==1,"Maya thanked us")
	await button("Done")
	check_data()

func shop_and_sleep():
	await interact("phone")
	await snap("33_parts")
	expect(game.cues.played.get(game.Lines.path("Kit",game.speech_id("Kit",0)),0)==1,"Kit answers phone")
	await button("Tools")
	await button("Electric")
	await snap("34_driver")
	await button("Add to cart")
	await button("Testers")
	await button("Signal")
	await button("Add to cart")
	await button("Review cart")
	await snap("35_checkout")
	expect(game.d.cents==5575 and not game.d.powered,"no purchase on browse")
	await button("Buy for")
	expect(game.d.cents==1875 and not game.d.powered and not game.d.gear.has("driver"),"order only")
	expect(game.cues.played.get("driver_order",0)==1,"single purchase sound")
	await interact("door")
	await snap("36_closing")
	await button("Lower the garage door")
	game.garage._process(2.1)
	game._process(2.1)
	await snap("37_end")
	await button("Start Tuesday")
	await key(KEY_ESCAPE)
	expect(game.d.day==2 and not game.d.gear.has("driver") and game.shop.closed(),"morning requires collection")
	game.garage._process(9.)
	expect(game.garage.delivery_ready(),"parcel arrived")
	await interact("delivery")
	await snap("38_delivery")
	await button("Collect the order")
	expect(game.d.gear.has("driver") and not game.d.powered,"arrived manual equipped")
	await snap("39_equip")
	for id in [1,2]: expect(game.cues.played.get(game.Lines.path("Kit",game.speech_id("Kit",id)),0)==1,"Kit delivery voice "+str(id))
	await button("Equip the electric")
	expect(game.d.powered,"driver choice")
	await interact("door")
	await skip(30.)
	expect(game.d.visits.size()==1,"one bay open")
	await interact("shelf")
	await button("02")
	await interact("bench")
	expect(game.bench.powered,"powered persisted")
	await snap("40_mouse")

func gear(label:String):
	var b=game.bench
	var state:Dictionary=b.r
	var kind:String=state.kind
	context=kind+" diagnostic"
	await key(KEY_G)
	await LiveInstruments4.press(self,"connect")
	if state.casefile.variant==0:
		await LiveInstruments4.test(self,"supply")
		await LiveInstruments4.test(self,"response")
	else:
		for id in Fault4.PROBES:
			await LiveInstruments4.test(self,id)
			if Fault4.ready(state):break
	await LiveInstruments4.diagnose(self,state.casefile.variant)
	await frames(3)
	if game.mode=="lesson":await button("Back to the repair")
	expect(state.stage=="isolate","observed fault")
	await LiveInstruments4.press(self,"isolate")
	if game.mode=="lesson":await button("Back to the repair")
	expect(state.stage=="loosen","tester unplugged")
	await key(KEY_1)
	for i in 4:
		var id:="screw"+str(i)
		await turn(id)
	expect(state.turns==[0,0,0,0],"electric turns")
	await key(KEY_2)
	expect(preload("res://tests/seam4_input.gd").trace(game.bench),"continuous seam")
	await process_frame
	expect(state.stage=="inside","open "+kind)
	await snap(label+"_open")
	await key(KEY_SPACE)
	for entry in Fit.STEPS[kind]:
		var id:String=entry[0]
		var tool:String=entry[1]
		if b.tool!=tool:
			if tool in Catalog.ITEMS:
				await key(KEY_B)
				await snap(label+"_supply")
				await button(Catalog.TITLE[tool])
			else: await key(game.TOOL_KEYS[tool])
		expect(b.tool==tool,"equipped "+tool)
		var here:=target(id)
		var index:int=state.step
		if Fasteners.is_thread(id): await turn(id)
		elif tech and Fit.drag_target(kind,id):
			await click(here,target(Fit.drag_target(kind,id)))
		elif tech and tool=="swab":
			expect(preload("res://tests/swab4_input.gd").trace(b),"Swab stroke over "+id)
			await frames()
		else: await click(here)
		expect(state.step==index+1,"performed "+id)
		check_data()
	if b.tool!="hand": await key(KEY_SPACE)
	await click(target("cover"))
	expect(state.stage=="tighten","reassembly")
	await key(KEY_1)
	for i in 4:
		if tech: await click(target("slot"+str(i)))
		await turn("screw"+str(i))
	await key(KEY_G)
	await LiveInstruments4.press(self,"connect")
	await LiveInstruments4.press(self,"isolate")
	for id in Fault4.requirements(state):await LiveInstruments4.test(self,id)
	expect(b.complete(),"stock, fixture, seal and signals verified")
	await snap(label+"_passed")
	await tester("done")
	await leave_bench()
	await interact("shelf")
	await button("Store and notify")
	check_data()

func loan():
	await interact("shelf")
	await button("05")
	await interact("bench")
	expect(not game.bench.has_tester(),"thermal tester absent")
	await key(KEY_G)
	await snap("42_need_tester")
	expect(game.bench.next_check()=="missing" and not game.bench.tester_connected,"locked until collected")
	await leave_bench()
	await interact("phone")
	await button("Borrow for")
	await snap("43_loans")
	await button("#05")
	await button("Borrow for")
	expect(not game.shop.equipment(5).has("thermal"),"not acquired yet")
	game.garage._process(9.)
	await interact("delivery")
	await button("Collect the order")
	await interact("bench")
	expect(game.bench.has_tester(),"borrowed thermal meter")
	await gear("44_console")
	await snap("45_claim_plan")

func arrival():
	await interact("intake")
	await button("Accept repair")
	await interact("door")
	await button("Lower the garage")
	game.garage._process(2.2)
	game._process(2.2)
	await button("Start Wednesday")
	await key(KEY_ESCAPE)
	await interact("door")
	await skip(45.)
	expect(game.d.pickups.size()==2,"two next-day returns")
	await snap("46_next_day")
	var j:Dictionary=game.shop.job(game.d.pickups.front().id)
	await interact("shelf")
	await button("%02d"%j.id)
	await interact("pickup")
	await button("Return device")
	await snap("47_second_sale")
	await button("Done")
	expect(game.d.last.kind in ["console","mouse"],"device paid")
	check_data()

func return_front():
	var j:Dictionary=game.shop.job(game.d.pickups.front().id)
	var before:int=game.d.cents
	var slip:Dictionary=game.shop.receipt(j.id)
	await interact("shelf")
	await button("%02d"%j.id)
	await interact("pickup")
	await button("Return device")
	expect(game.d.last.serial==j.serial and game.d.cents==before+slip.total,"correct payout "+str(slip.total))
	await button("Done")
	check_data()

func settle_arrivals():
	await skip(125.)
	var n:=0
	while game.d.queue and not errors and n<6:
		await interact("intake")
		await button("Pass on this")
		n+=1
	expect(not game.d.queue and not game.d.visits,"all scheduled visits seen")

func end_day():
	var day:int=game.d.day
	await interact("door")
	await button("Lower the garage")
	game.garage._process(2.2)
	game._process(2.2)
	if day==7: await snap("55_settled")
	await button("Start "+game.Route.weekday(day+1))
	await key(KEY_ESCAPE)
	expect(game.d.day==day+1 and game.d.phase=="morning","advanced to "+str(day+1))
	await interact("door")
	expect(game.d.phase=="open","raised switch")
	await frames()

func sunday():
	if errors: return
	await return_front()
	expect(game.d.cents==11900,"three paid repairs and one loan")
	# Advance by using the actual switch and going through every scheduled
	# visitor. Deliberately leave two tickets for the final Sunday.
	for day in [3,4,5,6]:
		if errors: return
		await settle_arrivals()
		await end_day()
		check_data()
	await settle_arrivals()
	await interact("door")
	await snap("48_blocked")
	expect(game.d.phase=="open" and game.shop.rent_due(),"door checks rent")
	await key(KEY_ESCAPE)
	await interact("rent")
	await snap("49_short")
	await button("Discuss ending")
	await snap("49_choice")
	await button("Stay and keep")
	expect(game.mode=="walk","lease preserved")
	for bay in [4,3]:
		await interact("shelf")
		await button("%02d"%bay)
		await interact("bench")
		await gear("50_keyboard" if bay==4 else "51_radio")
		await skip(20.)
		expect(game.d.pickups.size()==1,"Sunday same-day collection")
		await return_front()
		if errors: return
	await interact("rent")
	await snap("52_rent")
	await button("Pay Rosa")
	expect(game.d.paid_through==7 and game.d.cents==2775 and game.d.books.bills==18000,"paid once with correct change")
	for k in 3:
		expect(game.cues.played.get(game.Lines.path("Rosa",k),0)==1,"Rosa line "+str(k))
	await snap("53_receipt")
	await button("Thanks, Rosa")
	await key(KEY_TAB)
	await button("Home bill")
	await snap("54_week")
	await key(KEY_TAB)
	await end_day()
	await snap("56_week_two")
	expect(game.d.day==8 and game.d.last_week.paid==5 and game.d.last_week.balance==2775 and game.d.week_start==game.d.books,"Monday book carried forward")
	check_data()
