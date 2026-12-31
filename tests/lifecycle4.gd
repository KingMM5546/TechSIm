extends "res://tests/build2.gd"
## Installed binary only. The harness guards this new profile *before*
## starting any game code. Never create sample runs on a normal profile.
const Transfer4=preload("res://service/transfer.gd")
const Season4=preload("res://shop/season.gd")
const Rules4=preload("res://bench/repair.gd")

func open_game():
	game=Scene.instantiate()
	root.add_child(game)
	await frames(7)
	expect(not game.fixture and game.mode=="title","shipped title in isolated session")

func unload():
	game.cues.shutdown()
	game.queue_free()
	await frames(5)

func run():
	var tmp:=OS.get_user_data_dir().replace("\\","/")
	var old:=Transfer4.previous_path()
	if OS.has_feature("editor") or not "--native-playtest" in OS.get_cmdline_user_args() or "/native-sessions/" not in tmp or not tmp.ends_with("/Player/Godot/app_userdata/TechSim - Build 4") or Transfer4.any_copy(old) or Transfer4.any_copy(Season4.DEFAULT_PATH):
		printerr("FAIL need a new, isolated installed game directory")
		quit(2)
		return
	folder="user://rehearsal/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if DirAccess.make_dir_recursive_absolute(old.get_base_dir())!=OK:
		printerr("FAIL sandbox")
		quit(2)
		return
	var prev:=Season4.new()
	expect(prev.begin(true,Rules4.layout(),613919,true)=="","older new morning")
	expect(Journal.write(old,prev.data)=="","previous backup")
	expect(prev.open()=="" and prev.tick(15.)=="","older shift")
	expect(Journal.write(old,prev.data)=="","previous active shift")
	var original:=FileAccess.get_file_as_bytes(old)
	var backup:=FileAccess.get_file_as_bytes(old+".bak")
	await open_game()
	if errors:return
	expect(not game.save_exists and not game.front._menu.Continue.disabled,"valid import offered")
	await button("Continue")
	await snap("01-old")
	expect(game.mode=="panel" and not Transfer4.any_copy(SAVE),"preview only")
	await button("Back")
	expect(not Transfer4.any_copy(SAVE),"cancel import")
	await button("Continue")
	await button("Copy and continue")
	expect(game.mode=="walk" and game.d.tech and game.d.seed_value==613919 and game.d.queue==prev.data.queue,"copied active run")
	expect(game.save_exists and Journal.load_good(SAVE).data==prev.data,"exact snapshot on disk")
	await key(KEY_ESCAPE)
	await button("Options")
	await button("Guidance")
	var prefs=game.desk.prefs
	await click(prefs.buttons["subtitles"].get_global_rect().get_center())
	expect(not game.subtitles and game.read_aloud,"separate captions")
	game.cues.adjust("Guidance",60)
	game.cues.adjust("Voices",35)
	game.settings()
	await button("Done")
	expect(game.mode=="pause","return to pause")
	await button("Back to the garage")
	game.milestone("dog")
	expect(game.shop.achievements.count()>=1,"local achievement")
	var total:int=game.shop.achievements.count()
	game.guide_voice.recall()
	game.guide_voice.heard["plug"]=true
	game.persist()
	await key(KEY_ESCAPE)
	await button("Save and return to title")
	expect(game.mode=="title" and game.import_preview.is_empty(),"current save has priority")
	await unload()
	await open_game()
	if errors:return
	expect(game.save_exists and not game.front._menu.Continue.disabled and game.import_preview.is_empty(),"fresh session finds current run")
	expect(not game.subtitles and game.read_aloud and game.cues.guide_level==60 and game.cues.levels.Voices==35,"installed preferences persist")
	expect(game.shop.achievements.count()==total,"profile loaded")
	await button("Continue")
	await frames(4)
	expect(game.d.seed_value==613919 and game.guide_voice.heard.has("plug"),"voice history persists")
	await key(KEY_ESCAPE)
	await button("Save and return to title")
	await button("Play")
	await button("Start Cozy")
	await button("Keep current")
	expect(game.d.seed_value==613919,"cancel restart")
	await button("Start Cozy")
	await button("Replace and start")
	expect(not game.d.tech and game.d.seed_value!=613919,"replace current career")
	expect(not game.guide_voice.heard.has("plug") and game.shop.achievements.count()==total,"only the new run has new hints")
	game.persist()
	await unload()
	await open_game()
	expect(game.shop.achievements.count()==total and not game.d.tech,"local achievements survive restart")
	expect(FileAccess.get_file_as_bytes(old)==original and FileAccess.get_file_as_bytes(old+".bak")==backup,"previous files are byte-for-byte unchanged")
	await unload()
	if errors:return
	print("PASS local Build 3 import, settings, voice memory, profile and replacement ",count)
	quit()
