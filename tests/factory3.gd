extends "res://tests/build3.gd"
## Fast-forward one training week through Season's commands. The test scheduler
## supplies repeat ARC work, never money, equipment, receipts or skill levels.
## Use viewport input for both renovations and all three machine cycles.
const Season=preload("res://shop/season.gd")
const Pad=preload("res://bench/repair.gd")

func good(error:String):
	expect(error.is_empty(),error)

func preset():
	context="week of practice"
	var shop:=Season.new()
	shop.save_path=SAVE
	good(shop.begin(true,Pad.layout(),35521,true))
	var d:Dictionary=shop.data
	for i in 8:
		if errors:return
		good(shop.open())
		while is_finite(shop.next_eta()):good(shop.wait_for_next())
		for offer in shop.waiting():
			offer.kind="pad"
			offer.variant=0
			offer.same=true
		good(shop.accept_all())
		if shop.tray_count():good(shop.batch())
		for j in d.jobs.duplicate():
			if errors:return
			good(shop.take(j.id))
			var r:Dictionary=j.repair
			for id in ["supply","response"]:expect(Diagnosis.observe(r,id)[0],"input")
			expect(Diagnosis.hypothesis(r,0)[0],"controller diagnosis")
			if i==7:continue
			good(Growth._process_job(r,d.stock,2))
			r.casefile.automation=false
			for id in Diagnosis.requirements(r):expect(Diagnosis.observe(r,id)[0],"verification")
			good(shop.store_device())
			good(shop.tick(30.))
			good(shop.take(j.id))
			good(shop.pay())
			expect(Journal.valid(d),"training ticket")
		if i==7:break
		if not i:good(Growth.renovate(d,1))
		if shop.rent_due():good(shop.pay_rent())
		good(shop.close_day())
		good(shop.next_day())
	d.skill.seen["start"]=true
	d.skill.seen["pad"]=true
	good(shop.take(1))
	expect(Growth.level(d)>=5 and d.home.tier==1 and d.books.paid>=28,"earned level")
	expect(Journal.valid(d) and d.carried==1,"trained one week")
	good(shop.save_game())

func to_cell(label:String,task:int):
	if errors:return
	await back_wall("upgrades")
	await button("Run workshop equipment")
	await snap(label+"_choices")
	await button(Growth.MACHINE[task])
	await snap(label+"_running")
	expect(game.d.skill.cell and game.d.skill.cell.task==task,"machine started")
	check_data()

func cycle(label:String,bay:int):
	if errors:return
	await button("Pause cycle")
	var fraction:float=game.d.skill.cell.elapsed
	game._process(37.)
	expect(game.d.skill.cell.elapsed==fraction,"paused")
	await snap(label+"_paused")
	check_data()
	await button("Resume cycle")
	game._process(game.d.skill.cell.duration*.46)
	await snap(label+"_active")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","walk while active")
	await snap(label+"_live")
	game._process(22.)
	expect(not game.d.skill.cell,"machine stopped")
	check_data()
	await interact("shelf")
	await button("%02d"%bay)
	expect(game.d.carried==bay,"returned to shelf")

func upgrade(label:String,tier:int):
	await back_wall("upgrades")
	await button("Review renovation")
	await snap(label+"_offer")
	await button("Install for")
	expect(game.d.home.tier==tier,"installed")
	await snap(label+"_room")
	check_data()

func run():
	tech=true
	folder="res://build/three/factory/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	preset()
	if errors:return
	game=Scene.instantiate()
	root.add_child(game)
	await frames(7)
	await button("Continue")
	await upgrade("01_precision",2)
	await to_cell("02_open",0)
	await cycle("02_open",1)
	if errors:return
	await interact("bench")
	expect(game.bench.r.turns==[0,0,0,0],"back free")
	await key(KEY_X)
	await key(KEY_2)
	expect(preload("res://tests/seam4_input.gd").trace(game.bench),"continuous seam")
	await process_frame
	await key(KEY_SPACE)
	motion(target("plug"))
	await frames()
	await key(KEY_C)
	await key(KEY_3)
	await click(target("plug"),target("socket"))
	await key(KEY_ESCAPE)
	await key(KEY_2)
	await click(target("lead"))
	await key(KEY_T)
	await key(KEY_SPACE)
	await click(target("cover"))
	expect(game.bench.r.stage=="tighten","cover on")
	await leave_bench()
	await to_cell("03_seat",1)
	await cycle("03_seat",1)
	if errors:return
	expect(game.shop.job(1).repair.stage=="test" and not game.shop.job(1).repair.tested,"manual tests outstanding")
	await interact("shelf")
	await button("02")
	await upgrade("04_arms",3)
	await to_cell("05_robot",2)
	await button("Stop and return parts")
	expect(game.shop.job(2).repair.stage=="loosen","cancelled")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await interact("shelf")
	await button("02")
	await to_cell("06_repeat",2)
	await cycle("06_repeat",2)
	if errors:return
	await interact("bench")
	expect(game.bench.r.casefile.automation and game.bench.r.stage=="test" and not game.bench.r.tested,"no dummy test")
	await verify("07_robot")
	await interact("shelf")
	await button("Store and notify")
	await collect("08_trained")
	expect(game.d.last.automated and not game.d.last.trained and game.d.skill.cycles==3,"receipt")
	await finish()
