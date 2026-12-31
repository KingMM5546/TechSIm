extends SceneTree
## Only synthetic, opt-in editor fixtures. No player profile or career.
const Settings=preload("res://service/settings.gd")
const Coach=preload("res://ui/coach.gd")
const Bindings=preload("res://ui/bindings.gd")
var prefs_folder:=""
var count:=0
var failed:=0
var transitions:=[]

class PracticeHost extends RefCounted:
	var config:=Settings.new()
	var practice:={"active":false}
	var fixture:=false
	var d:={"seed_value":6294}
	func save_options()->bool:
		return config.flush()

func expect(condition:bool,label:String):
	count+=1
	if not condition:
		failed+=1
		printerr("FAIL "+label)

func read_copy(path:String)->ConfigFile:
	var data:=ConfigFile.new()
	expect(data.load(path)==OK,"read "+path.get_file())
	return data

func place(path:String,text:String):
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if not file:
		expect(false,"write source data")
		return
	file.store_string(text)
	file.close()

func block(path:String):
	expect(DirAccess.make_dir_absolute(path)==OK,"block "+path.get_file())

func unblock(path:String):
	expect(DirAccess.remove_absolute(path)==OK,"unblock "+path.get_file())

func check_normal():
	var path:=prefs_folder+"normal.cfg"
	var cfg:=Settings.new()
	expect(not cfg.read() and not cfg._path,"fixture protects player options")
	expect(not cfg.read(ProjectSettings.globalize_path(Settings.PATH).to_upper()+".bak") and not cfg._path,"fixture protects backup aliases")
	expect(not cfg.read(path) and not cfg.error,"no options on first play")
	expect(cfg.flush() and not FileAccess.file_exists(path),"passive visit writes nothing")
	var keys:={}
	expect(not Bindings.assign(keys,KEY_E,KEY_SPACE) and not Bindings.assign(keys,KEY_G,KEY_RIGHT),"real key swap")
	cfg.set_value("play","keys",keys)
	cfg.set_value("play","speed",.7)
	cfg.set_value("play","muted",true)
	cfg.set_value("play","subtitles",false)
	cfg.set_value("play","read_aloud",true)
	cfg.set_value("video","fullscreen",true)
	cfg.set_value("video","limit",1)
	cfg.set_value("radio","track",24)
	cfg.set_value("radio","repeat",true)
	cfg.set_value("mix","Guidance",25)
	cfg.set_value("gallery","framed","TechSim_20261209_060004_056_Bench.png")
	cfg.set_value("future","language","Français")
	expect(cfg.flush() and not cfg.pending and not cfg.error,"first commit")
	expect(cfg.flush() and not FileAccess.file_exists(path+".bak"),"unchanged options skip writes")
	var original:=FileAccess.get_file_as_bytes(path)
	cfg.set_value("player","campaign",745)
	cfg.set_value("player","heard",["pad","plug"])
	expect(cfg.flush() and original==FileAccess.get_file_as_bytes(path+".bak"),"backup identical")
	for q in [0,1,2]:
		cfg.set_value("video","quality",q)
		expect(cfg.flush(),"rotate existing backup")
		var check:=Settings.new()
		expect(check.read(path) and not check.error and check.encode_to_text()==cfg.encode_to_text(),"load all fields")
		expect(check.get_value("play","keys")==keys and check.get_value("future","language")=="Français","remaps and unknown keys")
		expect(not FileAccess.file_exists(path+".tmp") and not FileAccess.file_exists(path+".stage"),"no scratch on success")

func check_types():
	var path:=prefs_folder+"wrong.cfg"
	var bad:={"play":{"speed":NAN,"assist":"yes","muted":{},"coach":1,"read_aloud":[],"subtitles":"no","keys":{KEY_G:KEY_E}},
		"video":{"fullscreen":1,"limit":"60","quality":[]},
		"radio":{"channel":{},"track":"none","repeat":[],"paused":"yes"},
		"mix":{"Guidance":INF,"Music":true,"Voices":"20"},
		"gallery":{"framed":12},"player":{"campaign":[],"heard":[2,"pick"]}}
	var cfg:=ConfigFile.new()
	for section in bad:
		for key in bad[section]:cfg.set_value(section,key,bad[section][key])
	cfg.set_value("play","reduced",true)
	expect(cfg.save(path)==OK,"bad fixture")
	var original:=FileAccess.get_file_as_bytes(path)
	var restored:=Settings.new()
	expect(restored.read(path) and restored.error!="" and not restored.pending,"warn on partial recovery")
	for section in bad:
		for key in bad[section]:
			expect(not restored.has_section_key(section,key),"discard "+section+"."+key)
	expect(restored.get_value("play","reduced",false),"valid field remains")
	expect(restored.flush() and original==FileAccess.get_file_as_bytes(path),"no automatic rewrite")
	restored.set_value("play","assist",true)
	expect(restored.flush() and not restored.error,"repair after explicit change")
	expect(original==FileAccess.get_file_as_bytes(path+".unreadable"),"original bytes archived")
	place(path,"damaged")
	var broken:=Settings.new()
	expect(not broken.read(path) and broken.error!="" and not broken.pending,"fallback when no file parses")
	broken.set_value("play","coach",true)
	expect(broken.flush(),"can save again")
	expect(original==FileAccess.get_file_as_bytes(path+".unreadable") and FileAccess.get_file_as_string(path+".unreadable.1")=="damaged","archive collision preserves both")
	broken.set_value("play","coach",false)
	expect(broken.flush(),"seed previous copy")
	place(path,"damaged again")
	var backup:=Settings.new()
	expect(backup.read(path) and backup.get_value("play","coach",false) and backup.error!="","valid backup")
	backup.set_value("play","speed",.95)
	expect(backup.flush() and read_copy(path+".bak").get_value("play","coach",false),"backup preserved after recovery")

func check_torn():
	var path:=prefs_folder+"cut.cfg"
	var prior:=" ; Saved by hand [\r\n[play]\r\n  muted = true  ; Keep this ]\r\n[future]\r\nlanguage=\"quoted \\\";[{(\" ; } \r\nmatrix={\r\n\"next\": [1, 2] }\r\n"
	place(path+".bak",prior)
	for tail in ["speed=\n","keys={\n32: 69,\n","language=\"unfinished","playe","[video","[player]\nheard=[\"plug\","]:
		var content:String="[play]\nmuted=false\n"+tail
		place(path,content)
		var loaded:=Settings.new()
		expect(loaded.read(path) and loaded.error!="" and loaded.get_value("play","muted",false),"recover interrupted "+tail)
		expect(loaded.get_value("future","matrix",{})=={"next":[1,2]} and loaded.get_value("future","language","")=='quoted ";[{(',"valid comments, escapes and nested options")
		expect(FileAccess.get_file_as_string(path)==content and FileAccess.get_file_as_string(path+".bak")==prior,"read-only recovery")

func check_pending():
	var path:=prefs_folder+"voice.cfg"
	var host:=PracticeHost.new()
	host.config.read(path)
	host.config.failure_changed.connect(func():transitions.append(host.config.pending))
	host.config.set_value("play","read_aloud",true)
	expect(host.config.flush(),"initial preferences")
	var original:=FileAccess.get_file_as_bytes(path)
	var voice:=Coach.new()
	voice.g=host
	voice.recall()
	voice.heard["plug"]=true
	block(path+".stage")
	voice.save()
	expect(host.config.pending and host.config.error!="" and transitions==[true],"visible error once")
	expect(not host.config.read(path),"pending edits retained")
	voice.save()
	expect(host.config.pending and original==FileAccess.get_file_as_bytes(path) and transitions==[true],"same inputs retain dirty state")
	unblock(path+".stage")
	voice.save()
	expect(not host.config.pending and not host.config.error and transitions==[true,false],"unchanged voice history retries")
	var copy:=Settings.new()
	expect(copy.read(path) and copy.get_value("player","campaign",-1)==host.d.seed_value and copy.get_value("player","heard",[])==["plug"],"campaign plus history on disk")
	voice.free()

func check_interruption():
	var path:=prefs_folder+"power.cfg"
	var cfg:=Settings.new()
	cfg.read(path)
	cfg.set_value("mix","Guidance",75)
	expect(cfg.flush(),"seed prior options")
	var original:=FileAccess.get_file_as_bytes(path)
	block(path+".bak")
	cfg.set_value("mix","Guidance",45)
	expect(not cfg.flush() and cfg.pending and FileAccess.get_file_as_bytes(path)==original,"failure before rotation preserves current")
	var tmp:=FileAccess.get_file_as_bytes(path+".tmp")
	var reopened:=Settings.new()
	expect(reopened.read(path) and reopened.get_value("mix","Guidance",0)==45 and reopened.error!="","verified copy preferred over older primary")
	reopened.set_value("mix","Guidance",35)
	expect(not reopened.flush() and FileAccess.get_file_as_bytes(path+".tmp")==tmp,"new change never truncates recovered file")
	unblock(path+".bak")
	expect(DirAccess.remove_absolute(path)==OK,"simulate missing primary")
	block(path)
	expect(not reopened.flush() and FileAccess.get_file_as_bytes(path+".tmp")==tmp,"sole valid .tmp survives another failure")
	unblock(path)
	expect(reopened.flush() and not reopened.pending and not reopened.error,"retry commits newer change")
	expect(read_copy(path+".bak").get_value("mix","Guidance",0)==45 and read_copy(path).get_value("mix","Guidance",0)==35,"recovered copy becomes backup")
	place(path+".stage","[mix]\nGuidance=10\n")
	expect(reopened.read(path) and reopened.get_value("mix","Guidance",0)==35,"unverified stage ignored")
	reopened.set_value("mix","Guidance","broken")
	expect(not reopened.flush() and reopened.pending and read_copy(path).get_value("mix","Guidance",0)==35,"bad candidate cannot replace valid settings")
	reopened.set_value("mix","Guidance",10)
	expect(reopened.flush() and read_copy(path).get_value("mix","Guidance",0)==10,"valid correction clears failed candidate")

func point(bounds:Rect2,ratio:float,press:int):
	var p:=bounds.position+bounds.size*Vector2(ratio,.5)
	if press==0:
		var motion:=InputEventMouseMotion.new()
		motion.position=p
		motion.global_position=p
		motion.button_mask=MOUSE_BUTTON_MASK_LEFT
		root.push_input(motion,true)
		return
	var click:=InputEventMouseButton.new()
	click.position=p
	click.global_position=p
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=press>0
	root.push_input(click,true)

func key(code:Key):
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		root.push_input(event,true)

func check_drags(game,path:String):
	var prefs=game.desk.prefs
	game.desk.sound_page()
	await process_frame
	var slider:HSlider=prefs.sliders.Music
	var rect:=slider.get_global_rect()
	var original:=FileAccess.get_file_as_bytes(path)
	game.fixture=false
	point(rect,.13,1)
	for ratio in [.68,.91,.26,.43]:
		point(rect,ratio,0)
		expect(prefs.dragging==slider and slider.value==game.cues.levels.Music and game.config.buffered,"live drag")
		expect(not game.config.failed and FileAccess.get_file_as_bytes(path)==original,"no file writes while moving")
	point(rect,.43,-1)
	expect(not game.config.pending and not prefs.dragging and read_copy(path).get_value("mix","Music")==slider.value and FileAccess.get_file_as_bytes(path+".bak")==original,"one commit on release")
	var before:=slider.value
	slider.grab_focus()
	key(KEY_RIGHT)
	expect(slider.value>before and read_copy(path).get_value("mix","Music")==slider.value and not game.config.pending,"keyboard updates commit immediately")
	point(rect,.28,1)
	prefs.buttons.Guidance.grab_focus()
	expect(not game.config.pending and read_copy(path).get_value("mix","Music")==slider.value,"moving focus commits")
	point(rect,.28,-1)
	point(rect,.73,1)
	root.focus_exited.emit()
	expect(not game.config.pending and read_copy(path).get_value("mix","Music")==slider.value,"focus loss commits")
	root.focus_entered.emit()
	point(rect,.73,-1)
	point(rect,.89,1)
	key(KEY_ESCAPE)
	expect(game.mode=="title" and not game.config.pending and read_copy(path).get_value("mix","Music")==game.cues.levels.Music,"Esc commits before release")
	point(rect,.89,-1)
	game.fixture=true
	game.desk.sound_page()
	await process_frame
	block(path+".stage")
	game.fixture=false
	rect=prefs.sliders.Music.get_global_rect()
	point(rect,.16,1)
	expect(game.config.buffered and not game.config.failed,"active drag pending")
	game.quit_game()
	expect(game.mode=="save_problem" and not game.exiting and game.config.failed,"quit attempts buffered snapshot")
	point(rect,.16,-1)
	if game.mode=="save_problem":game.back.call()
	unblock(path+".stage")
	game.desk.sound_page()
	prefs.buttons.Done.pressed.emit()
	expect(not game.config.pending and read_copy(path).get_value("mix","Music")==game.cues.levels.Music,"retry preserves final drag value")
	game.fixture=true

func check_page():
	var path:=prefs_folder+"options.cfg"
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	# Use the real option handlers synchronously with an explicit test path.
	# Always return to fixture mode before advancing the game loop.
	game.config.read(path)
	if not game.fixture or game.config._path!=path or game.started:
		expect(false,"isolated settings path required")
		game.queue_free()
		return
	game.desk.sound_page()
	var prefs=game.desk.prefs
	expect(prefs.status.text=="Changes save automatically","initial status")
	block(path+".stage")
	game.fixture=false
	prefs.sliders.Music.value=35
	game.fixture=true
	await process_frame
	await process_frame
	expect(game.config.pending and prefs.status.text.begins_with("Unsaved") and game.ui.result.text==Settings.UNSAVED,"slider failure updates status and warning")
	game.fixture=false
	prefs.buttons.Done.pressed.emit()
	game.fixture=true
	expect(game.mode=="title" and game.config.pending,"Done can leave with a pending change")
	game.fixture=false
	game.quit_game()
	game.fixture=true
	expect(game.mode=="save_problem" and not game.exiting,"quit offers a retry while the write is blocked")
	if game.mode=="save_problem":game.back.call()
	game.desk.sound_page()
	expect(prefs.status.text.begins_with("Unsaved"),"pending status persists on return")
	unblock(path+".stage")
	game.fixture=false
	prefs.buttons.Done.pressed.emit()
	game.fixture=true
	expect(not game.config.pending and game.mode=="title" and read_copy(path).get_value("mix","Music",0)==35,"Done retries after storage recovers")
	await check_drags(game,path)
	game.cues.shutdown()
	game.queue_free()
	for i in 4:await process_frame

func _initialize():
	if not OS.has_feature("editor") or not "--fixture" in OS.get_cmdline_user_args():
		printerr("FAIL requires an isolated editor fixture")
		quit(2)
		return
	prefs_folder="res://build/four/settings/%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_recursive_absolute(prefs_folder)!=OK:
		printerr("FAIL creating test directory")
		quit(2)
		return
	check_normal()
	check_types()
	check_torn()
	check_pending()
	check_interruption()
	if "--ui" in OS.get_cmdline_user_args():
		check_menu.call_deferred()
	else:_finish()

func check_menu():
	await check_page()
	_finish()

func _finish():
	print("PASS " if not failed else "FAIL ","settings verification, interrupted writes, voice retry and recovery ",count," checks, ",failed," failures")
	quit(1 if failed else 0)
