extends "res://tests/counter4.gd"
## A legal short-cash TV order exercises Kit’s tab, the work order,
## per-ticket equipment and repayment in one route. Diagnosis and repair
## internals are accelerated with the same helpers as the season fixtures.

func bench_check(label:String):
	await interact("bench")
	expect(game.mode=="bench","workbench active")
	if errors:return
	await key(KEY_J)
	expect(game.mode=="bench","old work order binding inactive")
	await key(KEY_N)
	expect(game.mode=="order" and game.dock.frozen,"remapped order opens and freezes dock")
	await view(label)
	var original:Dictionary=shop.job(1).repair.duplicate(true)
	await button("My notes")
	expect(game.mode=="working_notes","notes open")
	game.notebook.line.grab_focus()
	var muted:bool=game.cues.muted
	await key(KEY_M)
	expect(game.cues.muted==muted,"typing does not unmute")
	await key(KEY_ESCAPE)
	expect(game.mode=="order" and shop.job(1).repair==original,"cancel drops draft without changing repair")
	await button("Measurements")
	await key(KEY_ESCAPE)
	expect(game.mode=="order","measurement history returns to ticket")
	await key(KEY_N)
	expect(game.mode=="bench" and not game.dock.frozen,"work order releases dock")
	for i in 5:
		if game.mode!="bench":break
		await key(KEY_ESCAPE)
	expect(game.mode=="walk","returned to room")
	restore_snapshot()

func run():
	folder="res://build/four/counter/service_"+(str(root.size.x) if capture else "headless")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(10)
	shop=game.shop
	expect(game.fixture and shop.save_path==SAVE,"isolated run")
	shop.save_path=folder+"campaign.save"
	game.start(true)
	game.coach=false
	game.bindings[KEY_J]=KEY_N
	game.cues.muted=true
	game.apply_preferences()
	await frames(4)
	if game.mode=="intro":await key(KEY_ESCAPE)
	d=game.d
	good(shop.open())
	good(shop.tick(90.))
	good(shop.decline())
	var v:Dictionary=shop.offer()
	v.kind="tv"
	v.variant=0
	v.same=true
	good(shop.accept())
	while d.queue:good(shop.decline())
	good(shop.take(1))
	good(shop.rent_tester(1))
	good(shop.collect())
	shop.pop_events()
	game.walk()
	game.persist()
	await bench_check("51_work_order")
	if errors:return
	var j:Dictionary=shop.job(1)
	var r:Dictionary=j.repair
	for id in ["supply","response","visual","load","path"]:
		expect(D.observe(r,id)[0],"test applied")
		if D.ready(r):break
	expect(D.hypothesis(r,0)[0],"diagnosed")
	if r.stage=="isolate":expect(Fit.apply(r,"isolate","hand",true,false,"",1.,-1,d.stock)[0],"isolated")
	good(shop.commit_repair())
	game.persist()
	var terms:=Supply.emergency(d,j)
	expect(terms.credit and terms.total==1300 and not d.stock.ribbon,"missing TV flex and insufficient cash")
	await interact("phone")
	await view("52_parts")
	await button("Rush parts")
	await view("52_finance")
	await key(KEY_ESCAPE)
	expect(not Supply.tab(d) and not d.orders,"cancel tab is free")
	await button("Rush parts")
	await button("Put it on my tab")
	expect(Supply.tab(d)==1300 and d.cents==1200 and not d.stock.ribbon,"one tab before collection")
	game.parts.rush_kit(terms)
	expect(Supply.tab(d)==1300 and d.orders.size()==1,"old agreement ignored")
	game.garage._process(9.)
	await interact("delivery")
	await button("Collect the order")
	expect(d.stock.ribbon==1,"one delivered flex")
	good(W._process_job(r,d.stock,2))
	r.casefile.automation=false
	expect(Fit.apply(r,"isolate","hand",false,false,"",1.,-1,{})[0],"restore")
	for probe in D.requirements(r):expect(D.observe(r,probe)[0],"verification")
	good(shop.commit_repair())
	game.persist()
	var quote:Dictionary=shop.receipt(1)
	expect(quote.hire==600 and quote.repaid==1300,"preview includes hire and tab")
	await bench_check("53_repaired")
	if errors:return
	await interact("shelf")
	await button("Preview Shop Slip")
	await view("54_estimate")
	await key(KEY_ESCAPE)
	await button("Store and notify")
	await skip(20.)
	await interact("shelf")
	await button("01")
	await interact("pickup")
	await view("55_collect",j.name)
	await button("Return device")
	await view("55_receipt")
	expect(d.last.total==quote.total and not Supply.tab(d) and d.books.hire==600,"payment clears loan and tab")
	var report:Dictionary=shop.daily()
	var cash:int=report.start
	for row in game.house.lines(report):cash+=row[1]
	expect(cash==report.balance and d.books.credit==d.books.repaid,"ledger reconciliation")
	await button("Done")
	await interact("door")
	await button("Lower the garage")
	game.garage._process(2.1)
	game._process(2.1)
	await view("56_close")
	await button("Cash breakdown")
	await view("56_daily")
	restore_snapshot()
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("Checked ",checks," views, ",buttons_seen," buttons, body ",highest," / 600")
	print("PASS ",count," work order and credit checks")
	quit(0)
