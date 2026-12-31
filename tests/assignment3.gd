extends "res://tests/build3.gd"
## Use an alternative first drop-off to cover the rare soldered double failure.
## No completed step is injected. We open, interrupt and resume the real fixture.
const Station=preload("res://tests/reflow_route.gd")
const Micro=preload("res://bench/micro.gd")
const Deep=preload("res://bench/teardown.gd")
var module_case:=OS.get_cmdline_user_args().has("--module")
var clip_in:=OS.get_cmdline_user_args().has("--clip-in")
var check_access:=clip_in or OS.get_cmdline_user_args().has("--check-access")
var variant:=7 if module_case else (3 if OS.get_cmdline_user_args().has("--single") else 5)
func select_case():
	game.d.visits[0].variant=variant
	game.persist()

func trace_check(id:String,first:bool):
	if errors:return
	var b=game.bench
	var c:Dictionary=b.r.casefile
	expect(b.meter_face.visible() and c.get("spots",{}).has(id),"physical sample")
	if errors:return
	var label:="bad" if first else "good"
	expect(c.spots[id]==["2.64","2.64" if first else "0.14"],"sample retained")
	await frames(11)
	await snap("46_probe_"+label)
	check_data()
	await key(KEY_J)
	await button("Measurements")
	await button("Probe log")
	await snap("46_log_"+label)
	await button("Return to bench")
	var bad:Dictionary=b.r.duplicate(true)
	bad.casefile.spots[id][1]="unrecognized"
	expect(not Diagnosis.valid(bad),"reject corrupted probe sample")

func capture_teardown(view:String):
	await super(view)
	if errors or not check_access or view!="reverse":return
	var r:Dictionary=game.bench.r
	var copy:=r.duplicate(true)
	expect(Deep.lifted(r) and Deep.soldered(r)==tech and not r.has("micro"),"physical L1 mounting before opening tools")
	await key(KEY_B)
	var offered:=false
	for item in game.ui.modal.find_children("*","Button",true,false):
		if item.is_visible_in_tree() and item.text.begins_with("L1"):offered=true
	print("Link access ",variant," soldered ",tech," station ",offered)
	expect(game.mode=="caddy" and offered==tech,"only a soldered link belongs in the rework station")
	if clip_in:
		# A stale button callback must not turn a spring clip into solder.
		game.bond.ticket()
		expect(game.mode=="caddy" and not is_instance_valid(game.bond.panel) and r==copy,"clip untouched by stale rework request")
	else:
		await button("L1")
		expect(game.mode=="micro" and Deep.soldered(r) and r.micro.wear==[0,0],"station accepts soldered board")
	if errors:return
	await key(KEY_ESCAPE)
	expect(game.mode=="bench" and Deep.soldered(r)==tech,"same fitting after leaving the caddy or station")
	check_data()

func rework():
	await Jig.use(self,"td_link","tweezers")
	if errors:return
	var r:Dictionary=game.bench.r
	expect(game.mode=="micro" and game.bond.serial==1,"ticketed rework")
	var p=game.bond.panel
	if p.tips:await Station.press(self,p,"tips")
	for id in Micro.SETUP:
		await Station.press(self,p,id)
	await snap("41_station")
	await Station.press(self,p,"wick")
	await Station.heat(self,p,0,96.)
	expect(r.micro.joints[0]==Micro.BARE and r.micro.damage==1,"overheat leaves wear")
	expect(r.casefile.mistakes==1,"repair quality changed")
	await key(KEY_ESCAPE)
	expect(game.mode=="bench" and Deep.reworking(r),"partial work stays on board")
	check_data()
	await Jig.use(self,"td_main","hand")
	expect(Deep.lifted(r),"cannot refit an unfinished joint")
	await Jig.use(self,"td_link","tweezers")
	expect(game.mode=="micro" and game.bond.current.wear[0]==1,"returned to used pad")
	await snap("42_resume")
	await Station.solve(self,game.bond.panel,show_delay)
	if errors:return
	await snap("43_probe")
	expect(Micro.complete(r.micro) and not Deep.reworking(r),"electrical check complete")
	expect(r.casefile.mistakes==1,"damage counted once")
	check_data()
	await key(KEY_ESCAPE)
	expect("link" in r.teardown.work and game.mode=="bench","proof stored")
	check_data()

func run():
	tech=not clip_in
	smoke=true
	await intro()
	if errors:return
	folder="res://build/three/advanced/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await service("46_module" if module_case else "40_combined")
	if errors:return
	await collect("47_module" if module_case else "44_soldered")
	expect(game.d.last.variant==variant,"correct payment")
	expect(game.d.last.mistakes==(0 if module_case or clip_in else 1),"partial damage reaches receipt")
	await back_wall("upgrades")
	var before:Dictionary=game.d.duplicate(true)
	await button("Microsoldering practice")
	expect(game.mode=="micro" and not game.bond.serial,"training mode")
	await Station.solve(self,game.bond.panel)
	await key(KEY_ESCAPE)
	expect(game.d==before,"no billing in practice")
	await finish()
