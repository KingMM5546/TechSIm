extends Control
## Hands-on L1 fixture. Only release, placement or verification changes a
## ticket. Losing focus discards transient heat, probes and carried items.
const Micro=preload("res://bench/micro.gd")
const Face=preload("res://ui/reflow/face.gd")
const Artwork=preload("res://ui/reflow/copper.gdshader")
const BOARD:=Rect2(28,88,842,472)
const PADS:=[Vector2(325,324),Vector2(573,324)]
const DIAL:=Vector2(966,324)
const TOOLS:=["wick","tweezers","flux","solder","check"]
const KEYS:=["a","b"]
const FIXED:={
	"earth":Rect2(328,17,142,53),"strap":Rect2(480,17,143,53),"fixture":Rect2(633,17,150,53),
	"tips":Rect2(795,17,95,53),"leave":Rect2(1050,17,202,53),
	"a":Rect2(265,253,120,142),"b":Rect2(513,253,120,142),
	"board":Rect2(390,273,118,102),"tray":Rect2(633,448,214,91),
	"dial":Rect2(900,261,132,128),"minus":Rect2(1058,321,72,50),"plus":Rect2(1140,321,76,50)}
signal changed
signal close_requested
var g
var m:Dictionary
var practice:=false
var cozy:=false
var reduced:=false
var assist:=false
var tips:=false
var drive:=4
var energy:=0.
var holding:=-1
var tool:="wick"
var drag:=""
var carried:=""
var probes:=0
var pointer:=Vector2(-100.,-100.)
var armed:=""
var hover:=""
var focus:=""
var outcome:=""
var note:=""
var warning:=false
var clock:=0.
var note_left:=0.
var last_pad:=-1
var flash:=0.
var probe_time:=0.
var heat_display:=0.
var warmth:=Vector2.ZERO
var switch_pulse:=Vector3.ZERO
var _face:=Face.new()
var _skin:=ShaderMaterial.new()
var _overlay:Control
var _active:=false
var _dwell:=0.
var _tone:=false
var _dial_start:=0.
var _dial_angle:=0.
var _radial:=false
var _press:=Vector2.ZERO
var _heat_key:=KEY_NONE

func setup(game,state:Dictionary,is_practice:bool):
	assert(Micro.valid(state),"L1 fixture requires a validated ticket")
	g=game
	m=state
	practice=is_practice
	cozy=not g.d.tech
	reduced=g.reduced
	assist=g.assist
	position=Vector2.ZERO
	size=Vector2(1280,720)
	mouse_filter=MOUSE_FILTER_STOP
	var pcb:=ColorRect.new()
	pcb.position=BOARD.position
	pcb.size=BOARD.size
	pcb.mouse_filter=MOUSE_FILTER_IGNORE
	_skin.shader=Artwork
	pcb.material=_skin
	add_child(pcb)
	_overlay=_face
	_overlay.size=size
	_overlay.mouse_filter=MOUSE_FILTER_IGNORE
	_face.attach(self)
	add_child(_overlay)
	_active=true
	queue_redraw()
	_render()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("071817"))
	draw_rect(Rect2(0,0,1280,80),Color("081f1f"))

func targets()->Dictionary:
	if tips:return {"tips":FIXED.tips,"leave":FIXED.leave,"resume":Rect2(86,451,727,65)}
	var out:=FIXED.duplicate()
	for i in TOOLS.size():out[TOOLS[i]]=Rect2(28.+i*170.,576.,161.,120.)
	if practice and Micro.complete(m):out.restart=Rect2(902,17,136,53)
	return out

func _near_pad(i:int,point:Vector2)->bool:
	return point.distance_to(PADS[i])<=85. or point.distance_to(PADS[i]-Vector2(0.,107.))<=31.

func at(p:Vector2)->String:
	if not tips:
		for i in 2:
			if p.distance_to(PADS[i]-Vector2(0.,114.))<24.:return KEYS[i]
	var map:=targets()
	for id in map:
		if map[id].has_point(p):return id
	return ""

func _cue(id:String):
	if g.cues:g.cues.play(id)

func _say(text:String,problem:=false,seconds:=3.4):
	note=text
	note_left=seconds
	warning=problem

func _change():
	probes=0
	outcome=""
	probe_time=0.
	changed.emit()

func _cancel():
	_heat_key=KEY_NONE
	holding=-1
	energy=0.
	_dwell=0.
	armed=""
	drag=""
	carried=""
	_tone=false

func _notification(event):
	if event==NOTIFICATION_APPLICATION_FOCUS_OUT and _active:
		_cancel()
		probes=0
		outcome=""
		hover=""
		heat_display=0.
		warmth=Vector2.ZERO

func _process(delta:float):
	if not _active or g.mode!="micro" or not is_visible_in_tree():return
	var dt:=minf(.067,delta)
	if not reduced:
		clock+=dt
		for i in 3:switch_pulse[i]=maxf(0.,switch_pulse[i]-dt*3.8)
	note_left=maxf(0.,note_left-dt)
	flash=maxf(0.,flash-dt)
	probe_time=maxf(0.,probe_time-dt)
	# Keep residual glow tied to its actual pad while a second tool is used.
	for i in 2:
		if holding!=i:warmth[i]=move_toward(warmth[i],0.,dt*88.) if not reduced else 0.
	if holding>=0:
		_dwell+=dt
		energy=Micro.heat(holding,drive,_dwell)
		warmth[holding]=energy
		var window:=Micro.window(cozy)
		if not _tone and energy>=window.x:
			_tone=true
			_cue("flow")
		if energy>=100.:_finish()
	heat_display=warmth[last_pad] if last_pad>=0 else 0.
	_render()

func _render():
	_skin.set_shader_parameter("clock_s",clock)
	_skin.set_shader_parameter("hot",warmth*.01)
	_skin.set_shader_parameter("wet",Vector2(float(m.flux[0]),float(m.flux[1])))
	_skin.set_shader_parameter("joint",Vector2(m.joints[0],m.joints[1]))
	_skin.set_shader_parameter("wear",Vector2(m.wear[0],m.wear[1]))
	_skin.set_shader_parameter("burned",Vector2(m.burns[0],m.burns[1]))
	_skin.set_shader_parameter("part",0. if m.link=="empty" or drag=="board" or carried=="board" else 1. if m.link=="original" else 2.)
	_skin.set_shader_parameter("grounded",Micro.grounded(m))
	_skin.set_shader_parameter("feed_pad",float(holding) if tool=="solder" else -1.)
	_overlay.queue_redraw()

func _ready_to_work()->bool:
	if Micro.grounded(m):return true
	_say("The fixture is locked. Check the mat, strap and clamp lights.",true)
	_cue("lab_warn")
	return false

func _set_drive(value:int):
	var bounded:=clampi(value,1,9)
	if drive==bounded or holding>=0:return
	drive=bounded
	_cue("sample")
	note_left=0.

func _dial_move(p:Vector2):
	if _radial:
		if p.distance_to(DIAL)<9.:return
		var a:float=(p-DIAL).angle()
		_dial_start=clampf(_dial_start+angle_difference(_dial_angle,a)*8./(PI*1.5),1.,9.)
		_dial_angle=a
		_set_drive(roundi(_dial_start))
	else:
		var change:=p-_press
		_set_drive(roundi(_dial_start+(change.x if absf(change.x)>absf(change.y) else -change.y)/10.))

func _select(id:String):
	_cancel()
	tool=id
	note_left=0.
	probes=0
	outcome=""
	_cue({"wick":"lab_pick","solder":"heat","check":"observe","tweezers":"sample","flux":"lab_pick"}[id])

func _use(id:String):
	if not id:return
	if id=="leave":
		_cancel()
		_active=false
		close_requested.emit()
		return
	if id in ["tips","resume"]:
		_cancel()
		tips=not tips
		focus=""
		_cue("guide_open" if tips else "back")
		return
	if tips:return
	if id=="restart" and practice and Micro.complete(m):
		m.clear()
		m.merge(Micro.fresh())
		last_pad=-1
		flash=0.
		warmth=Vector2.ZERO
		_select("wick")
		_change()
		_say("Practice board renewed. No ticket cost.")
		return
	if id in Micro.SETUP:
		_cancel()
		Micro.toggle(m,id)
		if not reduced:switch_pulse[Micro.SETUP.find(id)]=1.
		note_left=0.
		_cue(id)
		_change()
		return
	if id in TOOLS:
		_select(id)
		return
	if id in ["minus","plus","dial"]:
		_set_drive(drive-1 if id=="minus" else drive+1)
		return
	if id in KEYS:
		_pad(KEYS.find(id))
		return
	if id in ["board","tray"]:
		if tool!="tweezers":
			_say("The center is the link body. The two metal ends are pads A and B.")
			return
		if not _ready_to_work():return
		if carried:
			_drop(carried,id)
		elif _can_lift(id):
			carried=id
			_cue("board_lift")
			_say("Now choose the "+("tray." if id=="board" else "L1 footprint."))

func _can_lift(id:String)->bool:
	if id=="board" and m.link=="empty":
		_say("L1 is empty. The replacement sits in the tray.")
		return false
	if id=="board" and not Micro.loose(m):
		_say("The link is still attached. Both ends need to be free.",true)
		return false
	if id=="tray" and m.link!="empty":
		_say("Lift the existing link into the tray first.",true)
		return false
	return true

func _drop(source:String,target:String):
	carried=""
	drag=""
	if Micro.transfer(m,source,target):
		_cue("board_seat" if target=="board" else "board_lift")
		_change()
		_say("Replacement seated. Each pad has its own joint." if target=="board" else "Link removed. Pick up the spare in the tray.")
	else:
		_cue("lab_pick")
		_say("Part returned to its last position. Drag between L1 and the tray.")

func _pad(i:int):
	if not _ready_to_work():return
	if tool=="tweezers":
		_say("Grip the center of the link, between the two joints.")
		return
	if tool=="check":
		_probe(i)
		return
	if tool=="flux":
		if Micro.flux(m,i):
			_change()
			last_pad=i
			flash=.35
			_cue("flux")
			_say("Pad "+("A" if i==0 else "B")+" has a fresh coat.")
		elif m.flux[i]:_say("This pad already has a coat.")
		else:_say("Flux needs an open pad and the replacement link in place.",true)
		return
	if not Micro.accepts(m,tool,i):
		if m.link=="empty":_say("There is no component in the fixture.",true)
		elif tool=="wick":_say("This pad is already clear.")
		elif m.link=="original":_say("The old link is cracked. A fresh joint cannot close that break.",true)
		else:_say("This joint already has material. Clear it before trying again.",true)
		return
	note_left=0.
	holding=i
	last_pad=i
	_dwell=0.
	energy=0.
	heat_display=0.
	_tone=false
	_cue("heat")

func _finish():
	if holding<0:return
	var i:=holding
	_heat_key=KEY_NONE
	var damage:int=m.damage
	var result:=Micro.finish_heat(m,tool,i,energy,cozy)
	holding=-1
	armed=""
	flash=.42
	var pad:="Pad A" if i==0 else "Pad B"
	if result in ["early","blocked"]:
		_say("No change. Hold into the green band before releasing.",true)
		_cue("lab_warn")
		return
	_change()
	if m.damage>damage:
		_say(pad+(" overheated. The heat mark stays even after a correction." if result=="scorch" else " shows repeated wear. You can still finish the repair."),true,4.)
		_cue("board_short")
		return
	match result:
		"cleared":
			_say(pad+" is clear. "+("The part is free." if Micro.loose(m) else "The other end is still attached."))
			_cue("wick")
		"cold":
			_say("Dull joint. Check the coat and heat band. Wick it clear to retry.",true)
			_cue("lab_warn")
		"bridge":
			_say("Material spread past the pad. The excess can be wicked away.",true)
			_cue("lab_warn")
		"flow":
			_say(pad+" has a smooth joint. Check both ends before leaving.")
			_cue("solder")

func _probe(i:int):
	if probes==3:
		probes=0
		outcome=""
		probe_time=0.
	probes|=1<<i
	if probes!=3:
		_cue("observe")
		_say("One probe seated. Touch the opposite pad.")
		return
	var previously:bool=m.verified
	outcome=Micro.verify(m)
	probe_time=.6
	if previously!=m.verified:changed.emit()
	match outcome:
		"pass":_say("The link passed. Both joints held under the fixture check.",false,5.)
		"open":_say("Open path. The return never reached the second probe.",true)
		"short":_say("Short. Material has crossed a pad boundary.",true)
		"intermittent":_say("Unstable return. Inspect both joints for a dull surface.",true)
	_cue("board_pass" if outcome=="pass" else "board_short")


func _down(id:String,p:Vector2):
	if holding>=0:
		if _heat_key!=KEY_NONE:return
		if assist and id==KEYS[holding]:
			_finish()
			return
		_cancel()
		if id in KEYS:return
	armed=id
	_press=p
	focus=""
	if id=="dial":
		_dial_start=drive
		_dial_angle=(p-DIAL).angle()
		_radial=p.distance_to(DIAL)>12.
	elif id in KEYS and tool in ["wick","solder"]:
		armed=""
		_pad(KEYS.find(id))
	elif id in ["board","tray"] and tool=="tweezers" and not carried:
		armed=""
		if _ready_to_work() and _can_lift(id):
			drag=id
			_cue("lab_pick")

func _up(id:String,p:Vector2):
	var key:=armed
	armed=""
	if holding>=0:
		if _heat_key!=KEY_NONE:return
		if not assist:
			if _near_pad(holding,p):_finish()
			else:_cancel()
		return
	if drag:
		var site:=id
		if drag=="tray" and (id in KEYS or p.distance_to(BOARD.get_center())<97.):site="board"
		if assist and _press.distance_to(p)<10.:
			carried=drag
			drag=""
			_say("Tap the destination for this part.")
		else:_drop(drag,site)
		return
	if key and key==id and key!="dial":_use(key)

func _key(e:InputEventKey)->bool:
	var code:int=e.keycode if e.keycode else e.physical_keycode
	if code in [KEY_F3,KEY_F11] or preload("res://ui/bindings.gd").mute_event(g,e):return false
	if code==KEY_ESCAPE:
		if not tips and holding<0 and not drag and not carried and not armed:return false
		if e.pressed and not e.echo:
			if tips:_use("tips")
			else:
				_cancel()
				_cue("back")
				_say("Tool lifted. No change.")
		return true
	if e.echo:return true
	if holding>=0:
		if _heat_key!=KEY_NONE and code==_heat_key and assist==e.pressed:_finish()
		return true
	if not e.pressed:return true
	# A mode change during a mouse-down must not reuse the old release.
	if drag or armed:_cancel()
	if not tips and code==KEY_SPACE and tool=="tweezers":
		var source:String="tray" if m.link=="empty" else "board"
		_use(("board" if source=="tray" else "tray") if carried else source)
		return true
	if code==KEY_TAB:
		var ids:=targets().keys()
		var idx:=ids.find(focus)
		focus=ids[posmod(idx+(-1 if e.shift_pressed else 1),ids.size())] if idx>=0 else (ids.back() if e.shift_pressed else ids.front())
		return true
	if code in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER] and focus:
		if focus not in targets():return true
		_use(focus)
		if holding>=0:_heat_key=code
		return true
	if code==KEY_T:
		_use("tips")
		return true
	if tips:return true
	match code:
		KEY_A:_use("a")
		KEY_B:_use("b")
		KEY_G:_use("earth")
		KEY_S:_use("strap")
		KEY_C:_use("fixture")
		KEY_LEFT,KEY_MINUS:_set_drive(drive-1)
		KEY_RIGHT,KEY_EQUAL:_set_drive(drive+1)
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:_select(TOOLS[code-KEY_1])
	if holding>=0:_heat_key=code
	return true

func _input(event):
	if not _active or g.mode!="micro" or not is_visible_in_tree():return
	var viewport:=get_viewport()
	if event is InputEventKey:
		if _key(event):viewport.set_input_as_handled()
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):return
	pointer=event.position
	hover=at(pointer)
	var cursor:=CURSOR_ARROW
	if hover=="dial" or hover in ["board","tray"] and tool=="tweezers":cursor=CURSOR_DRAG
	elif hover in KEYS:cursor=CURSOR_CROSS
	elif hover:cursor=CURSOR_POINTING_HAND
	mouse_default_cursor_shape=cursor
	if event is InputEventMouseMotion:
		if event.relative.length_squared()>.01 and not armed and holding<0:focus=""
		if armed=="dial":_dial_move(pointer)
		elif holding>=0 and _heat_key==KEY_NONE and not assist and event.relative.length_squared()>.01 and not _near_pad(holding,pointer):
			_cancel()
			_say("Tip lifted. No change.")
	elif event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		_cancel()
		probes=0
		outcome=""
		_say("Tool lifted.")
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:_down(hover,pointer)
		else:_up(hover,pointer)
	elif event.pressed and not tips and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_set_drive(drive+(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1))
	viewport.set_input_as_handled()

func hint()->String:
	if holding>=0:
		var stop:="Tap again" if assist else "Release"
		if energy<Micro.window(cozy).x:return "Heating pad "+("A" if holding==0 else "B")+". "+stop+" in the green band."
		if energy>Micro.window(cozy).y:return "Above the flow band. "+stop+" now."
		return stop+" now. The joint is flowing."
	if drag or carried:return "Move the link to the "+("parts tray." if drag=="board" or carried=="board" else "center of the empty footprint.")
	if note_left>0.:return note
	if not Micro.grounded(m):
		if not m.earth:return "Switch on the ESD mat. All three lights must be on to unlock the station."
		if not m.strap:return "Switch on the wrist strap to complete the grounding setup."
		return "Clamp the board in place to unlock the station."
	if Micro.complete(m):
		if practice:return "Link verified. Try a fresh board, rework a pad or finish practice."
		return "Link verified. Return to the board when ready. More work needs another check."
	if cozy:
		if assist and tool in ["wick","solder"] and (Micro.accepts(m,tool,0) or Micro.accepts(m,tool,1)):
			return "Tap a pad to heat. Tap again inside the green band." if tool=="wick" else "Tap a coated pad. Tap again in the green band."
		if m.link=="empty":return "With tweezers, move the spare from the parts tray to the center of L1."
		if m.link=="original" and Micro.loose(m):return "Both pads are clear. Move L1 to the parts tray with tweezers."
		if m.link=="original":return "Use the wick on each end. Stop heating in the green band."
		if Micro.COLD in m.joints or Micro.BRIDGE in m.joints:return "Clear the poor joint with the wick. Recoat it before soldering."
		if Micro.joined(m):return "Choose Check, then touch A and B with the probes."
		if not m.flux[0] and m.joints[0]==0 or not m.flux[1] and m.joints[1]==0:return "Use Flux to coat each bare end before soldering."
		return "Use Solder on each coated pad. Stop heating in the green band."
	match tool:
		"wick","solder":
			if assist:return "Tap a pad to heat it. Tap again in the green band to stop."
			return "Hold at either pad. Release in the green band. A and B heat at different rates."
		"tweezers":return "Move an unbonded link between the L1 body and parts tray."
		"flux":return "Apply a coat to the selected bare joint on the spare link."
		"check":return "Touch each pad once. Compare the return at both ends of the link."
	return ""

