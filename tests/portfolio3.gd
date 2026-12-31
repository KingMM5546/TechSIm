extends "res://tests/factory3.gd"
## Load a real progression fixture. Test equipment ordering, collection and
## a completed design through cash, persistence and a repeat submission.
const Desk=preload("res://shop/designs.gd")
const C=Desk.Commission
const Comparison=preload("res://ui/upgrade_view.gd")
const StudioRoute=preload("res://tests/design_studio_route.gd")
var live:=OS.get_cmdline_user_args().has("--live")
func run():
	tech=true
	folder="res://build/three/portfolio/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	preset()
	if errors:return
	game=Scene.instantiate()
	root.add_child(game)
	await frames(7)
	await button("Continue")
	var d:Dictionary=game.d
	expect(d.designs.week==1,"profitable week registered")
	expect(Desk.blocked(d).contains("precision"),"requires precision station")
	expect(not Desk.earned_week({"paid":1,"bills":18000,"net":1000,"credit":1200,"repaid":30}),"credit is not profit")
	await upgrade("01_new",2)
	await back_wall("upgrades")
	await button("Custom PCs")
	await snap("02_locked")
	expect(Desk.blocked(d).contains("thermal"),"requires owned probe")
	expect(Desk.submit(d,0)!="","ineligible job rejected")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	good(game.shop.order({"thermal":1},true))
	expect(not Desk.eligible(d),"uncollected probe")
	good(game.shop.collect())
	expect(Desk.eligible(d),"eligible after delivery")
	game.persist()
	check_data()
	await back_wall("upgrades")
	await snap("03_builds")
	var sheet
	for n in game.ui.modal.get_children():
		if n is Comparison:sheet=n
	expect(is_instance_valid(sheet),"rendered upgrade comparison")
	if errors:return
	await click(Vector2(822,340),Vector2(1122,340))
	expect(sheet.slider>.8,"before view")
	await key(KEY_HOME)
	expect(sheet.slider==0.,"keyboard compare")
	await snap("03_after")
	await button("Custom PCs")
	await snap("04_open")
	var desk=game.portfolio
	var model=desk.table
	var facing:float=model.angle
	await click(Vector2(950,355),Vector2(863,378))
	expect(model.angle!=facing,"turntable responds to drag")
	await snap("05_side")
	var before:int=d.cents
	var daily:int=game.shop.daily().net
	for i in 3:
		if errors:return
		context=C.BRIEFS[i].model
		var r:Dictionary=d.designs.projects[i]
		var prior:int=d.cents
		expect(not Desk.submit(d,i).is_empty() and d.cents==prior,"no untested fee")
		if live:
			await button(C.BRIEFS[i].model)
			expect(game.mode=="studio" and is_instance_valid(desk.panel),"full studio")
			await snap("06_design"+str(i))
			await StudioRoute.solve(self,desk.panel)
			if errors:return
			await snap("07_test"+str(i))
			check_data()
			await StudioRoute.submit(self,desk.panel)
			if errors:return
			await snap("08_accepted"+str(i))
			await button("Return to custom PCs")
		else:
			for j in 6:C.choose(r,j,[[0,0,0,0,0,1],[2,2,2,0,1,1],[3,2,2,3,2,3]][i][j])
			for id in C.TESTS:expect(C.record(r,id),"simulated test")
			good(Desk.submit(d,i))
			game.persist()
		expect(d.cents==prior+C.FEES[i] and r.submitted,"exact fee")
		expect(not Desk.submit(d,i).is_empty() and d.cents==prior+C.FEES[i],"cannot resubmit")
		check_data()
	var fees:int=C.FEES[0]+C.FEES[1]+C.FEES[2]
	expect(d.books.design==fees and d.cents==before+fees and game.shop.daily().net==daily+fees,"daily fees")
	var tamper:=d.duplicate(true)
	tamper.designs.projects[2].submitted=false
	expect(not Journal.valid(tamper),"ledger rejects unpaid design")
	tamper=d.duplicate(true)
	tamper.designs.projects[1].draft.parts[3]=99
	expect(not Journal.valid(tamper),"ledger rejects broken component")
	if errors:return
	desk.offers()
	await snap("09_delivered")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","exit to shop")
	await finish()
