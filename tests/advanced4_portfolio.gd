extends "res://tests/portfolio3.gd"
## Career path, three real commissions and a keyboard / reduced motion check.
## All pointer presses pass through the root viewport, including double-clicks.

func snap(label:String):
	if errors:return
	var output:="parts/portfolio" if "--assembly" in OS.get_cmdline_user_args() else "advanced/portfolio"
	folder="res://build/four/"+output+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if label.begins_with("08_accepted") and capture:await frames(8)
	await super(label)
	if game.mode=="designs" and not errors:
		for caption in game.ui.modal.find_children("*","Label",true,false):
			var bounds:Rect2=caption.get_global_rect()
			expect(bounds.end.x<=585. and bounds.end.y<=660.,"copy clears live model "+caption.text)
			if caption.get_parent() is Button:
				expect(caption.get_parent().get_global_rect().encloses(bounds),"brief contains each quote "+caption.text)
	if label!="04_open" or errors:return
	var desk=game.portfolio
	var model=desk.table
	var old_motion:bool=game.reduced
	game.reduced=true
	var from:=Vector2(970,299)
	var to:=Vector2(850,375)
	await click(from,to)
	expect(model.angle>1. and model.height>.4,"drag changes both axes with reduced motion")
	var e:=InputEventMouseButton.new()
	e.position=to
	e.global_position=to
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.double_click=true
	root.push_input(e,true)
	mouse(to,false)
	await frames(4)
	expect(is_equal_approx(model.angle,.78) and is_equal_approx(model.height,.31),"double click restores exact camera pose")
	if errors:return
	expect(model.has_focus(),"pointer focuses camera")
	await key(KEY_LEFT)
	await key(KEY_UP)
	expect(model.angle!=.78 and model.height>.31,"arrows rotate and elevate")
	await key(KEY_HOME)
	expect(is_equal_approx(model.angle,.78) and is_equal_approx(model.height,.31),"Home restores pose")
	await super("04_reset")
	await key(KEY_TAB)
	expect(desk.index==0 and model.index==0,"Tab reaches first brief")
	await key(KEY_DOWN)
	expect(desk.index==1 and model.index==1,"Down previews next model")
	expect(is_equal_approx(model.exposure,.16),"reduced motion uses the resting state immediately")
	await super("04_second")
	await key(KEY_DOWN)
	expect(desk.index==2 and model.index==2,"keyboard previews all models")
	for part in [model.form.chip,model.form.drive,model.form.sink,model.form.memory,model.form.system_board]:
		expect(part.transform.is_equal_approx(Transform3D.IDENTITY),"no detached parts on portfolio turntable")
	await key(KEY_RIGHT)
	expect(model.has_focus(),"Right reaches turntable")
	game.reduced=old_motion
