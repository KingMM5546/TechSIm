extends "res://ui/meters/trace_view.gd"
## An optional analysis of the tester's live analog and return outputs.
## This is an independent view. It can't diagnose, submit or sign off.
const Catalog=preload("res://shop/catalog.gd")
const Sweep=preload("res://bench/sweep.gd")
const PAGES=8
var page:=0
var initial:=0
var anchor:=Vector2.ZERO
var next_click:=0.
var ticket=""
var stage=""
var tab_index:=-1

func open(game):
	var b=game.bench
	if game.mode!="bench" or not b or not b.can_check("observe"):
		queue_free()
		return
	g=game
	ui=g.ui
	electrical=Sweep.new()
	electrical.connect_case(b.r)
	ticket=Catalog.MODEL[b.kind()]
	stage="RETEST" if b.r.stage=="test" else "INTAKE"
	game.overlay("wavebench","scope_in")
	g.back=close_scope
	ui.clear()
	ui.side_view=0
	ui.modal=self
	name="ServiceOscilloscope"
	mouse_filter=MOUSE_FILTER_STOP
	ui.add_child(self)
	ui.rect(self,0,0,1280,720)
	mouse_exited.connect(_leave)
	# Drawing once supplies the first frame's complete set of controls.
	queue_redraw()

func _leave():
	hot=""
	over_grid=false
	queue_redraw()

func lost_focus():
	give_up()
	_leave()

func give_up():
	down=""
	grip=-1
	dragging_lead=-1
	gripped=-1

func close_scope():
	if g.mode!="wavebench":return
	give_up()
	g.cues.play("scope_out")
	g.return_to_bench()

func _process(dt:float):
	if not g.active_window:return
	next_click-=dt
	elapsed+=dt
	if elapsed<.0333:return
	var rest:=elapsed
	elapsed=0.
	if not g.reduced:
		electrical.sweep(rest)
		if not electrical.paused:
			tick=fposmod(tick+rest*.46,1.)
			queue_redraw()

func _top():
	bar(0,0,1280,720,Color("081c1bf9"),0)
	bar(14,11,1252,695,Color("112e2a"),22)
	# A small etched trace identifies this instrument in the Tests tab too.
	bar(29,22,48,40,BRASS,9)
	draw_polyline(PackedVector2Array([Vector2(36,47),Vector2(43,47),Vector2(46,32),Vector2(51,53),Vector2(56,39),Vector2(61,47),Vector2(70,47)]),DARK,2.3,true)
	mark("Oscilloscope",91,52,248,29,ui.display_font,PALE)
	mono("DUAL TRACE   /   "+ticket.to_upper()+"   /   "+stage,351,49,460,JADE,16)
	button("reset","Reset",Rect2(856,21,127,40),false,true,16)
	button("exit","Return to Tests     Esc",Rect2(992,21,259,40),true,true,17)

func _channel(ch:int):
	var y:=357.+ch*46.
	var id:="pick"+str(ch)
	var active:bool=electrical.active==ch
	var r:=Rect2(884,y,350,42)
	entry[id]=r
	box(r,Color("183f37") if active else Color("26413c") if not (hot==id or focus_control==id) else Color("305449"),7)
	var color:Color=CHANNELS[ch]
	bar(892,y+6.,32.,30.,color if active else GLASS,6)
	center("AB"[ch],Vector2(908,y+26.),25.,GLASS if active else color,18)
	var title:String=electrical.NAMES[electrical.jack[ch]]
	mark(title,938,y+27.,101.,16,ui.heavy,PALE)
	var lohi:Vector2=electrical.limits(ch)
	var reading:="%.2f – %.2f V"%[lohi.x,lohi.y]
	if maxf(absf(lohi.x),absf(lohi.y))<.2:
		reading="%.0f – %.0f mV"%[lohi.x*1000.,lohi.y*1000.]
	mono(reading,1038,y+27.,180.,color,16,HORIZONTAL_ALIGNMENT_RIGHT)
	if active:bar(1225,y+7,4,28,color,2)

func _lesson()->Array:
	var ev:=PackedStringArray(electrical.models[0].events)
	match page:
		0:return ["Find your way","Choose A or B and click a jack. Drag up on a dial or scroll to turn it. Compare the lines, then return to Tests for your official readings."]
		1:return ["Follow the feed","Follow the 5 V source through J1, P1 and L1. Choose two adjacent jacks. A drop that starts between them narrows the search. C1 logic runs near 3.3 V."]
		2:return ["Read the grid","Each grid square spans one time division and one voltage division. Widen V/div if the lines hit the glass. Point anywhere on the grid to sample both signals."]
		3:return ["Catch the pulse","Set A to Return. In DC, try a rising trigger at 1.5 V. A stable crossing holds the signal still. WAIT means no matching crossing. Free run ignores the trigger."]
		4:return ["Read a frame","Return repeats every "+time_unit(electrical.period)+". After the tall sync pulse come three smaller events. Read them left to right.\n"+"   /   ".join(ev)]
		5:return ["Compare a trace","Reference adds dashed lines for a healthy unit under the same load. Start at the first place the signals differ. A dead feed can hide a second fault downstream."]
		6:return ["Reveal the ripple","Connect A and B to feed jacks. Choose AC to remove the average voltage. Turn V/div down to 50 mV and check for a dip halfway between two pulses."]
		_:return ["Measure a gap","Freeze a trace. Turn on Cursors and drag 1 and 2 to two rising edges. Δt measures the gap. On consecutive matching pulses, 1/Δt gives the frequency."]

func _study():
	bar(884,457,350,215,Color("f6ebd3"),11)
	var words:=_lesson()
	mono("FIELD NOTES    /    %02d OF %02d"%[page+1,PAGES],899,482,226,TEAL,14)
	button("prev","‹",Rect2(1136,464,40,35),false,true,23)
	button("next","›",Rect2(1183,464,40,35),false,true,23)
	mark(words[0],899,521.,320,21,ui.display_font,DARK)
	var baseline:=547.
	for paragraph in words[1].split("\n"):
		var line:=""
		for word in paragraph.split(" ",false):
			var next:String=word if not line else line+" "+word
			if ui.normal.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>319.:
				mark(line,899.,baseline,320.,16,ui.normal,DARK)
				baseline+=21.
				line=word
			else:line=next
		if line:
			mark(line,899.,baseline,320.,16,ui.normal,DARK)
			baseline+=21.
	if baseline>683. and not words[0] in metric_errors:metric_errors.append(words[0])

func _controls():
	bar(864,75,390,621,Color("000b09af"),17)
	bar(864,73,390,618,Color("c4c4a8"),17)
	bar(866,74,386,613,Color("e1dcc7"),16)
	bar(871,80,376,601,Color("eae5d2"),14)
	for p in [Vector2(879,89),Vector2(1239,89),Vector2(879,672),Vector2(1239,672)]:retaining_screw(p)
	button("hold","Run" if electrical.paused else "Freeze",Rect2(892,96,96,39),electrical.paused,false,16)
	button("ghost","Reference",Rect2(995,96,123,39),electrical.ghost,false,16)
	button("ruler","Cursors",Rect2(1125,96,101,39),electrical.rulers,false,16)
	button("ac","AC coupled" if electrical.ac else "DC coupled",Rect2(892,144,145,39),electrical.ac,false,16)
	button("trigger",["Free run","A  ·  Rising edge","A  ·  Falling edge"][electrical.slope],Rect2(1044,144,182,39),false,false,16)
	dial(0,"V / DIV",units(electrical.scale_v()))
	dial(1,"TIME / DIV",time_unit(electrical.span_ms()*.1))
	dial(2,"TRIGGER",units(electrical.trigger))
	draw_line(Vector2(893,347),Vector2(1222,347),Color("b6b699"),1.)
	_channel(0)
	_channel(1)
	_study()

func _draw():
	if not is_instance_valid(g):return
	entry.clear()
	_top()
	glass()
	_controls()
	strip()
	if focus_control in entry:
		var frame:=Rect2(entry[focus_control]).grow(2.)
		draw_rect(frame,GLASS,false,4.)
		draw_rect(frame,BRASS,false,2.)

func find_control(pt:Vector2)->String:
	if electrical.rulers and GRID.grow(4.).has_point(pt):return "cursor"
	for id in entry:
		if entry[id].has_point(pt):return id
	return ""

func _click_tone():
	if next_click>0.:return
	next_click=.055
	g.cues.play("volume")

func turn(code:int,n:int):
	if code<0 or code>2:return
	var before:int=electrical.position(code)
	electrical.dial(code,n)
	if before!=electrical.position(code):_click_tone()
	queue_redraw()

func advance(id:String):
	if not g.active_window or g.mode!="wavebench":return
	if id=="exit":
		close_scope()
		return
	var cue:="toggle"
	match id:
		"reset":
			electrical.reset()
			page=0
			cue="align"
		"hold":
			electrical.paused=not electrical.paused
			cue="sample" if electrical.paused else "toggle"
		"ghost":
			electrical.ghost=not electrical.ghost
			cue="sample_buttons"
		"ruler":electrical.rulers=not electrical.rulers
		"ac":electrical.set_ac(not electrical.ac)
		"trigger":
			electrical.slope=(electrical.slope+1)%3
			electrical.refresh()
		"next","prev":
			page=posmod(page+(1 if id=="next" else -1),PAGES)
			cue="notes"
		_:
			if id.begins_with("pick") or id.begins_with("port"):
				electrical.active=int(id.right(1))
				cue="sample_left" if not electrical.active else "sample_right"
			elif id.begins_with("jack"):
				electrical.adjust_lead(electrical.active,int(id.right(1)))
				cue="probe_live"
			elif id.begins_with("dial"):
				var d:=int(id.right(1))
				turn(d,electrical.position(d)+1)
				return
			else:return
	g.cues.play(cue)
	queue_redraw()

func _move(pt:Vector2):
	draw_pos=pt
	hot=find_control(pt)
	over_grid=GRID.has_point(pt)
	focus_control=""
	if gripped>=0:electrical.mark(gripped,(pt.x-GRID.position.x)/GRID.size.x)
	elif grip>=0:
		var delta:=pt-anchor
		var rate:=4. if grip==2 else 13.
		turn(grip,initial+roundi((delta.x-delta.y)/rate))
	if hot.begins_with("dial") or grip>=0:mouse_default_cursor_shape=CURSOR_VSIZE
	elif gripped>=0 or hot=="cursor":mouse_default_cursor_shape=CURSOR_HSIZE
	elif dragging_lead>=0:mouse_default_cursor_shape=CURSOR_DRAG
	elif hot:mouse_default_cursor_shape=CURSOR_POINTING_HAND
	elif over_grid:mouse_default_cursor_shape=CURSOR_CROSS
	else:mouse_default_cursor_shape=CURSOR_ARROW
	queue_redraw()

func _down(pt:Vector2):
	anchor=pt
	down=find_control(pt)
	if down.begins_with("dial"):
		grip=int(down.right(1))
		initial=electrical.position(grip)
	elif down=="cursor":
		var x:float=(pt.x-GRID.position.x)/GRID.size.x
		gripped=0 if absf(electrical.cursor[0]-x)<absf(electrical.cursor[1]-x) else 1
		electrical.mark(gripped,x)
	elif down.begins_with("port"):dragging_lead=int(down.right(1))
	elif down.begins_with("jack"):
		for ch in [electrical.active,1-electrical.active]:
			if pt.distance_to(center_pin(ch))<=18:
				dragging_lead=ch
				break

func _up(pt:Vector2):
	var id:=find_control(pt)
	var same:=down==id
	var lead:=dragging_lead
	var old_dial:=grip
	give_up()
	if lead>=0 and id.begins_with("jack") and pt.distance_to(anchor)>14.:
		electrical.active=lead
		advance(id)
	elif old_dial>=0 and same and pt.distance_to(anchor)<=3.:
		var step:=-1 if pt.x<CENTERS[old_dial].x else 1
		turn(old_dial,initial+step)
	elif same and old_dial<0:advance(id)

func _gui_input(e):
	if not g.active_window or g.mode!="wavebench":return
	if e is InputEventMouseMotion:_move(e.position)
	elif e is InputEventMouseButton:
		_move(e.position)
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:_down(e.position)
			else:_up(e.position)
		elif e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:give_up()
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			var d:=int(hot.right(1)) if hot.begins_with("dial") else 1 if over_grid else -1
			if d>=0:turn(d,electrical.position(d)+(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1))
	if is_inside_tree():accept_event()

func key(k:int,shift:bool):
	if k==KEY_ESCAPE:
		close_scope()
		return
	if k==KEY_TAB:
		var options:=entry.keys()
		if not options:return
		tab_index=posmod(tab_index+(-1 if shift else 1),options.size())
		focus_control=options[tab_index]
		queue_redraw()
	elif k in [KEY_ENTER,KEY_KP_ENTER] and focus_control:advance(focus_control)
	elif k in [KEY_LEFT,KEY_RIGHT] and focus_control.begins_with("dial"):
		var d:=int(focus_control.right(1))
		turn(d,electrical.position(d)+(1 if k==KEY_RIGHT else -1))
	elif k>=KEY_1 and k<=KEY_6:advance("jack"+str(k-KEY_1))
	elif k in [KEY_A,KEY_B]:advance("pick0" if k==KEY_A else "pick1")
	elif k==KEY_SPACE:advance("hold")
	elif k==KEY_R:advance("reset")
	elif k in [KEY_LEFT,KEY_RIGHT]:advance("next" if k==KEY_RIGHT else "prev")

