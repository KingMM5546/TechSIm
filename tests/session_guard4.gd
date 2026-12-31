extends SceneTree
## Run only through build/playtest/run.ps1 with -- --fixture. The outer
## harness can keep a real Windows handle open in its own disposable folder.
const Guard=preload("res://service/session_guard.gd")
const Opening=preload("res://ui/opening.tscn")
var checks:=0
var failures:=0
var capture:=false

func _initialize():
	var profile:=ProjectSettings.globalize_path("res://build/four/editor-test-profile").simplify_path().to_lower()
	var data:=OS.get_user_data_dir().simplify_path().to_lower()
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture") or not data.begins_with(profile+"/"):
		quit(2)
		return
	capture=OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name()!="headless"
	run.call_deferred()

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func _compete(ready:Semaphore,gate:Semaphore,session:Guard,path:String)->Error:
	ready.post()
	gate.wait()
	return session.acquire(path)

func races(profile:String):
	var simultaneous_waits:=0
	for iteration in 48:
		var a:=Guard.new()
		var b:=Guard.new()
		var first:=Thread.new()
		var second:=Thread.new()
		var ready:=Semaphore.new()
		var gate:=Semaphore.new()
		var start_a:=first.start(_compete.bind(ready,gate,a,profile))
		var start_b:=second.start(_compete.bind(ready,gate,b,profile))
		if start_a==OK:ready.wait()
		if start_b==OK:ready.wait()
		gate.post()
		gate.post()
		var result_a:int=first.wait_to_finish() if start_a==OK else start_a
		var result_b:int=second.wait_to_finish() if start_b==OK else start_b
		check(result_a in [OK,ERR_ALREADY_IN_USE] and result_b in [OK,ERR_ALREADY_IN_USE],"racing outcomes %d"%iteration)
		check(result_a!=OK or result_b!=OK,"two simultaneous contenders never both own the profile")
		if result_a!=OK and result_b!=OK:simultaneous_waits+=1
		a.release()
		b.release()
		check(a.acquire(profile)==OK,"retry always succeeds after both contenders release")
		a.release()
	print("48 simultaneous acquisitions, both waited ",simultaneous_waits," times")

func profile_checks():
	var profile:="user://guard4_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(profile)!=OK:
		check(false,"create disposable profile")
		return
	var a:=Guard.new()
	var b:=Guard.new()
	var c:=Guard.new()
	var second:=profile.path_join("independent")
	check(b.acquire(second)!=OK,"invalid folder fails closed")
	check(DirAccess.make_dir_absolute(second)==OK,"second profile")
	check(a.acquire(profile)==OK and a.acquire(profile)==OK,"first session is idempotent")
	check(b.acquire(profile)==ERR_ALREADY_IN_USE,"a second session is blocked")
	b.release()
	b.release()
	check(b.acquire(profile)==ERR_ALREADY_IN_USE,"a nonowner cannot unlock the owner")
	check(c.acquire(second)==OK,"independent profile is writable")
	c.release()
	a.release()
	a.release()
	check(b.acquire(profile)==OK,"retry after clean exit")
	b.release()
	races(profile)
	var lost:Guard=Guard.new()
	check(lost.acquire(profile)==OK,"live guard before unexpected loss")
	lost=null
	check(not DirAccess.get_files_at(profile).is_empty(),"abandoned marker remains after owner disappears")
	check(b.acquire(profile)==OK,"OS handle closes without explicit release")
	b.release()
	var abandoned:=profile.path_join("techsim-open.1234.5678.lock")
	var data:=FileAccess.open(abandoned,FileAccess.WRITE)
	data.store_string("do not delete")
	data.close()
	check(a.acquire(profile)!=OK and FileAccess.get_file_as_string(abandoned)=="do not delete","unexpected marker data is preserved")
	DirAccess.remove_absolute(abandoned)
	var unrelated:=profile.path_join("techsim-open.backup.lock")
	data=FileAccess.open(unrelated,FileAccess.WRITE)
	data.store_string("keep")
	data.close()
	data=FileAccess.open(abandoned,FileAccess.WRITE)
	check(a.acquire(profile)==ERR_ALREADY_IN_USE,"held file blocks even without a guard object")
	data.close()
	check(a.acquire(profile)==OK and not FileAccess.file_exists(abandoned),"abandoned empty marker reclaimed")
	check(b.acquire(profile)==ERR_ALREADY_IN_USE,"fresh owner remains protected after stale recovery")
	a.release()
	check(FileAccess.get_file_as_string(unrelated)=="keep","never remove unrelated files")
	DirAccess.remove_absolute(unrelated)
	check(DirAccess.remove_absolute(second)==OK and DirAccess.remove_absolute(profile)==OK,"guards leave no active markers")
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--foreign="):continue
		var pid:=arg.trim_prefix("--foreign=")
		if not pid.is_valid_int() or pid.to_int()<=0:
			check(false,"foreign process ID")
			return
		var folder:="user://guard4_foreign_"+pid
		check(b.acquire(folder)==ERR_ALREADY_IN_USE,"another Windows process holds the profile")
		print("external process pid ",pid," held through acquisition")

func key(code:int):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func click(at:Vector2):
	var move:=InputEventMouseMotion.new()
	move.position=at
	move.global_position=at
	root.push_input(move,true)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=at
		e.global_position=at
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=pressed
		root.push_input(e,true)

func snapshot(name:String):
	if not capture:return
	await RenderingServer.frame_post_draw
	var frame:=Engine.get_process_frames()
	var elapsed:=Time.get_ticks_usec()
	var image:=root.get_texture().get_image()
	check(image.save_png("res://build/four/lock/"+name+".png")==OK,"saved "+name)
	print(name," drawn at process frame ",frame," usec ",elapsed)

func run():
	profile_checks()
	if failures:
		quit(1)
		return
	var owner:=Guard.new()
	check(owner.acquire()==OK,"ordinary first launch")
	var opening=Opening.instantiate()
	root.add_child(opening)
	current_scene=opening
	check(opening.waiting and not root.has_meta("workshop_session"),"editor fixture bypass")
	# Exercise the ordinary entry point in the redirected fixture before a
	# frame can run. Neither this test nor the guard overrides OS.get_user_data_dir().
	opening.waiting=false
	opening._try_open()
	for _frame in 3:await process_frame
	check(not opening.waiting and not opening.started and opening.loader.cache.is_empty(),"no load while blocked")
	var retry:=opening.get_node_or_null("Retry") as Button
	var leave:=opening.get_node_or_null("Quit") as Button
	if not retry or not leave:
		check(false,"duplicate offers Retry and Quit")
		quit(1)
		return
	check(retry.has_focus(),"Retry has initial focus")
	for button in [retry,leave]:
		check(button.get_global_rect().size.y>=44. and Rect2(0,0,1280,720).encloses(button.get_global_rect()),"usable target "+button.name)
	await snapshot("already-open")
	key(KEY_RIGHT)
	check(leave.has_focus(),"right selects Quit")
	await snapshot("quit-focus")
	key(KEY_LEFT)
	check(retry.has_focus(),"left selects Retry")
	var frame:=Engine.get_process_frames()
	var start:=Time.get_ticks_usec()
	key(KEY_ENTER)
	print("blocked retry at process frame ",frame," state usec ",Time.get_ticks_usec()-start)
	check(not opening.waiting and not root.has_meta("workshop_session"),"keyboard retry still blocked")
	await snapshot("still-open")
	await process_frame
	check(opening.loader.cache.is_empty(),"blocked retry pumps zero assets")
	if OS.get_cmdline_user_args().has("--quit-check"):
		check(failures==0,"quit test prerequisites")
		if failures:quit(1);return
		root.tree_exiting.connect(owner.release,CONNECT_ONE_SHOT)
		print("PASS ",checks," checks before Quit")
		click(leave.get_global_rect().get_center())
		await process_frame
		check(false,"Quit must close the blocked game")
		quit(1)
		return
	owner.release()
	frame=Engine.get_process_frames()
	start=Time.get_ticks_usec()
	click(retry.get_global_rect().get_center())
	print("mouse retry at process frame ",frame," event usec ",start," state usec ",Time.get_ticks_usec()-start)
	check(opening.waiting and root.has_meta("workshop_session"),"mouse retry opens in the same input event")
	check(not leave.is_visible_in_tree() and not retry.is_visible_in_tree(),"old buttons immediately hidden")
	await snapshot("retry-loader")
	# A background reader uses elapsed time even with an accelerated
	# renderer. The test must allow real IO and not spin on a frame count.
	var deadline:=Time.get_ticks_msec()+90000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if DisplayServer.get_name()=="headless":OS.delay_msec(5)
		if current_scene and current_scene!=opening:break
	if not current_scene or current_scene==opening:
		check(false,"opening switches to the workshop")
		quit(1)
		return
	var game=current_scene
	check(game.fixture and game.mode=="title","playable title after retry")
	check(owner.acquire()==ERR_ALREADY_IN_USE,"opening scene exit does not release the profile")
	await snapshot("retry-menu")
	game.cues.shutdown()
	game.queue_free()
	for _frame in 4:await process_frame
	if not failures:print("PASS ",checks," session ownership checks")
	quit(1 if failures else 0)
