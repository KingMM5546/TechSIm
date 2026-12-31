extends "res://tests/build3.gd"
## Exercise the last job with no cash left. The same-day rental only comes
## out of the repair when its customer collects it.
func success(err:String):
	expect(err.is_empty(),err)

func direction(place:String):
	print("GUEST ",game.goal(),"  Coach ",game.guide_voice.context(),"   ",game.d.cents)
	expect(game.goal()[0]==place,"expected "+place+" not "+game.goal()[0])

func run():
	context="start empty-till loan"
	tech=true
	folder="res://build/four/route/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE,"private game")
	await button("Start Engineering")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and game.d.phase=="morning","at the garage switch")
	var shop=game.shop
	var d:Dictionary=game.d
	success(shop.open())
	historic_schedule()
	success(shop.tick(120.))
	for i in d.queue.size():success(shop.decline())
	success(shop.order({"signal":1},false))
	success(shop.close_day())
	success(shop.next_day())
	success(shop.collect())
	success(shop.open())
	historic_schedule()
	success(shop.tick(120.))
	expect(shop.offer().kind=="console" and d.cents==0,"console with no purchase funds")
	if errors:return
	success(shop.accept())
	for i in d.queue.size():success(shop.decline())
	success(shop.batch())
	shop.pop_events()
	game.walk()
	game.persist()
	await frames(3)
	direction("shelf")
	expect(game.guide_voice.context()!="close" and "tester" in game.goal()[1],"guide to ticket before closing")
	await snap("00-shelf")
	await interact("shelf")
	await button("01")
	if errors:return
	direction("phone")
	expect(game.guide_voice.context()=="gear","heard how to borrow")
	await snap("01-equipment")
	await interact("phone")
	await button("Borrow for")
	await button("#01")
	await snap("02-loan")
	await button("Borrow for")
	if errors:return
	direction("delivery")
	expect(game.guide_voice.context()=="tester_delivery","direct to drop-off after ordering")
	expect(shop.job(1).loan=="ordered" and not shop.equipment(1).has("thermal"),"ordered is not collected")
	await interact("bench")
	expect(game.mode=="bench" and game.ui.note.visible and "drop-off" in game.ui.result.text,"first visit points to parcel")
	expect(not game.d.skill.seen.has("start"),"blocked test does not consume the first lesson")
	game.cues.speaker.stop()
	await frames(22)
	var voice=game.guide_voice
	expect(voice.visible and "drop-off" in voice._caption,"automatic collection cue")
	await key(KEY_F3)
	expect(voice.visible and game.cues.instruction=="tester_delivery","F3 before Tests")
	# Right away, before the arrival notice would otherwise expire.
	await key(KEY_G)
	await Meter.settle(self)
	expect(game.bench.dock_open and game.dock.instruments.now()=="missing" and not game.ui.note.visible,"Tests takes over from the entry reminder")
	await key(KEY_F3)
	expect(voice.visible and game.cues.instruction=="tester_delivery" and not game.ui.note.visible,"Keep the spoken pickup line without a second popup")
	await snap("02-direct")
	game.ui.toast("A different order is ready.")
	await frames(2)
	expect(game.ui.note.visible and game.ui.result.text=="A different order is ready.","Leave unrelated notices alone")
	await key(KEY_G)
	await Meter.settle(self)
	expect(not game.bench.dock_open,"Back at the bench")
	await key(KEY_J)
	var order:bool=false
	for line in game.ui.body.find_children("*","Label",true,false):
		if "Collect at drop-off" in line.text:order=true
	expect(game.mode=="order" and order,"open work order also knows about the parcel")
	await snap("02a-ordered")
	await key(KEY_J)
	await key(KEY_G)
	await Meter.settle(self)
	game.cues.speaker.stop()
	await key(KEY_F3)
	expect(game.bench.dock_open and game.dock.instruments.now()=="missing","cannot test with an uncollected rental")
	expect(voice.visible and "drop-off" in voice._caption and game.cues.instruction=="tester_delivery","F3 during Tests")
	await snap("02b-incoming")
	await leave_bench()
	game.garage._process(9.)
	await interact("delivery")
	await button("Collect the order")
	if errors:return
	direction("bench")
	expect(d.cents==0 and shop.job(1).loan=="collected" and shop.equipment(1).has("thermal") and not d.gear.has("thermal"),"ticket only")
	await interact("bench")
	expect(game.bench.has_tester() and not game.bench.tester_ordered,"physical rig ready")
	expect(game.mode=="lesson" and game.guide_voice.context()=="bench","first lesson starts after collection")
	await snap("03-ready")
	await finish()
