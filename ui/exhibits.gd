extends Control
## Optional hands-on activities, reached only from the four vintage objects.
## The cabinet does not insert a repair, spend money or advance the day.
const Lab=preload("res://ui/exhibits_sim.gd")
const Models=preload("res://ui/exhibits_models.gd")
const Diagram=preload("res://ui/exhibits_art.gd")
const Home=preload("res://garage/home.gd")
const OPEN:={"compact":"Tune the picture","pocket":"Play Pine Post","circuit":"Trace a circuit","fan":"Run the fan"}
const GOALS:=[
	"Match both clocks to the mint reference marks. Hold a steady picture for a moment.",
	"Filter out extra taps from a worn switch. Keep both test presses, then deliver the chip to the mailbox.",
	"Check a good span, isolate the open joint and fit a link. Retest the full path from A to E.",
	"Run a 9 W load for two seconds. Keep the unit at or below 69 °C and 32 dB."
]
const SUBJECT:=["Signal timing","Switch bounce","Continuity","Airflow and load"]
const ALT:=["Try another signal","Try another route","Try another break","Run again"]
const Interface=preload("res://ui/interface.gd")
var sim=Lab.new()
var g
var ui:Interface
var hardware
var ink
var status:Label
var comment:Label
var action:Button
var wipe:Button
var restart:Button
var next:Button
var values:=[]
var controls:Array[Button]=[]
var dragging:=""
var origin:=Vector2.ZERO
var prev:=Vector2.ZERO
var initial:=0
var cue_gap:=0.
var latest:=-1
var refresh:=0.

func open(game,id:String,back_to:Callable):
	if game.mode!="panel" or not game.life.props.things.has(id) or not game.life.props.accessible(id) or not sim.configure(id,0):
		queue_free()
		return
	g=game
	ui=g.ui
	name="CabinetExperiment"
	g.page("Cabinet    /    "+Home.THINGS[id],Lab.LABEL[sim.index],-1,448)
	g.mode="exhibits"
	g.back=back_to
	ui.body.add_theme_constant_override("separation",10)
	var shade=ui.plate(ui.modal,0,0,1280,720,Color("061919ed"),0)
	ui.modal.move_child(shade,1)
	ui.modal.add_child(self)
	ui.rect(self,509,45,730,630)
	mouse_filter=MOUSE_FILTER_STOP
	hardware=Models.new()
	add_child(hardware)
	hardware.setup(g.life.props.things[id].model.mesh,id)
	ink=Diagram.new()
	add_child(ink)
	ink.setup(self)
	mouse_exited.connect(func():ink.hover="";ink.queue_redraw())
	ui.line(GOALS[sim.index],17,ui.SUB)
	ui.rule()
	match sim.id:
		"compact":
			dial("Line clock",0)
			dial("Frame clock",1)
		"pocket":
			dial("Debounce window",0)
			var row=ui.row()
			action=ui.small_button(row,"A    Test pair   [Z]",use_key.bind(4),true)
			controls.append(action)
			controls.append(ui.small_button(row,"B    Return courier   [X]",use_key.bind(5)))
		"circuit":
			ui.line("Measurements    ·    Newest first",17,ui.INK,ui.medium)
			for i in 3:values.append(ui.line("—",17,ui.GREEN,ui.mono))
			action=ui.slim("Fit link across selection",patch,true)
			controls.append(action)
		"fan":
			dial("Fan speed",0)
			var row=ui.row()
			action=ui.small_button(row,"Apply 9 W",power,true)
			controls.append(action)
			wipe=ui.small_button(row,"Clear one vent",dust)
			controls.append(wipe)
	var box:=ui.card(ui.body,ui.PALE,15)
	status=ui.text_block(box,"",14,ui.GREEN,ui.tracked)
	comment=ui.text_block(box,"",17,ui.CREAM,ui.normal)
	comment.custom_minimum_size.y=79
	var again=ui.row()
	restart=ui.small_button(again,"Reset",repeat.bind(false))
	next=ui.small_button(again,ALT[sim.index],repeat.bind(true),true)
	var exits=ui.row()
	for b in [ui.small_button(exits,"Back to the object",g.navigate(back_to)),ui.small_button(exits,g.back_label(),g.navigate(g.walk))]:
		b.add_theme_stylebox_override("normal",ui.style(Color.TRANSPARENT,8))
		b.add_theme_color_override("font_color",ui.SUB)
	g.cues.play("lab_enter")
	_refresh()

func dial(title:String,i:int):
	var head=ui.row()
	var title_line:=ui.text_block(head,title,17,ui.INK,ui.medium)
	title_line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var value:=ui.text_block(head,"",18,ui.GREEN,ui.mono)
	value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	values.append(value)
	var row=ui.row()
	controls.append(ui.small_button(row,"−   Lower",step.bind(i,-1)))
	controls.append(ui.small_button(row,"+   Raise",step.bind(i,1)))

func _focus_ok()->bool:
	return is_inside_tree() and is_instance_valid(g) and g.mode=="exhibits" and g.active_window and not g.exiting

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		dragging=""
		if is_instance_valid(ink):
			ink.hover=""
			ink.queue_redraw()

func _input(e:InputEvent):
	if not _focus_ok() or not e is InputEventKey or e.echo or not e.pressed or sim.done:return
	var keycode:int=e.physical_keycode if e.physical_keycode else e.keycode
	if sim.id=="pocket":
		var key_id:=[KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_Z,KEY_X].find(keycode)
		if key_id<0:return
		use_key(key_id)
	elif sim.id=="circuit" and keycode>=KEY_1 and keycode<=KEY_5:
		changed(sim.pad(keycode-KEY_1))
	else:return
	get_viewport().set_input_as_handled()

func step(i:int,amount:int):
	if _focus_ok():changed(sim.set_dial(i,sim.dials[i]+amount))

func use_key(i:int):
	if _focus_ok():changed(sim.key(i))

func power():
	if _focus_ok():changed(sim.power())

func patch():
	if _focus_ok():changed(sim.patch())

func dust():
	if not _focus_ok():return
	for i in Lab.VENTS:
		if sim.clogged(i):
			changed(sim.clear_vent(i))
			return

func repeat(new_profile:bool):
	if not _focus_ok():return
	dragging=""
	sim.configure(sim.id,(sim.profile+int(new_profile))%4)
	changed("reset")
	# The action that started the next setup is hidden after a success.
	if new_profile:
		if action and not action.disabled:action.grab_focus()
		else:restart.grab_focus()

func _sweep(a:Vector2,b:Vector2):
	for i in Lab.VENTS:
		if not sim.clogged(i):continue
		var bar:Rect2=ink.zones["vent"+str(i)]
		var closest:=Geometry2D.get_closest_point_to_segment(bar.get_center(),a,b) if a!=b else a
		if bar.has_point(closest) or bar.has_point(b) or Geometry2D.segment_intersects_segment(a,b,bar.position+Vector2(0,bar.size.y*.5),bar.end-Vector2(0,bar.size.y*.5))!=null:
			changed(sim.clear_vent(i))

func _gui_input(e):
	if not _focus_ok() or sim.done:return
	if not (e is InputEventMouseButton or e is InputEventMouseMotion):return
	var point:Vector2=e.position
	var key:String=ink.hit(point)
	if ink.hover!=key:
		ink.hover=key
		ink.queue_redraw()
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if key or dragging else CURSOR_ARROW
	if e is InputEventMouseMotion:
		if not dragging:return
		if Input.MOUSE_MODE_CAPTURED==Input.mouse_mode or (e.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:
			dragging=""
			return
		if dragging.begins_with("dial"):
			var n:=roundi((origin.y-point.y+point.x-origin.x)/12.)
			changed(sim.set_dial(int(dragging.right(1)),initial+n))
		elif dragging.begins_with("vent"):_sweep(prev,point)
		elif dragging.begins_with("pad"):
			ink.tip=point
			ink.queue_redraw()
		elif dragging=="slider":changed(sim.set_dial(0,ink.slider_step(point)))
		prev=point
		accept_event()
		return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed and (key.begins_with("dial") or key=="slider"):
		if not dragging:step(0 if key=="slider" else int(key.right(1)),1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
		accept_event()
		return
	if e.button_index!=MOUSE_BUTTON_LEFT:return
	accept_event()
	if e.pressed:
		if dragging or not key:return
		dragging=key
		origin=point
		prev=point
		if key.begins_with("dial"):initial=sim.dials[int(key.right(1))]
		elif key.begins_with("key"):use_key(int(key.right(1)))
		elif key.begins_with("vent"):_sweep(point,point)
		elif key.begins_with("pad"):
			ink.tip=point
			ink.queue_redraw()
		elif key=="slider":changed(sim.set_dial(0,ink.slider_step(point)))
	else:
		var was:=dragging
		dragging=""
		if was==key and key=="load":power()
		elif was==key and key.begins_with("link"):patch()
		elif was.begins_with("pad") and key.begins_with("pad"):
			if was==key:changed(sim.pad(int(key.right(1))))
			else:changed(sim.probe(int(was.right(1)),int(key.right(1))))
		ink.queue_redraw()

func changed(cue:String):
	if not cue:return
	if cue not in ["swab","toggle"] or cue_gap<=0.:
		g.cues.play(cue)
		cue_gap=.062
	_refresh()

func _refresh():
	latest=sim.change
	if sim.done:
		dragging=""
		ink.hover=""
		mouse_default_cursor_shape=CURSOR_ARROW
	for b in controls:b.disabled=sim.done
	restart.disabled=sim.done
	restart.visible=not sim.done
	next.disabled=not sim.done
	next.visible=sim.done
	status.text=("COMPLETE" if sim.done else "CHECK" if sim.warn else SUBJECT[sim.index].to_upper())+"   ·   %d / 4"%(sim.profile+1)
	status.add_theme_color_override("font_color",ui.RUST if sim.warn else ui.GREEN)
	comment.text=sim.message
	match sim.id:
		"compact":
			for i in 2:values[i].text=sim.clock(i)
		"pocket":values[0].text=str(sim.dials[0])+" ms"
		"circuit":
			for i in values.size():
				var line:Label=values[i]
				if i>=sim.readings.size():
					line.text="—"
					line.add_theme_color_override("font_color",ui.SUB)
					continue
				var v:Dictionary=sim.readings[i]
				line.text="%s  —  %s      %s"%[Lab.PADS[v.a],Lab.PADS[v.b],v.text]+("    open" if v.ol else "")
				line.add_theme_color_override("font_color",ui.RUST if v.ol else ui.GREEN)
			action.disabled=sim.patched or sim.readings.is_empty()
			action.text="Link fitted" if sim.patched else "Fit link across selection"
		"fan":
			values[0].text=str(sim.speed())+"%"
			action.text="Switch to idle" if sim.loaded else "Apply 9 W"
			wipe.disabled=sim.done or not sim.filter_mask
			wipe.text="Clear one vent" if sim.filter_mask else "Grille clean"
	for b in controls:b.mouse_default_cursor_shape=CURSOR_ARROW if b.disabled else CURSOR_POINTING_HAND
	if sim.done:next.grab_focus()
	ink.queue_redraw()
	hardware.update_visual(sim,g.reduced)

func _process(dt):
	if not _focus_ok():return
	cue_gap=maxf(.0,cue_gap-dt)
	var cue:String=sim.advance(dt)
	if cue:changed(cue)
	elif latest!=sim.change:_refresh()
	var moving:bool=not g.reduced
	if moving and (sim.id=="fan" or sim.id=="compact" and not sim.in_sync()):hardware.update_visual(sim,false)
	refresh-=dt
	if refresh<=0.:
		refresh=.083 if g.reduced else .032
		ink.queue_redraw()

func _draw():
	draw_style_box(ui.style(ui.SURFACE,16),Rect2(Vector2.ZERO,size))
	var mat:=ui.style(ui.PALE,11)
	mat.set_border_width_all(1)
	mat.border_color=Color("94c9ab40")
	draw_style_box(mat,Rect2(14,62,702,498))
	for i in range(36,711,30):
		draw_line(Vector2(i,63),Vector2(i,559),Color("c1ecce13"))
	for i in range(82,555,30):
		draw_line(Vector2(15,i),Vector2(715,i),Color("c1ecce13"))
	for j in 8:
		var d:Vector2=[Vector2(222,48),Vector2(151,41),Vector2(264,35),Vector2(204,34)][sim.index]
		var at:Vector2=[Vector2(239,516),Vector2(211,539),Vector2(372,531),Vector2(238,418)][sim.index]
		draw_set_transform(at,0.,d+Vector2.ONE*(4-j*3))
		draw_circle(Vector2.ZERO,1.,Color("000c0b17"))
	draw_set_transform(Vector2.ZERO)
