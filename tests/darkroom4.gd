extends "res://tests/keepsakes4.gd"
## Physical registration, account continuity, paid-once controls, prints.
const Survey=preload("res://campaign/survey.gd")
const Plate=preload("res://campaign/sky_plate.gd")
var left:=Vector2(407,402)

func scope()->Plate:
	return game.ui.modal.find_child("PhotographicPlate",true,false)

func overview_states():
	var screen:=preload("res://campaign/observatory.gd").new()
	var p:=Survey.plan(game.d)
	for hand in [true,false]:
		for posted in [0,p.qty-1,p.qty]:
			for manual in [true,false]:
				var done:bool=manual or posted==p.qty
				var state:=p.duplicate()
				state.merge({"hand":hand,"manual":manual,"sent":posted,"ready":hand and done})
				var message:=screen.overview_note(state)
				expect(("ready to align" in message)==(hand and done),"both tasks release darkroom")
				expect(("to finish the set" in message)==(done and not hand),"completed support stays credited")
				expect(("support from" in message)==(not done and not hand),"request both only when both missing")
				expect(("work for the next print" in message)==(hand and not done),"ask only for outstanding support")

func funded():
	await restore_game("endless")
	var d:Dictionary=game.d
	overview_states()
	await key(KEY_F4)
	await button("Sky survey")
	await snap("01-school")
	var first:Dictionary=Survey.plan(d)
	var opening:int=d.cents
	await button("Review funding")
	await snap("02-fund")
	expect(game.ui.first.text=="Back" and game.ui.first.has_focus(),"default action is safe")
	await key(KEY_ENTER)
	expect(not Survey.paid(d.career) and d.cents==opening,"repeated Enter cannot purchase")
	await button("Review funding")
	await button("Fund for")
	await snap("03-sponsored")
	expect(Survey.paid(d.career) and opening==d.cents+first.price,"exact purchase")
	check_data()
	await button("Review case")
	await snap("04-contract")
	await key(KEY_ESCAPE)
	await key(KEY_F4)
	expect(game.mode=="walk","close after offer")

func after_hours():
	await restore_game("endless")
	if errors:return
	var d:Dictionary=game.d
	var c:Dictionary=d.career
	expect(d.tech and d.phase=="open" and c.machines==5,"working final shift")
	expect(not Line.switch(d,"auto",1) and not Line.switch(d,"pool",0),"queue local mail")
	for i in 40:
		if c.today==Line.LIMIT[c.machines]:break
		Line.step(d,140.,false)
	expect(c.today==Line.LIMIT[c.machines],"all customer mail sent")
	if d.time<Firm.Route.DAY_SECONDS:expect(not game.shop.tick(Firm.Route.DAY_SECONDS-d.time),"closing bell")
	expect(not Survey.fund(d,0),"fund a new project after the mail run")
	game.persist()
	check_data()
	if errors:return
	await key(KEY_F4)
	await button("Sky survey")
	await snap("04b-next-shift")
	var notes:Array=game.ui.modal.find_children("*","Label",true,false)
	expect(notes.any(func(l):return l.is_visible_in_tree() and "Both reopen next shift" in l.text),"both deadlines explained")
	await key(KEY_F4)

func go_plate(slot:int,check_open:=true):
	await restore_game("survey-ready"+str(slot))
	if errors:return
	await key(KEY_F4)
	await button("Sky survey")
	if check_open:await snap("05-darkroom")
	await button("Align exposures")
	if errors:return
	expect(scope()!=null and scope().edit,"registered input")
	if check_open:await snap("06-unaligned")

func adjustment():
	var plate:=scope()
	var original:Vector3i=plate.start
	var c:Dictionary=game.d.career
	var moved:=Vector2(35,-27)
	motion(left)
	mouse(left,true)
	motion(left+moved,MOUSE_BUTTON_MASK_LEFT)
	expect(plate.held and plate.change.length()>25.,"moving an exposure physically")
	await key(KEY_ESCAPE)
	mouse(left+moved,false)
	expect(not plate.held and plate.change==Vector3i.ZERO and game.mode=="career","escape discards drag only")
	await click(left,left+moved)
	await key(KEY_UP)
	await key(KEY_BRACKETLEFT)
	var current:=plate.change
	expect(current.x>30 and current.y< -25 and current.z==-1,"keyboard plus mouse")
	await key(KEY_F4)
	expect(game.mode=="walk","F4 leaves to lab")
	var saved=game.Shop.new()
	saved.save_path=game.shop.save_path
	expect(saved.load_game().is_empty() and saved.data.career.survey.job.shift==current,"partial adjustment saved")
	await key(KEY_F4)
	await button("Sky survey")
	await button("Align exposures")
	plate=scope()
	expect(plate.change==current and plate.start==original,"same image after interruption")
	await button("Reset")
	await key(KEY_RIGHT)
	expect(plate.change==Vector3i.RIGHT,"single pixel nudge")
	await key(KEY_LEFT)
	expect(plate.change==Vector3i.ZERO,"zero nudge")
	check_data()
	expect(c.survey.quality.max()==0,"no early award")

func develop(slot:int):
	var plate:=scope()
	var p:=Survey.progress(game.d)
	var target:Vector3i=-plate.start
	var scale_px:=plate.scale_by
	var dx:int=target.x-1
	await click(left,left+Vector2(dx,target.y)*scale_px)
	if slot==0:
		await snap("07-shift")
		for j in absi(target.z):
			await button("Turn left" if target.z<0 else "Turn right")
	else:
		for j in absi(target.z):
			var direction:=MOUSE_BUTTON_WHEEL_UP if target.z>0 else MOUSE_BUTTON_WHEEL_DOWN
			mouse(left,true,direction)
			mouse(left,false,direction)
		await frames()
	if errors:return
	expect(plate.change==Vector3i(dx,target.y,target.z),"target translation and roll "+str(plate.change)+" vs "+str(target))
	if slot==0:await snap("08-one")
	await key(KEY_RIGHT)
	expect(plate.change==target and Survey.drift(game.d,target)==0.,"precise registration")
	if slot==0:await snap("09-focused")
	var funds:int=game.d.cents
	expect(not plate.held and slot==p.index,"release + archive index "+str([slot,p.index,plate.held]))
	await button("Make print")
	if game.d.career.survey.prints!=slot+1:
		print("print diagnostics ",slot," ",p," ",game.d.career.survey," hold ",plate.held if is_instance_valid(plate) else null," change ",target)
		await snap("problem-print"+str(slot))
	expect(game.d.career.survey.prints==slot+1 and game.d.career.survey.quality[p.field]==2,"archive and grade")
	expect(game.d.cents==funds,"no second charge")
	if slot==0:await snap("10-album")
	await button("View print")
	await snap("11-print"+str(p.field))
	if not slot:
		await button("Hide lines")
		expect(not scope().traced,"unmarked view")
		await snap("12-hidden")
		await button("Show lines")
	await key(KEY_ESCAPE)
	check_data()
	if slot!=5:await key(KEY_F4)

func on_wall():
	var c:Dictionary=game.d.career
	var pick:int=1 if c.survey.wall==0 else 0
	await button("%02d" % (pick+1))
	await snap("13-full")
	await button("Hang at Tramworks")
	expect(c.survey.wall==pick and c.site==2,"physical selection")
	await key(KEY_F4)
	await frames(6)
	await aim_at_station("sky_map")
	await snap("14-lab")
	var wall=room.locations.current.print_wall
	expect(wall.proof==pick and wall.grade==c.survey.quality[pick],"print and stamping")
	await key(KEY_E)
	expect(game.mode=="career" and scope().developed and scope().which==pick,"inspect through glass")
	await snap("15-wall")
	await button("Back to lab")
	expect(game.mode=="walk","leave enlarged print")
	await restore_game("after")
	await visit(2)
	await aim_at_station("sky_map")
	await key(KEY_E)
	await snap("16-original")
	expect(not scope().developed and not game.d.career.homecoming and not game.d.career.has("survey"),"class photo before finale")
	await button("Back to lab")
	check_data()

func run():
	folder="res://build/four/sky"+str(DisplayServer.window_get_size().x)+"/"
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--routes-at="):state_root=arg.trim_prefix("--routes-at=")+"/"
	game=Scene.instantiate()
	root.add_child(game)
	await frames(5)
	room=game.garage
	room.show()
	expect(game.fixture,"test profile only")
	await funded()
	if errors:return
	await after_hours()
	if errors:return
	for j in 6:
		await go_plate(j,j==0)
		if errors:return
		if not j:await adjustment()
		if errors:return
		await develop(j)
		if errors:return
	await on_wall()
	print("Inspected ",inspected," controls, layout findings ",findings.size())
	for item in findings.slice(0,20):print("Layout ",item)
	if not errors:expect(findings.is_empty(),"no clipping")
	if not errors:await finish()
