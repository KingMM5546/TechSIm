extends "res://tests/live4_main.gd"
## Direct viewport input through the standard main controller and diagnostics.
func run():
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.fixture and game.shop.save_path==SAVE,"isolated fixture")
	if errors:return
	await button("Practice")
	await button(Catalog.DEVICE["laptop"])
	await button("Choose a fault")
	await button(Book.title("laptop",7))
	await button("Begin practice")
	if errors:return
	await frames(6)
	await key(KEY_G)
	await Live.settle(self)
	await Live.press(self,"connect")
	await Live.press(self,"response")
	if errors:return
	var instrument=game.dock.instruments
	var m=instrument.meter
	var coach=game.guide_voice
	var expected:String=coach.context()
	expect(expected!="" and m.kind=="laptop","laptop guidance available")
	await key(KEY_F3)
	expect(coach.echo and coach.last==expected,"F3 replays current instructions")
	expect(not m._step_id and not m.seen,"F3 left memory alone")
	if errors:return
	for code in [KEY_F5,KEY_F6,KEY_F7,KEY_F8]:
		var n:int=code-KEY_F5
		await key(code)
		expect(game.mode=="bench" and instrument.operating(),"instrument retains "+OS.get_keycode_string(code))
		expect(m._step_id==["bankA","bankB","dual","stress"][n],"selected function")
		if errors:return
		await frames(30)
		expect(m.caught(n),"sample settled")
	expect(game.dock.available("record") and m._second_fan<m.fan*.35,"unequal fan readings")
	expect(game.bench.r.casefile.before.is_empty(),"no shortcut committed the sample")
	await shot("laptop")
	await Live.press(self,"record")
	expect(game.bench.r.casefile.before.has("response"),"explicit record")
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("PASS main live hotkeys ",count," checks ",errors," errors")
	quit()
