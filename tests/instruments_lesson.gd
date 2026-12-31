extends "res://tests/build2.gd"
## Shipping scene with a private, disposable save. A lesson and a ticket
## interruption must never apply a hidden reading or eat the next input.
const Driver=preload("res://tests/live4_driver.gd")
const PRIVATE_PATH="user://instruments3-note-test.save"

func clean():
	for ext in ["",".tmp",".bak"]:
		var file:String=PRIVATE_PATH+ext
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

func first_lesson():
	folder="res://build/three/instruments/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	clean()
	game=Scene.instantiate()
	root.add_child(game)
	game.shop.save_path=PRIVATE_PATH
	seed(411127)
	game.start(true)
	await frames(5)
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and game.garage.station()=="door","wall switch after morning")
	await key(KEY_E)
	game.garage._process(2.)
	await skip(4.)
	await interact("intake")
	await button("Accept repair")
	if game.d.carried!=1:
		await interact("shelf")
		if game.shop.tray_count()>0:await button("Store")
		await button("01")
	expect(game.d.carried==1,"controller ready")
	expect(Journal.valid(game.d),"pre-lesson save valid")
	await interact("bench")
	expect(game.mode=="lesson" and game.d.skill.seen.has("start"),"scripted first note")
	expect(game.d.skill.seen.keys().all(func(id):return id is String),"field notes use serializable keys")
	await snap("lesson_intro")
	await button("Open Tests")
	await Driver.settle(self)
	expect(game.mode=="bench" and game.dock.visible and game.bench.dock_open,"guided entry")

func run():
	await first_lesson()
	if errors:return
	await Driver.press(self,"connect")
	await Driver.test(self,"supply")
	var c:Dictionary=game.bench.r.casefile
	expect(c.before=={"supply":true},"power observation")
	await Driver.press(self,"load")
	await Driver.press(self,"plus")
	await Driver.press(self,"plus")
	var p:=Driver.point(self,"apply")
	mouse(p,true)
	await frames(4)
	var meter=game.dock.instruments.meter
	expect(meter.pressed=="apply" and meter.progress>0. and not meter.complete,"interrupt a real sample")
	await key(KEY_J)
	expect(game.mode=="order" and game.dock.frozen,"ticket suspends measurement")
	expect(not meter.pressed and not meter.latched and not game.dock.armed,"ticket releases load controls")
	mouse(p,false)
	await frames(32)
	expect(not meter.complete and meter.progress==0. and c.before=={"supply":true},"no background recording")
	await key(KEY_ESCAPE)
	await Driver.settle(self)
	expect(game.mode=="bench" and game.dock.instruments.now()=="list","restore test list")
	await Driver.test(self,"visual")
	await Driver.diagnose(self,0)
	await frames(3)
	expect(game.mode=="lesson" and not game.dock.visible and game.dock.frozen,"new diagnosis lesson")
	await snap("lesson_battery")
	await button("Back to the repair")
	expect(game.mode=="bench" and game.bench.r.stage=="loosen","back to repair")
	game.notes.entered()
	await frames(3)
	expect(game.mode=="bench","lesson presented once")
	var mirror=game.Shop.new()
	mirror.save_path=PRIVATE_PATH
	expect(mirror.load_game()=="","saved notes reload")
	expect(mirror.data.skill.seen==game.d.skill.seen and mirror.job(1).repair.casefile.before==c.before,"notes and readings persist")
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	clean()
	print("PASS instrument lessons ",count," failures ",errors)
	quit(1 if errors else 0)
