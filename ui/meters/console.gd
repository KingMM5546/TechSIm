extends "res://ui/meters/display.gd"
const InterfaceUI=preload("res://ui/interface.gd")
## Active case-file adapter. All durable state changes pass through Bench.
## Fixture controls live here only. Switching devices, losing focus or
## closing a test cannot commit a partial measurement.
const Diagnosis=preload("res://bench/diagnosis.gd")
const Catalog=preload("res://shop/catalog.gd")
const Hours=preload("res://ui/meters/after_hours.gd")
const Deck=preload("res://bench/live/deck.gd")
const Still=preload("res://bench/live/reference.gd")
const SignalHead=preload("res://bench/live/signals.gd")
const SystemHead=preload("res://bench/live/thermal.gd")
const BenchHead=preload("res://bench/live/fixture.gd")
const Actuators=preload("res://bench/live/inputs.gd")
const LiveStrip=preload("res://ui/meters/readout.gd")
const Fixture=preload("res://ui/meters/fixture.gd")
const SIZE=Vector2(500,498)
const TAB=Rect2(-118,178,118,52)
const ORDER=["supply","path","visual","response","load"]
const HEADINGS={"supply":"Supply voltage","path":"Continuity","visual":"Inspection","load":"Load bench"}
const RESPONSE={
	"pad":"Input map","handheld":"Stick center","arcade":"Stick gates","mouse":"Scroll encoder",
	"keyboard":"Keyboard matrix","synth":"Keybed monitor","reader":"Page controls",
	"camera":"Viewfinder","tv":"Panel patterns","router":"Range sweep","phone":"USB link",
	"tablet":"Pen grid","speaker":"Frequency sweep","radio":"FM dial","player":"Tape transport",
	"laptop":"Memory banks","mini":"Fan sensors","console":"Airflow sensors","pc":"Thermal map","gpu":"Frame pacing"}
const NOTES={
	"supply":"Compare the input and output rail.","path":"Check the isolated path and link.",
	"visual":"Inspect the edge, bus and local part.","load":"Watch the output under demand."}
const RESPONSE_GUIDE={
	"pad":"Press Power to check the link. Each stick has two axes and a click. Check for zero at rest. Compare − and + for weak rumble.",
	"handheld":"When you let go, both axes should settle at zero. A marker that keeps drifting without pressure is different from a missing direction.",
	"arcade":"Compare the lever’s position with the returned position. Each gate should register once. No gate should remain held after release.",
	"keyboard":"A working switch sends a press and a release. Compare the two ends of the long stabilizer. Watch which signals stay active after you lift your hand.",
	"mouse":"Each wheel step should return one pulse. Test both switches. Drag the palm crosshair into the ring and compare the sensor dot with the crosshair.",
	"synth":"Check the reference tone, then compare note-on and note-off across octaves. If alternate keys drop, repeat one pitch to test the voice cycle.",
	"tablet":"Compare the pen’s motion with the trail left on screen. Change the angle of your stroke and see whether a gap moves with your hand.",
	"reader":"Watch the page count. Use the touch surface and both switches to ask the display for a new page.",
	"camera":"Compare a stored reference frame with the live preview. They share a display but take different paths to it.",
	"tv":"Look for marks that repeat at the same position in different test patterns. Compare a grid with a solid field.",
	"phone":"The dock’s plug runs in a test cradle. Compare the data link at the center and both edges of its travel.",
	"router":"Compare gateway replies near, halfway and far. Signal normally weakens with distance. Check whether replies drop at the same point on a second pass.",
	"radio":"Compare the RF and audio meters at 91, 97 and 106 MHz. A strong carrier with silent output suggests the signal reached the tuner.",
	"speaker":"Sweep from low to high. Tap L/R to isolate each channel and repeat. Compare left and right at the same frequency. The display works with sound off.",
	"player":"Watch both reels under each transport setting. Their speeds can differ, but both should move under steady playback.",
	"laptop":"Each bank holds 8 GB. Check them separately, then together. F8 applies the same fan speed target to both sides. Compare the measured speeds.",
	"gpu":"Compare the measured frame rate with each preset as the fixture warms. A faster fan alone cannot tell you if the chip is cooling.",
	"pc":"Compare idle and loaded readings. The fan reports rotation. The core sensor reads inside the chip. The vane measures actual air. RAM checks both banks.",
	"console":"Compare fan speed with exhaust flow and junction temperature. Read all three before drawing a conclusion.",
	"mini":"The fan sensor reports revolutions per minute. Check the speed against chip temperature and exhaust before interpreting a low reading."}
const BOTTOM=Rect2(18,427,464,51)
const BACK=Rect2(18,427,126,51)
const SUBMIT=Rect2(153,427,329,51)
const EXIT=Rect2(443,8,44,40)
const REPORT_BOUNDS:=Rect2(-254.,0.,754.,498.)
const REPORT_BACK:=Rect2(-233.,427.,127.,51.)
const TYPE=Rect2(18,427,165,51)
const GUIDE=Rect2(18,427,217,51)
const GUIDE_MINI=Rect2(192,427,43,51)
const FIGURE:=Rect2(-736,20,708,458)
const FAIL_OPEN:=Rect2(171,427,311,51)
var meter:=Fixture.new()
var strip:=LiveStrip.new()
var deck:Deck
var preview:Deck
var reference:Still
var lead:=preload("res://ui/meters/lead.gd").new()
var screen:=""
var choice:=-1
var keyboard_live:=false
var failures:=""
var _facts_stamp:=""
var _facts:={}
var _revision:=""
var _order:=PackedInt32Array()
var _guide:=false
var _guide_plate:Texture2D
var _guide_device:=false
var _zoom:=false
var _pane:=""
var _entry:=0.
var _revisit:=""
var _launch_hint:=""

func build(container):
	attach(container)
	meter.attach(container)
	lead.attach(container)
	reset()

func reset():
	_drop_preview()
	if deck:
		deck.clear()
		deck=null
	screen=""
	choice=-1
	keyboard_live=false
	_guide=false
	_guide_plate=null
	_zoom=false
	meter.cancel()
	lead.reset()
	h.armed=""
	h.hover=""
	h.focus=""
	failures=""
	_revisit=""
	_launch_hint=""

func neutral():
	if deck:deck.panning=false
	meter.cancel()
	lead.reset()
	h.armed=""
	h.hover=""
	h.focus=""
	keyboard_live=false

func operating()->bool:
	return deck!=null and is_instance_valid(b) and b.dock_open

func linking()->bool:
	return operating() and meter.mode in ["connect","isolate"]

func _attach_link(id:String):
	_drop_preview()
	meter.prepare(id,{})
	deck=Deck.new()
	deck.begin(b,meter,lead)

func _camera_reference()->Still:
	if not is_instance_valid(reference):
		reference=Still.new()
		reference.start(b.get_tree())
	return reference

func release_picture():
	if is_instance_valid(reference):reference.release()
	reference=null

func _mount():
	_drop_preview()
	var driver
	if screen=="response":
		if meter.kind in meter.INPUT_DEVICES:driver=Actuators.new()
		elif meter.kind in meter.SIGNAL_DEVICES:
			driver=SignalHead.new()
			if meter.kind=="camera":driver.still=_camera_reference()
		else:driver=SystemHead.new()
	else:driver=BenchHead.new()
	deck=Deck.new()
	deck.begin(b,meter,driver)

func _drop_preview():
	if not preview:return
	preview.clear()
	preview=null

func _show_preview(dt:float):
	# Keep the real device face-up while comparing tests. A measurement
	# mounts a disposable working copy. Only leaving the dock returns the
	# player to the fastener side and the original workbench camera.
	if deck or now() not in ["list","report","done"]:
		_drop_preview()
		return
	if preview and not preview.valid(b,meter):_drop_preview()
	if not preview:
		preview=Deck.new()
		preview.begin(b,meter,lead,true)
	preview.fit_menu(screen=="report")
	preview.update(dt)

func active()->bool:
	return is_instance_valid(b) and b.r.has("casefile")

func now()->String:
	if not b.dock_open:return "tab"
	var stage:String=b.next_check()
	if stage!="observe":return stage
	return screen if screen else "list"

func update(dt:float):
	if reference and b.kind()!="camera":release_picture()
	elif b.dock_open and b.kind()=="camera":_camera_reference()
	if deck and (not deck.valid(b,meter) or not b.can_check(meter.mode)):reset()
	if not b.dock_open:
		_drop_preview()
		_pane=""
		h.self_modulate=Color.WHITE
		if screen or meter.pressed or h.armed and h.armed!="tab":reset()
		return
	if not deck and now() in ["connect","isolate"] and b.can_check(now()):_attach_link(now())
	_show_preview(dt)
	var pane_now:="plate" if _zoom else "guide" if _guide else now()
	if _pane!=pane_now:
		_entry=0.
		_pane=pane_now
	_entry=1. if b.reduced else move_toward(_entry,1.,dt*6.8)
	h.self_modulate=Color(1.,1.,1.,.79+.21*smoothstep(0.,1.,_entry))
	if not b.reduced:time+=dt
	if screen in ORDER and not _guide:meter.update(dt)
	if deck and not _guide:deck.update(dt)

func heading(id:String)->String:
	return RESPONSE.get(b.kind(),"Response") if id=="response" else HEADINGS.get(id,"Tests")

func _can_reopen()->bool:
	return b.r.stage=="test" and not b.complete() and b.r.casefile.after.values().has(true)

func regions()->Dictionary:
	var ids:={"tab":Rect2(399,9,46,40)}
	if not b.dock_open:return {"tab":TAB}
	if operating() and not _guide:
		var visible_ids:=strip.regions(meter)
		visible_ids.merge(deck.targets(h.position))
		return visible_ids
	ids.close=EXIT
	match now():
		"connect","isolate":
			ids[b.next_check()]=BOTTOM
			ids.lead=lead.bounds()
		"done":ids.done=BOTTOM
		"missing","":ids.back=BOTTOM
		"list":
			ids.waveform=Rect2(335,56,147,42)
			for i in ORDER.size():
				ids[ORDER[i]]=Rect2(18.,109.+i*53.,464.,48.)
			if _can_reopen():
				ids.back=Rect2(18,427,144,51)
				ids.reopen=FAIL_OPEN
			else:ids["report" if b.r.stage=="diagnose" else "back"]=BOTTOM
		"report":
			for i in _order.size():
				ids["fault"+str(_order[i])]=Rect2(166.,83.+i*40.1,313.,37.)
			ids.list=REPORT_BACK
			ids.submit=SUBMIT
		_:
			ids.list=Rect2(13,7,82,43)
			if _guide:
				if _guide_plate:ids.diagram=Rect2(18,56,464,148)
				if _zoom:ids.figure=FIGURE
				ids.guide=BOTTOM
				return ids
			ids.merge(meter.controls)
			if screen=="response" and b.kind()=="keyboard":
				ids.type=TYPE
				ids.guide=GUIDE_MINI
			else:ids.guide=GUIDE
			ids.record=RECORD
	return ids

func enabled(id:String)->bool:
	var r:Dictionary=b.r
	if id in ["tab","close","back","list","guide"]:return true
	if id in ["diagram","figure"]:return _guide and _guide_plate!=null
	if id=="done":return b.complete()
	if id=="reopen":return _can_reopen()
	if id=="connect" or id=="isolate":return b.can_check(id)
	if id=="lead":return b.next_check() in ["connect","isolate"] and b.can_check(b.next_check())
	if id=="record":return not _guide and not meter.pressed and meter.complete and screen in ORDER and b.can_check(screen)
	if id=="waveform":return b.can_check("observe")
	if id=="report":return not r.casefile.before.is_empty()
	if id=="submit":return choice>=0 and Diagnosis.ready(r) and choice not in r.casefile.rejected
	if id.begins_with("fault"):return r.casefile.locked<=r.casefile.before.size() and int(id.substr(5)) not in r.casefile.rejected
	if id in ORDER:return b.can_check(id)
	return id in meter.controls or id=="type"

func _submit():
	if choice<0:return
	if b.hypothesis(choice):
		reset()
		return
	choice=-1
	failures=_revision_text()
	h.hover=""
	h.focus=""
	b.sound.emit("error")

func _open_report():
	screen="report"
	choice=-1
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(b.r.casefile.serial)*17111+113
	_order=PackedInt32Array()
	var options:=Diagnosis.options(b.r)
	var remaining:=range(options.size())
	while remaining:
		_order.append(remaining.pop_at(rng.randi_range(0,remaining.size()-1)))
	failures=""

func activate(id:String):
	if not active() or not h.enabled() or b.drag or not id:return
	if id!="tab" and not id in regions():return
	if not enabled(id):
		var text:=""
		if id=="record" and not meter.complete:text=meter.hint
		if id=="report":text="Record at least one reading to open your notes."
		if id=="submit":text=_status()
		if text:b.feedback.emit(text,false)
		return
	if id=="lead":id=b.next_check()
	var was_open:bool=b.dock_open
	h.armed=""
	h.focus=""
	h.hover=""
	if id in ["tab","close","back","done"]:
		reset()
		b.toggle_dock()
	elif id=="waveform":
		_drop_preview()
		neutral()
		h.waveform.emit()
		return
	elif id=="reopen":
		reset()
		b.toggle_dock()
		b.shortcut(KEY_U)
	elif id=="list":
		reset()
		b.sound.emit("back")
	elif id=="connect":
		if b.connect_tester():reset()
	elif id=="isolate":
		if b.verify(id):reset()
	elif id=="guide":
		neutral()
		_guide=not _guide
		_zoom=false
		_guide_plate=null
		if _guide:
			var src:="res://assets/plates/"+screen+".png"
			var model_pic:String="res://ui/device_pics/"+b.kind()+".png"
			_guide_device=screen=="response" and b.kind() not in ["pad","handheld","arcade"] and ResourceLoader.exists(model_pic)
			if _guide_device:src=model_pic
			if ResourceLoader.exists(src):
				_guide_plate=load(src) as Texture2D
		b.sound.emit("sample" if _guide else "back")
	elif id in ["diagram","figure"]:
		_zoom=not _zoom
		b.sound.emit("sample" if _zoom else "back")
	elif id=="type":
		keyboard_live=not keyboard_live
		meter.cancel()
		b.sound.emit("sample_buttons")
	elif id=="record":
		var mode_now:=screen
		if b.observe(mode_now,preload("res://ui/meters/sample_log.gd").take(meter)):
			reset()
			_revisit=mode_now
	elif id=="report":
		_open_report()
		b.sound.emit("sample")
	elif id=="submit":_submit()
	elif id.begins_with("fault"):
		choice=int(id.substr(5))
		failures=""
		b.sound.emit("sample_buttons")
	elif id in ORDER:
		# A saved observation belongs only to the previous instrument.
		if h.ui is InterfaceUI and is_instance_valid(h.ui.note) and h.ui.note.visible and h.ui.result.text==b.last_reading_note:
			h.ui.note.hide()
		screen=id
		keyboard_live=false
		meter.start(id,Diagnosis.reading(b.r,id))
		_launch_hint=meter.hint
		_mount()
		b.sound.emit("sample")
	if b.dock_open and not deck:_show_preview(0.)
	if b.reduced and b.dock_open!=was_open:
		h.phase=1. if b.dock_open else 0.
		h._position_slide()
	h.queue_redraw()

func _key(e:InputEventKey)->bool:
	if b.dock_open and keyboard_live and (not e.pressed or not e.alt_pressed and not e.ctrl_pressed):
		if meter.type_event(e):return true
	if not e.pressed or e.echo:return false
	var raw:int=e.physical_keycode if e.physical_keycode else e.keycode
	var code:int=h.Bindings.logical(b.bindings,raw)
	# Preserve rebound bench actions, otherwise arrows and Space operate
	# the selected instrument just like the always-available Tab and Enter.
	if b.dock_open and raw in [KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP,KEY_SPACE] and code not in [KEY_R,KEY_U,KEY_G]:
		code=raw
	if code==KEY_G or code==KEY_ESCAPE and b.dock_open:
		if keyboard_live:
			keyboard_live=false
			meter.cancel()
		elif meter.pressed or h.armed or meter.latched:
			neutral()
			b.sound.emit("cancel")
		elif code==KEY_ESCAPE and _guide:
			activate("diagram" if _zoom else "guide")
		elif code==KEY_ESCAPE and screen:
			activate("list")
		else:activate("tab")
		return true
	if not b.dock_open:return false
	if operating() and not _guide and screen=="response" and meter.kind=="laptop" and code in [KEY_F5,KEY_F6,KEY_F7,KEY_F8]:
		meter.keyboard(["bankA","bankB","dual","stress"][code-KEY_F5])
		return true
	if code==KEY_R and preview:
		preview.reset_camera()
		return true
	if code==KEY_R and operating() and not _guide:
		neutral()
		deck.reset_camera()
		return true
	if code==KEY_U and _can_reopen() and not meter.pressed:
		# Leave the active measuring head before invoking the list action.
		# Otherwise the live hit map hides Reopen and loses the selected test.
		reset()
		activate("reopen")
		return true
	if code in [KEY_UP,KEY_DOWN,KEY_TAB]:
		var list:=[]
		for id in regions():
			if id not in ["tab","close"] and enabled(id):list.append(id)
		if list:
			var n:=list.find(h.focus)
			var reverse:=code==KEY_UP or e.shift_pressed
			h.focus=list[posmod(n+(-1 if reverse else 1),list.size())] if n>=0 else list.back() if reverse else list.front()
		return true
	if code in [KEY_LEFT,KEY_RIGHT] and screen in ORDER and not _guide:
		meter.adjust(1 if code==KEY_RIGHT else -1)
		return true
	if code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		if not h.focus:
			var ids:=regions()
			for id in ids:
				if id not in ["list","tab","close"] and enabled(id):
					h.focus=id
					break
		var id:String=h.focus
		if screen in ORDER and id in meter.controls and not _guide:meter.keyboard(id)
		else:activate(id)
		return true
	return false

func input(event)->bool:
	if event is InputEventKey:
		var raw:int=event.physical_keycode if event.physical_keycode else event.keycode
		if raw in [KEY_F3,KEY_F11,KEY_F1]:return false
		# Pass through mute, work order and the alternate controls key.
		# Physical typing and the instrument's navigation keys still win.
		if not keyboard_live and h.Bindings.logical(b.bindings,raw) in [KEY_M,KEY_J,KEY_SLASH]:
			if not b.dock_open or raw not in [KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP,KEY_SPACE]:return false
		var handled:=_key(event)
		if handled:
			if operating() and not _guide:deck.update(0.)
			h.queue_redraw()
		return handled or operating() and not _guide
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):return false
	if operating() and not _guide:return _live_input(event)
	if preview and _preview_input(event):return true
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		if event.pressed:neutral()
		return false
	var pt:Vector2=event.position-h.position
	var old:String=h.hover
	h.hover=h.at(event.position)
	if old!=h.hover:h.queue_redraw()
	var over:bool=h.hover!="" or b.dock_open and (_guide or (REPORT_BOUNDS if screen=="report" else Rect2(Vector2.ZERO,SIZE)).has_point(pt))
	if not over and not h.armed and not meter.pressed:return false
	b.cursor=Vector2(-200,-200)
	b.hover=""
	if event is InputEventMouseMotion:
		if meter.pressed:meter.move(pt)
		elif h.armed=="lead":lead.slide(pt)
		return true
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed and screen in ORDER and not meter.pressed and not _guide:
			meter.adjust(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		return true
	if event.button_index!=MOUSE_BUTTON_LEFT:return true
	if event.pressed:
		h.armed=h.hover
		h.focus=""
		if screen in ORDER and h.hover in meter.controls:
			meter.press(h.hover,pt)
		elif h.hover=="lead" and enabled("lead"):lead.start(pt)
	else:
		var id:String=h.armed
		h.armed=""
		if meter.pressed:meter.release(pt)
		elif id=="lead":
			if lead.finish(pt):activate(id)
		elif id and h.hover==id:activate(id)
	h.queue_redraw()
	return true

func _preview_input(event)->bool:
	if not preview.valid(b,meter):
		_drop_preview()
		return false
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		if event.pressed:neutral()
		preview.drag(event.position,event.pressed)
		return true
	if preview.panning:
		if event is InputEventMouseMotion:preview.move_camera(event.position)
		return true
	var panel:=REPORT_BOUNDS if screen=="report" else Rect2(Vector2.ZERO,SIZE)
	if panel.has_point(event.position-h.position) or h.armed:return false
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		preview.zoom_at(event.position,-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
	h.hover=""
	return true

func live_at(point:Vector2)->String:
	var menu:=strip.regions(meter)
	for id in menu:
		if menu[id].has_point(point-h.position):return id
	if (strip.LINK if linking() else strip.BOUNDS).has_point(point-h.position):return ""
	return deck.at(point)

func _live_input(event)->bool:
	if not deck.valid(b,meter) or not b.can_check(meter.mode):
		reset()
		return true
	var cursor:Vector2=event.position
	deck.pointer=cursor
	h.hover=live_at(cursor)
	b.cursor=Vector2(-200.,-200.)
	b.hover=""
	if event is InputEventMouseMotion:
		if deck.panning:deck.move_camera(cursor)
		elif h.armed=="lead":lead.slide(cursor)
		elif meter.pressed:meter.move(deck.local_point(meter.pressed,cursor))
	elif event.button_index==MOUSE_BUTTON_RIGHT:
		if event.pressed:neutral()
		deck.drag(cursor,event.pressed)
	elif deck.panning:return true
	elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed and not meter.pressed:
			var step:=-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1
			if h.hover in ["dial","tuner","wheel","range"]:meter.adjust(step)
			else:deck.zoom_at(cursor,step)
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			h.focus=""
			h.armed=h.hover
			if h.hover=="lead":lead.start(cursor)
			elif h.hover in deck.areas:
				meter.press(h.hover,deck.project(h.hover,cursor))
		else:
			var id:String=h.armed
			h.armed=""
			if id=="lead":
				if lead.finish(cursor):activate("lead")
			elif meter.pressed:
				meter.release(deck.local_point(meter.pressed,cursor))
			elif id and h.hover==id:activate(id)
	if operating() and not _guide:deck.update(0.)
	h.queue_redraw()
	return true

func _button(rect:Rect2,id:String,text:String,primary:=true):
	var over:=hit(id)
	var available:=enabled(id)
	var down:bool=h.armed==id and over and available
	var area:=rect
	if down:area.position.y+=1.
	var color:=Hours.TEXT if available else Hours.DETAIL
	if primary:
		if available:
			h.box(area,Hours.TEXT if over else Hours.ACCENT,7)
			color=Hours.WELL
		else:h.outline(area,Hours.HAIR,7)
	elif over and available:
		h.box(area,Hours.RAISED,6)
		color=Hours.ACCENT
	if h.focus==id:Hours.stroke(h,area)
	var px:=23 if id=="close" else 17
	label(text,area.position.x+6.,area.get_center().y+6.,px,color,area.size.x-12.,true)

func _title(text:String):
	var from:=-232. if screen=="report" else 106. if screen in ORDER else 21.
	if screen in ORDER:_button(Rect2(13.,7.,82.,43.),"list","‹  Tests",false)
	var key:String=h.Bindings.cap(h.Bindings.label(b.bindings,KEY_G))
	var span:=56. if key.length()>2 else 29.
	label(text,from,36.,23,Hours.TEXT,417.-span-from)
	var hot:=hit("tab")
	h.outline(Rect2(434.-span,15.,span,26.),Hours.ACCENT if hot else Hours.HAIR,4)
	mono(key,434.-span,34.,15 if span>30. else 16,Hours.ACCENT if hot else Hours.DETAIL,span,true)
	_button(EXIT,"close","×",false)
	Hours.rule(h,from if screen=="report" else 20.,54.,710. if screen=="report" else 460.)

func _rows(text:String,at:Vector2,width:float,max_lines:=2,px:=16,col:=Hours.DETAIL):
	var rows:=PackedStringArray()
	var font:Font=h.regular
	while px>=12:
		rows.clear()
		var line_text:=""
		for word in text.replace("5 V","5\u00a0V").split(" ",false):
			var trial:=line_text+" "+word if line_text else word
			if line_text and font.get_string_size(trial,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
				rows.append(line_text)
				line_text=word
			else:line_text=trial
		if line_text:rows.append(line_text)
		if rows.size()<=max_lines or px==12:break
		px-=1
	for n in mini(rows.size(),max_lines):
		label(rows[n],at.x,at.y+n*(px+4.),px,col,width,false,font)

func _display_value(data:Dictionary)->String:
	if data.unit=="%":return Diagnosis.response_label(data)
	if data.unit=="marks":return "%d mark%s"%[data.value,"" if data.value==1. else "s"]
	return number(data.value,data.unit)

# The readings table only changes on a committed sample or a submission.
# Keep the renderer out of the full eight-way comparison between those events.
func _facts_now()->Dictionary:
	var c:Dictionary=b.r.casefile
	var stamp:=str(b.kind(),"/",c.serial,"/",c.variant,"/",c.engineering,"/",c.guided,"/",c.before,"/",c.rejected)
	if stamp!=_facts_stamp:
		_facts_stamp=stamp
		_facts=Diagnosis.evidence(b.r)
		_revision=Diagnosis.revision(b.r) if c.rejected else ""
	return _facts

func _revision_text()->String:
	_facts_now()
	return _revision.replace("Response",heading("response")) if _revision else "Take a different measurement to revise your call."

func _status()->String:
	var r:Dictionary=b.r
	var c:Dictionary=r.casefile
	if r.stage=="test":
		if true in c.after.values():return "A fault remains. Disconnect the feed to reopen."
		var names:=PackedStringArray()
		for id in Diagnosis.requirements(r):
			if not c.after.has(id):names.append(heading(id))
		if names.size()>=3:return "Still needed   /   "+names[0]+" and "+str(names.size()-1)+" more."
		return "Still needed   /   "+"  •  ".join(names) if names else "Diagnose the remaining fault before checkout."
	if c.locked>c.before.size():return _revision_text()
	if not c.before:
		if Diagnosis.proof_needed(r):return "Reproduce the fault or trace an electrical failure."
		return "Select an instrument to collect evidence."
	if not true in c.before.values():return "The symptom has yet to appear. Try another test."
	var facts:=_facts_now()
	var n:int=facts.remaining.size()
	if not Diagnosis.ready(r):
		var needs:=Diagnosis.proof_needed(r)
		if needs and c.before.size()>=2:return needs
		if c.before.size()>=2 and n>1:
			return "%d causes still fit. Try a different circuit."%n
		return "Cross-check the symptom with another test."
	if screen=="report":
		if n>1:return "%d causes fit. Test again or risk a lower grade."%n
		if choice<0:return "Choose the explanation that fits your findings."
		return "An incorrect call affects the repair grade."
	if n>1:return "%d causes fit. Another test can narrow it down."%n
	return "Compare your readings with the possible causes."

func _guide_note()->String:
	var r:Dictionary=b.r
	if r.stage!="diagnose" or not Diagnosis.guided(r) or r.casefile.before:return ""
	var key:="supply" if b.kind()=="pad" else "response"
	return "First check    /    Try "+heading(key).to_lower()+"."

func _symbol(c:Vector2,id:String,tint:Color):
	match id:
		"supply":
			h.outline(Rect2(c-Vector2(12,8),Vector2(24,16)),tint,3,2)
			line(c+Vector2(14,-3),c+Vector2(14,3),tint,2.8)
			line(c-Vector2(8,0),c-Vector2(3,0),tint,1.8)
			line(c+Vector2(3,0),c+Vector2(9,0),tint,1.8)
			line(c+Vector2(6,-3),c+Vector2(6,3),tint,1.8)
		"path":
			ring(c+Vector2(-9,5),3.3,tint)
			ring(c+Vector2(9,5),3.3,tint)
			wave(PackedVector2Array([c+Vector2(-9,1),c+Vector2(-9,-6),c+Vector2(9,-6),c+Vector2(9,1)]),tint,2.)
		"visual":
			line(c+Vector2(2,2),c+Vector2(12,12),tint,3.6)
			ring(c-Vector2(3,3),8.5,tint,2.1)
		"response":
			var pts:=PackedVector2Array()
			for i in 24:pts.append(c+Vector2(i-12.,sin(i*TAU/13.)*7.))
			wave(pts,tint,2.)
		"load":
			h.draw_arc(c+Vector2(0,4),12.,PI,TAU,23,tint,2.3,true)
			line(c+Vector2(0,4),c+Vector2(6,-6),tint,2.6)
			dot(c+Vector2(0,4),2.8,tint)

static func progress_label(r:Dictionary)->String:
	if r.stage!="test":
		var count:int=r.casefile.before.size()
		return "Diagnostics" if not count else "1 reading" if count==1 else "%d readings"%count
	var required:=Diagnosis.requirements(r)
	var passed:=0
	for test in required:
		if not r.casefile.after.get(test,true):passed+=1
	return "Retest    %d / %d"%[passed,required.size()]

func _menu():
	var r:Dictionary=b.r
	var c:Dictionary=r.casefile
	var checks:Dictionary=c.after if r.stage=="test" else c.before
	_title(b.tester_name()+"   /   "+Catalog.MODEL[b.kind()])
	var caption:=progress_label(r)
	label(caption,21.,84.,17,Hours.ACCENT,186.)
	mono("%d W fixture"%Diagnosis.watts(r),204.,83.,16,Hours.DETAIL,124.)
	var targets:=regions()
	var scope_tint:=Hours.ACCENT if hit("waveform") else Hours.TEXT
	h.draw_polyline(PackedVector2Array([Vector2(339,81),Vector2(344,81),Vector2(347,68),Vector2(352,85),Vector2(356,75),Vector2(360,81),Vector2(365,81)]),scope_tint,1.9,true)
	label("Oscilloscope",372.,83.,16,scope_tint,107.)
	if hit("waveform"):Hours.stroke(h,targets.waveform)
	for i in ORDER.size():
		var id:String=ORDER[i]
		var rect:Rect2=targets[id]
		var scanned:bool=checks.has(id)
		var hot:=hit(id)
		var y:=rect.get_center().y
		if hot:h.box(rect,Hours.RAISED,6)
		else:Hours.rule(h,21.,rect.end.y+1.,456.)
		if h.focus==id:Hours.stroke(h,rect)
		var brief:=NOTES.get(id,"Exercise the controls.") as String
		if id=="response" and r.stage=="diagnose" and h.symptom_bonus:
			brief="Before & after   ·   $2 bonus goal"
		var value:="Retest  ›" if r.stage=="test" and id in Diagnosis.requirements(r) else "Open  ›"
		var color:=Hours.ACCENT if hot or scanned else Hours.TEXT
		if scanned:
			var reading_value:=Diagnosis.reading(r,id)
			brief="Outside reference" if reading_value.suspect else "Within reference"
			value=_display_value(reading_value)
			color=Hours.ERROR if reading_value.suspect else Hours.ACCENT
		_symbol(Vector2(42.,y),id,color)
		label(heading(id),71.,y-2.,18,Hours.ACCENT if hot else Hours.TEXT,272.)
		label(brief,71.,y+17.,16,Hours.DETAIL,308.,false,h.regular)
		mono(value,370.,y+5.,16,color,106.,true)
	var guided:=_guide_note()
	label(guided if guided else _status(),21.,405.,16,Hours.DETAIL,459.,false,h.regular)
	if r.stage=="diagnose":_button(BOTTOM,"report","Review evidence" if checks else "Record a reading to diagnose")
	elif _can_reopen():
		_button(targets.back,"back","Close tests",false)
		_button(FAIL_OPEN,"reopen","Isolate and reopen    [ "+h.Bindings.label(b.bindings,KEY_U)+" ]")
	else:_button(BOTTOM,"back","Back to the bench",false)

func _report():
	_title("Review the evidence")
	var rejections:Array=b.r.casefile.rejected
	var locked:bool=b.r.casefile.locked>b.r.casefile.before.size()
	var answers:=Diagnosis.options(b.r)
	var data:Dictionary=b.r.casefile.before
	label("Your readings",-231.,78.,17,Hours.ACCENT,351.)
	label("Possible causes",174.,78.,17,Hours.ACCENT,284.)
	var hgt:=minf(86.,312./maxi(data.size(),1))
	var y:=88.
	for id in data:
		var sample:=Diagnosis.reading(b.r,id)
		var tint:=Hours.ERROR if sample.suspect else Hours.TEXT
		label(heading(id),-231.,y+17.,17,Hours.TEXT,234.)
		mono(_display_value(sample),14.,y+16.,16,tint,119.,true)
		_rows(sample.detail,Vector2(-231.,y+37.),366.,2,16,Hours.DETAIL)
		y+=hgt
		Hours.rule(h,-231.,y-.5,366.)
	var targets:=regions()
	for idx in _order:
		var id:="fault"+str(idx)
		var rect:Rect2=targets[id]
		var hot:=hit(id) and not locked and idx not in rejections
		var ink:=Hours.DETAIL if locked or idx in rejections else Hours.ACCENT if idx==choice else Hours.TEXT
		if hot or idx==choice:h.box(rect,Hours.RAISED,5)
		if h.focus==id:Hours.stroke(h,rect)
		var at:=Vector2(189.,rect.get_center().y)
		if b.r.casefile.has("ideas") and idx not in rejections:
			var mark:int=b.r.casefile.ideas.tags[idx]
			if mark>0:
				var nib:=at+Vector2(-16.,0.)
				var paint:=Hours.ACCENT if mark==1 else Hours.DETAIL
				line(nib+Vector2(0,-6),nib+Vector2(0,6),paint,2.)
				if mark==1:line(nib+Vector2(-4,0),nib+Vector2(4,0),paint,2.)
		ring(at,6.,ink,1.7)
		if idx==choice:dot(at,3.,Hours.ACCENT)
		elif idx in rejections:line(at-Vector2(4,-4),at+Vector2(4,-4),Hours.DETAIL,1.6)
		label(answers[idx],204.,at.y+5.,17,ink,262.)
		if idx in rejections:line(Vector2(205.,at.y),Vector2(465.,at.y),Hours.DETAIL,1.2)
	_button(REPORT_BACK,"list","‹  Tests",locked)
	_button(SUBMIT,"submit","New test required" if locked else "Submit diagnosis")
	label(failures if failures else _status(),-231.,419.,16,Hours.ERROR if failures else Hours.DETAIL,700.,false,h.regular)

func _instrument():
	_title(heading(screen))
	if _guide:_draw_guide()
	else:
		_rows("The test head is unavailable. Return to Tests and choose a different instrument.",Vector2(29.,132.),430.,4,17,Hours.DETAIL)
		_button(BOTTOM,"list","‹  Tests",false)

func _plain(next:String):
	var model:String=Catalog.MODEL[b.kind()]
	_title(b.tester_name())
	var r:Dictionary=b.r
	label(model+"   /   "+("Return check" if r.stage=="test" else "Fault finding"),24.,89.,19,Hours.ACCENT,447.)
	mono("%d W service fixture"%Diagnosis.watts(r),24.,116.,16,Hours.DETAIL,430.)
	if next=="done":
		_verified_table(r)
		_button(BOTTOM,"done","Finish testing")
		return
	var title_text:="Fixture disconnected"
	var detail_text:="Reassemble the device before reconnecting it."
	var caption:="Back to the bench"
	var action:="back"
	match next:
		"missing":
			title_text="Equipment on the way" if b.tester_ordered else "Equipment needed"
			detail_text="Collect your tester from Kit at drop-off." if b.tester_ordered else "Order or borrow this tester at the yellow phone, then collect it from Kit."
		"connect","isolate":
			title_text="Prepare the lead"
			detail_text="Attach the protected link at the service port."
			action=next
			caption="Connect lead" if next=="connect" else "Switch power"
	Hours.rule(h,21.,160.,456.)
	label(title_text,24.,214.,24,Hours.TEXT,445.)
	_rows(detail_text,Vector2(24.,256.),445.,4,18,Hours.DETAIL)
	_button(BOTTOM,action,caption)

func draw():
	if h.phase<=0.:return
	if operating() and not _guide:
		strip.draw(self)
		return
	Hours.sheet(h,REPORT_BOUNDS if screen=="report" else Rect2(Vector2.ZERO,SIZE))
	var pane:=now()
	match pane:
		"list":_menu()
		"report":_report()
		_:
			if pane in ORDER:_instrument()
			elif pane!="tab":_plain(pane)


func _verified_table(r:Dictionary):
	var checks:Dictionary=r.casefile.after
	var old:={"kind":b.kind(),"stage":"diagnose","casefile":r.casefile}
	h.checkmark(Vector2(44,161),Hours.ACCENT,13.)
	label("Verification complete",77.,169.,23,Hours.TEXT,402.,false,h.bold)
	mono("TEST",31.,206.,16,Hours.DETAIL,106.)
	mono("BEFORE",146.,206.,16,Hours.DETAIL,84.,true)
	mono("AFTER",236.,206.,16,Hours.DETAIL,84.,true)
	mono("RANGE",329.,206.,16,Hours.DETAIL,145.,true)
	var y:=216.
	for id in ORDER:
		if not checks.has(id):continue
		var sample:=Diagnosis.reading(r,id)
		var had:bool=r.casefile.before.has(id)
		var prior:=_display_value(Diagnosis.reading(old,id)) if had else "—"
		var prior_color:=Hours.ERROR if r.casefile.before.get(id,false) else Hours.DETAIL
		var range_text:=str(sample.reference) if id!="visual" else "0 marks"
		h.box(Rect2(18,y,464,35),Hours.RAISED,7)
		label(Diagnosis.IDS[id],31,y+23.,16,Hours.TEXT,111.)
		mono(prior,146.,y+23.,15,prior_color,84.,true)
		mono(_display_value(sample),236.,y+23.,16,Hours.ACCENT,84.,true)
		mono(range_text,329.,y+23.,16,Hours.DETAIL,145.,true)
		y+=40.
	if checks.size()<5:
		var text:="Readings are in range. A dash means this value was not recorded at intake." if checks.keys().any(func(id):return not r.casefile.before.has(id)) else "All required readings are in range. The ticket keeps your measurements."
		_rows(text,Vector2(26.,y+21.),445.,2,16,Hours.DETAIL)

func _draw_guide():
	var a:=""
	var d:=""
	match screen:
		"supply":
			a="Select 5 V ON to power the protected feed. Black on COM sets the reference. Compare the reading with red on IN, then move red to OUT."
			d="A healthy input and low output narrow the search to the feed between them. A good idle reading still needs a load check if the problem appears during use."
		"path":
			a="Select Isolate to remove power, then compare IN and OUT. Resistance near zero means the path conducts. OL means the reading is beyond the meter’s range."
			d="For this short link, OL suggests a gap. A small extra resistance can still cause a large voltage drop under load. Compare the reading with the inspection."
		"visual":
			a="Move the carriage across the three stops. The cutaway shows P1, the harness and link, then the local part beside its module."
			d="A visible mark gives a place to investigate. An internal failure can look normal. Use a second measurement to see if a visible clue explains the symptom."
		"load":
			a="The dial sets demand on a simulated adapter. Turn it or use + and −. Match the printed fixture rating. A setting above the limit trips the fixture’s breaker."
			d="The display shows what the device draws, which can differ from the demand. Compare the measured watts with the reference band."
			if meter.reading.unit=="°C":
				d="This adapter measures the board under load. Core sensors can differ. A cool board may have no power. High heat suggests excess current or poor cooling."
		"response":
			a=_launch_hint+" Compare the returns to a known good device."
			d=RESPONSE_GUIDE[b.kind()]
	if _guide_plate:
		_draw_plate()
		mono("HOW IT WORKS",26.,222.,16,Hours.ACCENT,440.)
		_rows(a,Vector2(26.,243.),446.,4,16,Hours.TEXT)
		mono("WHAT TO LOOK FOR",26.,323.,16,Hours.ACCENT,440.)
		_rows(d,Vector2(26.,344.),446.,4,16,Hours.TEXT)
	else:
		h.box(Rect2(18,56,464,54),Hours.WELL,7)
		mono("BENCH NOTES    /    "+heading(screen).to_upper(),36.,88.,16,Hours.ACCENT,425.)
		mono("HOW IT WORKS",27.,144.,16,Hours.ACCENT,420.)
		_rows(a,Vector2(27.,170.),440.,5,17,Hours.TEXT)
		mono("WHAT TO LOOK FOR",27.,285.,16,Hours.ACCENT,420.)
		_rows(d,Vector2(27.,311.),440.,5,17,Hours.TEXT)
	_button(BOTTOM,"guide","Back to the instrument")

func _draw_plate():
	var area:Rect2=regions().diagram
	h.box(area,Hours.WELL,9)
	h.outline(area,Hours.ACCENT if hit("diagram") else Hours.HAIR,9,2 if hit("diagram") else 1)
	var src:=_guide_plate.get_size()
	var room:=area.grow(-5.)
	if _zoom:
		h.box(area,Hours.WELL,8)
		dot(Vector2(43,83),4.,Hours.ACCENT)
		mono("BENCH SIMULATION    /    REFERENCE",60.,88.,16,Hours.DETAIL,373.)
		mono("0 marks" if screen=="visual" else meter.ref_text(),37.,134.,29,Hours.ACCENT,384.)
		var topic:String={
			"supply":"IN + OUT    /    5 V BUS",
			"path":"IN to OUT    /    ISOLATED LINK",
			"visual":"EDGE    /    BUS    /    LOCAL",
			"response":"LIVE RESPONSE    /    "+Catalog.MODEL[b.kind()],
			"load":"LOAD SETTING    /    %d W"%meter.watts}[screen]
		mono(topic,37.,177.,16,Hours.ACCENT,389.)
		_symbol(Vector2(432.,126.),screen,Hours.ACCENT)
		h.box(FIGURE,Hours.WELL,14,8)
		var image_area:=Rect2(FIGURE.position+Vector2(12.,40.),Vector2(FIGURE.size.x-24.,FIGURE.size.y-74.))
		var scale:=minf(image_area.size.x/src.x,image_area.size.y/src.y)
		var dest:=Rect2(image_area.get_center()-src*scale*.5,src*scale)
		h.draw_texture_rect(_guide_plate,dest,false)
		dot(FIGURE.position+Vector2(22.,21.),4.,Hours.ACCENT)
		mono("BENCH NOTES    /    "+heading(screen).to_upper(),FIGURE.position.x+38.,FIGURE.position.y+26.,16,Hours.ACCENT,524.)
		mono("ESC   /   BACK",FIGURE.end.x-143.,FIGURE.position.y+26.,16,Hours.DETAIL,127.)
		var foot:="PLATE  %02d    /    "%(ORDER.find(screen)+1)
		foot+=["Measuring across two points","Checking the isolated link","A close look at the contacts","Watching the input and the return","Comparing demand and return"][ORDER.find(screen)]
		mono(foot,FIGURE.position.x+15.,FIGURE.end.y-12.,16,Hours.ACCENT if hit("figure") else Hours.DETAIL,675.)
	elif _guide_device:
		h.box(area,Hours.WELL,8)
		var k:=minf(232./src.x,room.size.y/src.y)
		var art:=Rect2(Vector2(153.,130.)-src*k*.5,src*k)
		h.draw_texture_rect(_guide_plate,art,false)
		mono("RESPONSE TEST",292.,99.,16,Hours.DETAIL,167.)
		label(Catalog.MODEL[b.kind()],292.,134.,19,Hours.TEXT,166.)
		mono(meter.ref_text()+" match",292.,161.,16,Hours.ACCENT,168.)
	else:
		var k:=maxf(room.size.x/src.x,room.size.y/src.y)
		var region:=Rect2((src-room.size/k)*.5,room.size/k)
		h.draw_texture_rect_region(_guide_plate,room,region)
	var badge:=Rect2(area.end-Vector2(37.,35.),Vector2(30.,28.))
	h.box(badge,Hours.ACCENT if hit("diagram") else Hours.ACCENT,7,2)
	var color:=Hours.WELL
	var ctr:=badge.get_center()
	line(ctr-Vector2(6.,0.),ctr+Vector2(6.,0.),color,2.)
	if not _zoom:line(ctr-Vector2(0.,6.),ctr+Vector2(0.,6.),color,2.)
