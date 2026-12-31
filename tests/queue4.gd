extends SceneTree
## The real opening screen under a private editor profile. Force a native
## close during IO, verify the last owner can leave without issuing more.
const Opening=preload("res://ui/opening.tscn")
const Queue=preload("res://service/load_queue.gd")
var opening
var last_count:=-1
var closing:=0
var moved_away:=false
var last_lit:=0.
var observed:=0.
var watched:={}
const PHASES={"--light-close":"FURNITURE","--bench-close":"TOOLS","--meter-close":"DONE"}

func fingerprint()->Dictionary:
	var snapshot:={}
	for name in ["build2_test.save","build2_test.save.bak","build2_test.save.tmp"]:
		if FileAccess.file_exists("user://"+name):
			snapshot[name]=FileAccess.get_sha256("user://"+name)
	return snapshot

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	begin.call_deferred()

func begin():
	watched=fingerprint()
	opening=Opening.instantiate()
	root.add_child(opening)
	current_scene=opening
	var opts:=OS.get_cmdline_user_args()
	var early:="--early" in opts
	var in_script:="--script-load" in opts
	var until:=""
	for flag in PHASES:
		if flag in opts:until=PHASES[flag]
	var headless:=DisplayServer.get_name()=="headless"
	var start:=Time.get_ticks_msec()
	var time:=start
	var slowest:=0
	var beats:=0
	var prior:=0.
	if "--single" in opts:opening.loader._parallel=false
	while Time.get_ticks_msec()-start<110000:
		await process_frame
		if DisplayServer.get_name()=="headless":OS.delay_msec(6)
		if not current_scene:continue
		if current_scene!=opening:
			if "--blur" in opts and not moved_away:break
			if until or root.has_meta("workshop_cache") or (not headless and observed!=1.):break
			if current_scene.front.play_art.size()!=3 or fingerprint()!=watched:break
			if root.find_child("PrepareLighting",true,false)!=null:break
			if not early and not in_script and current_scene.mode=="title" and current_scene.fixture:
				print("PASS opening ready in ",Time.get_ticks_msec()-start," ms | longest render interval ",slowest," ms | ",beats," active frames")
				current_scene.finish_quit()
				return
			break
		var q=opening.loader
		var now:=Time.get_ticks_msec()
		slowest=maxi(slowest,now-time)
		time=now
		if q.error or q.amount()<prior or q.amount()>1.:break
		prior=q.amount()
		if q.running():beats+=1
		if opening.lit<observed or opening.lit>1.:break
		observed=opening.lit
		var stop:bool=q.running() and (early or (in_script and q.cache.size()>=q.ITEMS.size()+3))
		if is_instance_valid(opening.lighting):
			var preview=opening.lighting
			if preview.process_mode!=Node.PROCESS_MODE_DISABLED or not preview.own_world_3d or not preview.gui_disable_input:break
			if "--blur" in opts and preview.shot==preview.Shot.CONTACT:
				preview.meter.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				if preview.meter.instruments.deck or preview.pad.r.casefile.before:break
				moved_away=true
			if until and preview.Shot[until]==preview.shot:stop=true
		if not closing and stop:
			last_lit=observed
			last_count=q.cache.size()
			closing=now
			opening.tree_exiting.connect(on_exit,CONNECT_ONE_SHOT)
			opening.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		if closing and (not opening.stopping or q.cache.size()!=last_count):break
	printerr("FAIL queue ",opts)
	quit(1)

func on_exit():
	if opening.loader.cache.size()!=last_count or not opening.stopping or not closing or opening.lit!=last_lit or watched!=fingerprint():
		printerr("FAIL unexpected switch on close")
		return
	print("PASS closed loading window after ",last_count," groups in ",Time.get_ticks_msec()-closing," ms | lighting ",last_lit)
