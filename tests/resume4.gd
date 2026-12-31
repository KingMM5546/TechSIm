extends "res://tests/build3.gd"
## Interrupt the profile write between the campaign commit and the next
## launch. All fixture files live under the editor-only sandbox.
const Profile4=preload("res://shop/achievements.gd")
const Career4=preload("res://shop/season.gd")
const Repair4=preload("res://bench/repair.gd")

class FrozenProfile extends "res://shop/achievements.gd":
	var locked:=true
	func _write(_r:Dictionary)->String:
		return "Couldn’t save achievements. Check free space." if locked else ""

func clean():
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))

func boot(locked:bool):
	game=Scene.instantiate()
	var store:=FrozenProfile.new()
	store.locked=locked
	game.shop.achievements=store
	root.add_child(game)
	await frames(6)
	expect(game.fixture and game.mode=="title" and game.save_exists,"fresh scene")
	expect(game.shop.achievements._path.is_empty(),"profile stays off disk")

func unload_scene():
	game.cues.shutdown()
	await frames(5)
	game.queue_free()
	await frames(3)

func run():
	context="achievement recovery"
	folder="res://build/four/resume"+str(DisplayServer.window_get_size().x)+"/"
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	clean()
	var career:=Career4.new()
	career.save_path=SAVE
	expect(not career.begin(true,Repair4.layout(),17931,true),"career setup")
	expect(career.milestone("dog") and not career.save_game(),"committed campaign is only evidence")
	var verified:=FileAccess.get_file_as_bytes(SAVE)
	await boot(true)
	if errors:return
	var books:FrozenProfile=game.shop.achievements
	expect(books.has_pending() and books.error and not books.count(),"write failure remains pending")
	await snap("01-recovered")
	await button("Quit")
	expect(not game.exiting and game.mode=="save_problem","exit explains pending badge")
	await snap("02-quit")
	await button("Retry save")
	expect(not game.exiting and game.mode=="save_problem","failed retry stays open")
	await button("Back to title")
	expect(game.mode=="title" and not game.started,"do not enter a career from title")
	await button("Start Cozy")
	await button("Replace and start")
	expect(books.has_pending() and not game.started and game.d.seed_value==17931,"replacement blocked while profile read only")
	expect(verified==FileAccess.get_file_as_bytes(SAVE),"protect proof on disk")
	await button("Keep current")
	await key(KEY_ESCAPE)
	await button("Continue")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and game.d.seed_value==17931,"can still play")
	await key(KEY_ESCAPE)
	await button("Save and quit")
	expect(not game.exiting and game.mode=="save_problem","active exit warning")
	await button("Keep playing")
	expect(game.mode=="walk","continue shift after warning")
	await key(KEY_ESCAPE)
	await button("Save and return")
	expect(game.mode=="title","back to title")
	await button("Start Cozy")
	books.locked=false
	await button("Replace and start")
	expect(game.mode=="intro" and not game.d.tech and game.d.seed_value!=17931,"retry before replacement")
	expect(books.count()==1 and not books.has_pending() and not books.error,"old achievement preserved")
	await unload_scene()
	if errors:return
	# Rebuild from a verified interrupted run on the next launch, without
	# replaying old award animations or warming up a workshop first.
	var f:=FileAccess.open(SAVE,FileAccess.WRITE)
	f.store_buffer(verified)
	f.close()
	await boot(false)
	expect(game.shop.achievements.count()==1 and game.shop.achievements.pop_unlocks().is_empty(),"cold-start reconciliation")
	await unload_scene()
	clean()
	expect(not career.begin(false,Repair4.layout(),17932,false) and not career.save_game(),"valid version 4 fixture")
	var older:=FileAccess.get_file_as_bytes(SAVE)
	await boot(false)
	expect(game.save_error!="" and game.d.version==5 and game.front._menu.Continue.disabled,"old format safe at title")
	expect(FileAccess.get_file_as_bytes(SAVE)==older,"old-format bytes retained")
	await unload_scene()
	clean()
	if errors:return
	print("PASS title recovery, retry, restart and older format ",count," checks")
	quit()
