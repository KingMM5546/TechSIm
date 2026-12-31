extends "res://tests/build2.gd"
## Actual cover, screws, instruments, radio, lessons, returns, shop and rent.
## These fixtures compress walks, queue waits, and the final weekdays only.
const Meter=preload("res://tests/live4_driver.gd")
const Jig=preload("res://tests/teardown_helper.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Growth=preload("res://shop/workshop.gd")
var show_delay:=0.
var unit:=""

func back_wall(k:String):
	if errors:return
	context="rear wall "+k
	var world=game.garage
	var aim:Vector2=world.STATIONS[k]
	world.body.position=Vector3(aim.x,.002,aim.y-1.57)
	world.body.rotation.y=PI
	world.camera.rotation.x=-.26
	await frames(3)
	expect(world.station()==k,"found "+k+" got "+world.station())
	await key(KEY_E)

func music():
	await back_wall("radio")
	expect(game.mode=="radio" and game.cues.TRACKS.size()==25,"functional radio")
	await snap("02_stereo")
	await button("Hip-hop")
	expect(game.cues.track==12 and game.cues.channel==2,"hip hop")
	await snap("03_hiphop")
	await button("Pause")
	expect(game.cues.paused and not game.cues.running(),"paused")
	await button("Play")
	await button("Country")
	await button("More tracks")
	await button("25")
	expect(game.cues.track==24 and game.cues.song()=="Closing Time","select last track")
	await snap("04_country")
	await button("Next track")
	expect(game.cues.track==19,"country cycles")
	await button("All")
	await button("Earlier")
	await button("Earlier")
	await button("Earlier")
	await button("01")
	expect(game.cues.track==0,"back to Sunpatch")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","left stereo")

func intro():
	folder="res://build/three/"+("engineering" if tech else "cozy")+"/"
	if has_method("select_case"):folder="res://build/three/alternate/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE,"isolated test save")
	await snap("00_title")
	await button("Start Engineering" if tech else "Start Cozy")
	expect(game.mode=="intro","first day begins with Bean")
	game.garage._process(1.15)
	await snap("01_morning")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and game.d.phase=="morning","morning skip")
	expect(game.garage.station()=="door","at wall switch")
	if not smoke:
		await music()
		await back_wall("upgrades")
		await snap("05_upgrades")
		await button("Experience")
		await snap("06_levels")
		await key(KEY_ESCAPE)
		await key(KEY_ESCAPE)
		await key(KEY_TAB)
		await snap("07_planner")
		await button("Field notes")
		await snap("08_library")
		await button("Instrument guide")
		await snap("09_basics")
		await button("Back")
		await button("Back to planner")
		await button("Back to the garage")
		await interact("door")
	else:await key(KEY_E)
	expect(game.d.phase=="open","open")
	if long_week:historic_schedule()
	if has_method("select_case"): call("select_case")
	await skip(6.)
	await snap("10_open")
	expect(game.cues.played.has("bell"),"arrival cue")
	await interact("intake")
	await snap("11_maya")
	expect(game.cues.played.has(game.Lines.path("Maya",7)),"Maya’s new line")
	await button("Accept repair")
	await skip(55.)
	await interact("intake")
	await snap("12_pair")
	await button("Review everyone")
	await snap("13_many")
	await button("Take all")
	expect(game.shop.tray_count()==5 and game.shop.job(2).group==game.shop.job(3).group,"same owner batch")
	await interact("shelf")
	await button("Store the whole")
	await snap("14_shelf")
	await button("01")
	await interact("bench")
	await snap("15_begin")
	expect(game.mode=="lesson" and not game.bench.powered,"one-off orientation")
	await button("Open Tests")
	check_data()

func intake_response():
	await Meter.measure(self,"response",show_delay)

func diagnose(label:String,wrong:=false):
	if errors:return
	var b=game.bench
	var r:Dictionary=b.r
	var v:int=r.casefile.variant
	if not b.dock_open: await key(KEY_G)
	await Meter.press(self,"connect",show_delay)
	await snap(label+"_tests")
	if v==0:
		await Meter.test(self,"supply",show_delay)
		await Meter.press(self,"response",show_delay)
		await intake_response()
		await snap(label+"_response")
		await Meter.press(self,"record")
	else:
		await Meter.test(self,"path",show_delay)
		await Meter.test(self,"supply",show_delay)
		if v in [1,4,6]:await Meter.test(self,"load",show_delay)
		if v in [4,7]:await Meter.test(self,"response",show_delay)
		if not Diagnosis.ready(r):await Meter.test(self,"visual",show_delay)
	if errors:return
	expect(Diagnosis.ready(r),"enough evidence")
	if wrong:
		await Meter.diagnose(self,(v+1)%8,show_delay)
		await snap(label+"_mistake")
		expect(not r.casefile.diagnosed and r.casefile.mistakes==1,"incorrect call matters")
		await Meter.press(self,"list")
		for id in Diagnosis.PROBES:
			if not id in r.casefile.before:
				await Meter.test(self,id,show_delay)
				break
	if not r.casefile.before.has("visual"):await Meter.test(self,"visual",show_delay)
	await Meter.diagnose(self,v,show_delay)
	await frames(3)
	if game.mode=="lesson":
		await snap(label+"_lesson")
		await button("Back to the repair")
	if b.wide:await Meter.press(self,"isolate",show_delay)
	if game.mode=="lesson":await button("Back to the repair")
	expect(r.stage=="loosen" and game.mode=="bench","isolated")
	check_data()
	await key(KEY_J)
	await snap(label+"_ticket")
	await button("Measurements")
	await snap(label+"_report")
	await button("Return to bench")
	expect(game.mode=="bench","returned from notes")

func capture_teardown(view:String):
	await snap(unit+"_"+view)
	check_data()

func follow_seam():
	expect(preload("res://tests/seam4_input.gd").trace(game.bench),"continuous seam")
	await process_frame

func inside(label:String):
	if errors:return
	var b=game.bench
	var r:Dictionary=b.r
	await key(KEY_1)
	await key(KEY_X)
	if label=="16_pad":
		await turn("screw0",true)
		expect(r.turns[0]==2,"wrong way")
	for i in 4:await turn("screw"+str(i))
	expect(r.turns==[0,0,0,0],"open housing")
	await key(KEY_2)
	await follow_seam()
	await snap(label+"_open")
	await key(KEY_SPACE)
	if r.casefile.variant>0:
		unit=label
		await Jig.restore(self)
	elif not b.wide:
		motion(target("plug"))
		await frames(3)
		await key(KEY_C)
		await key(KEY_3)
		await snap("17_microscope")
		await click(target("plug"),target("socket") if tech else Vector2.INF)
		expect(r.connected,"plug connected")
		await key(KEY_2)
		await click(target("lead"))
		expect(r.routed,"cable routed")
		await key(KEY_ESCAPE)
	else: await local_steps(label)
	if errors:return
	await key(KEY_T)
	if b.tool!="hand": await key(KEY_SPACE)
	await click(target("cover"))
	expect(r.stage=="tighten","housing closure")
	await key(KEY_X)
	await key(KEY_1)
	for i in 4:
		if tech:await click(target("slot"+str(Fasteners.owner(r,i))))
		await turn("screw"+str(i))
	expect(r.stage=="test" and not r.tested,"needs verification")
	check_data()

func verify(label:String):
	if errors:return
	var b=game.bench
	var r:Dictionary=b.r
	await key(KEY_G)
	await Meter.press(self,"connect",show_delay)
	if b.wide:await Meter.press(self,"isolate",show_delay)
	for id in Diagnosis.requirements(r):
		if id=="load" and not errors:
			await Meter.press(self,id,show_delay)
			await Meter.measure(self,id,show_delay)
			await snap(label+"_load")
			await Meter.press(self,"record",show_delay)
		else:await Meter.test(self,id,show_delay)
		if errors:return
	expect(b.complete(),"passed chosen checks")
	await snap(label+"_pass")
	await Meter.press(self,"done")
	await leave_bench()

func service(label:String,wrong:=false):
	if errors:return
	await diagnose(label,wrong)
	await inside(label)
	await verify(label)
	if errors:return
	await interact("shelf")
	await button("Store and notify")
	check_data()

func collect(label:String):
	if errors:return
	await skip(30.)
	expect(game.d.pickups.size()>0,"waiting customer")
	var j:Dictionary=game.shop.job(game.d.pickups.front().id)
	var before:int=game.d.cents
	var slip:Dictionary=game.shop.receipt(j.id)
	await interact("shelf")
	await button("%02d"%j.id)
	await interact("pickup")
	await snap(label+"_return")
	await button("Return device")
	expect(game.d.last.serial==j.serial and game.d.cents==before+slip.total+slip.get("sponsor",0),"exact payment")
	await snap(label+"_slip")
	await button("Done")
	check_data()

func driver():
	await interact("phone")
	await snap("20_shop")
	await button("Tools")
	await button("Electric")
	await button("Add to cart")
	await button("Testers")
	await button("Signal")
	await button("Add to cart")
	await button("Review cart")
	await snap("21_checkout")
	await button("Buy for")
	expect(not game.d.powered and not game.d.gear.has("driver"),"no free driver")
	await interact("door")
	await button("Lower the garage door")
	game.garage._process(2.1)
	game._process(2.1)
	await snap("22_night")
	await button("Start Tuesday")
	await key(KEY_ESCAPE)
	game.garage._process(9.)
	expect(game.garage.delivery_ready(),"parcel arrived")
	await interact("delivery")
	await snap("23_drop")
	await button("Collect the order")
	expect(game.d.gear.has("driver") and not game.d.powered,"choice required")
	await button("Equip the electric")
	expect(game.d.powered,"driver selected")
	await interact("door")
	historic_schedule()
	await skip(40.)
	await interact("shelf")
	await button("02")
	await interact("bench")
	expect(game.bench.powered,"driver persistent")

func week():
	await driver()
	await service("24_mouse",true)
	await interact("shelf")
	await button("03")
	await interact("bench")
	await service("25_contacts")
	await interact("shelf")
	await button("04")
	await interact("bench")
	await service("26_keyboard")
	await collect("27_key")
	await interact("shelf")
	await button("05")
	await interact("bench")
	await service("28_harness")
	await interact("intake")
	await button("Accept repair")
	await interact("shelf")
	await button("01")
	await interact("bench")
	expect(not game.bench.has_tester(),"no thermal probe")
	await key(KEY_G)
	await Meter.settle(self)
	await snap("28_need_tester")
	await leave_bench()
	await interact("phone")
	await button("Borrow for")
	await button("#06")
	await button("Borrow for")
	var waiting:Dictionary=game.shop.job(game.d.carried)
	expect(waiting.loan=="ordered" and game.held_goal(waiting)[0]=="delivery","ticket knows same-day loan is on its way")
	game.garage._process(9.)
	await interact("delivery")
	await button("Collect the order")
	await interact("bench")
	expect(game.bench.has_tester(),"loan collected")
	await service("28_thermal")
	await settle_arrivals()
	await end_day()
	await skip(65.)
	await collect("29_mouse")
	await collect("30_radio")
	await collect("31_second")
	await collect("31_loan")
	await back_wall("upgrades")
	await button("Review renovation")
	await snap("32_renovation")
	await button("Install for")
	expect(game.d.home.tier==1 and game.d.skill.sort,"first renovation")
	await snap("33_restored")
	for n in range(3,7):
		if errors:return
		await settle_arrivals()
		await end_day()
	await settle_arrivals()
	await interact("rent")
	await snap("34_bill")
	await button("Pay Rosa")
	expect(game.d.paid_through==7,"rent paid")
	await snap("35_paid")
	await key(KEY_ESCAPE)
	await end_day()
	expect(game.d.day==8,"week two")
	await snap("36_home")

func run():
	await intro()
	if errors:return
	await service("16_pad")
	if errors:return
	await collect("18_maya")
	expect(game.d.last.score==100 and game.d.cents==5575,"full controller payment")
	if long_week:await week()
	await finish()


func local_steps(label:String):
	var b=game.bench
	var state:Dictionary=b.r
	var kind:String=state.kind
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
