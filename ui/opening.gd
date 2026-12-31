extends Control
## Keep the title visible during loading and first-use graphics preparation.
const Dusk=preload("res://ui/dusk.gd")
const Queue=preload("res://service/load_queue.gd")
const Guard=preload("res://service/session_guard.gd")
const Lighting=preload("res://service/prepare_lighting.gd")
const Settings=preload("res://service/settings.gd")
var loader:=Queue.new()
var lighting:Lighting
var lit:=0.
var screen:Dusk
var progress:Control
var small:=SystemFont.new()
var started:=false
var waiting:=false
var finish:=false
var issue:=false
var stopping:=false
var blocked:=OK
var repeated:=false
var retry:Button
var leave:Button

func _ready():
	var fixture:=OS.get_cmdline_user_args().has("--fixture")
	if not OS.has_feature("editor") and (fixture or OS.get_cmdline_args().has("--fixture")):
		get_tree().quit(2)
		return
	get_tree().auto_accept_quit=false
	small.font_names=["Segoe UI","Arial"]
	small.font_weight=600
	screen=Dusk.new()
	progress=Control.new()
	add_child(screen)
	add_child(progress)
	progress.size=Vector2(1280,720)
	progress.draw.connect(_status)
	if fixture:waiting=true
	else:_try_open()

func _try_open():
	if waiting or started:return
	var session:=Guard.new()
	var result:=session.acquire()
	repeated=result==blocked
	blocked=result
	progress.queue_redraw()
	if result!=OK:
		screen.still=true
		screen.set_process(false)
		if not retry:
			retry=_action("Retry",585.,_try_open)
			leave=_action("Quit",695.,get_tree().quit)
			retry.grab_focus()
		print("TechSim • Already open" if result==ERR_ALREADY_IN_USE else "TechSim • Unable to open save folder")
		return
	# The loader exits during the scene change. Keep ownership on the root
	# until the workshop and all its children have finished shutting down.
	var root:=get_tree().root
	root.set_meta("workshop_session",session)
	root.tree_exiting.connect(session.release,CONNECT_ONE_SHOT)
	if retry:
		for button in [retry,leave]:
			button.hide()
			button.queue_free()
	screen.still=false
	var cfg:=Settings.new()
	if cfg.read():
		screen.still=cfg.get_value("play","reduced",false)==true
		if cfg.get_value("video","fullscreen",false):get_window().mode=Window.MODE_FULLSCREEN
	screen.set_process(not screen.still)
	waiting=true

func _action(label:String,center:float,action:Callable)->Button:
	var button:=Button.new()
	button.name=label
	button.text=label
	button.position=Vector2(center-46.,577.)
	button.size=Vector2(92.,58.)
	button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	button.add_theme_font_override("font",small)
	button.add_theme_font_size_override("font_size",22)
	button.add_theme_color_override("font_color",Dusk.IVORY)
	for style in ["hover","pressed","focus"]:
		button.add_theme_color_override("font_"+style+"_color",Dusk.MINT)
	for style in ["normal","hover","pressed"]:
		button.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	var focus:=StyleBoxFlat.new()
	focus.draw_center=false
	focus.border_width_bottom=3
	focus.border_color=Dusk.MINT
	button.add_theme_stylebox_override("focus",focus)
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(action)
	add_child(button)
	return button

func _status():
	if blocked!=OK:
		var title:="Already open"
		var tip:="Close the other TechSim window, then choose Retry."
		if repeated:tip="TechSim is still running. Close the other window before retrying."
		if blocked!=ERR_ALREADY_IN_USE:
			title="Couldn’t open your save folder"
			tip="Check that the folder is writable, then choose Retry."
		progress.draw_string(small,Vector2(0,554),title,HORIZONTAL_ALIGNMENT_CENTER,1280.,30,Dusk.IVORY)
		progress.draw_string(small,Vector2(0,676),tip,HORIZONTAL_ALIGNMENT_CENTER,1280.,17,Dusk.AIR)
		return
	var words:="Opening the workshop"
	if finish or lit>=.75:words="Setting up the bench"
	elif lit>0.:words="Lighting the workshop"
	if issue:
		progress.draw_string(small,Vector2(0,618),"Unable to read the game files. Press Esc to quit.",HORIZONTAL_ALIGNMENT_CENTER,1280.,18,Dusk.IVORY)
		return
	progress.draw_string(small,Vector2(0,614),words,HORIZONTAL_ALIGNMENT_CENTER,1280.,17,Dusk.IVORY)
	progress.draw_rect(Rect2(513,637,254,3),Color("d1efd432"))
	var fraction:=loader.amount()*.53+lit*.47 if is_instance_valid(lighting) or lit>0. else loader.amount()
	if fraction>0.:progress.draw_rect(Rect2(513,637,254*fraction,3),Dusk.MINT)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		stopping=true

func _exit_tree():
	loader.finish_pending()

func _process(_dt):
	if stopping:
		# Keep rendering until the current request has returned. Do not
		# issue another one or enter the workshop after a window close.
		if not loader.running():get_tree().quit()
		return
	if not waiting:return
	if not started:
		started=true
		if DisplayServer.get_name()!="headless":
			lighting=Lighting.new()
			lighting.setup(self)
		return
	if finish:
		waiting=false
		get_tree().root.set_meta("workshop_cache",[loader.cache,loader.effects])
		_switch.call_deferred(loader.scene)
		return
	loader.pump()
	if loader.error:
		waiting=false
		issue=true
	elif is_instance_valid(lighting):
		var done:=lighting.pump(loader)
		lit=lighting.amount
		if done:
			lighting.free()
			lighting=null
	finish=loader.scene!=null and not is_instance_valid(lighting)
	progress.queue_redraw()

func _switch(packed:PackedScene):
	if stopping:return
	if packed and get_tree().change_scene_to_packed(packed)==OK:return
	issue=true
	progress.queue_redraw()

func _input(e):
	if e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed:
		if issue:get_tree().quit(1)
		elif blocked!=OK:get_tree().quit()
