extends Node3D
## Scene adapter for a live, manually serviced specialist contract.
## The outer game owns career state, navigation, pause, narration and saves.
## Captures own a press until its release, cancellation or focus loss.
signal changed
signal leave

const C=preload("res://specialists/catalog.gd")
const K=C.Kit
const N=preload("res://specialists/notes.gd")
const Reach=preload("res://specialists/targets.gd")
const Stroke=preload("res://specialists/gesture.gd")
const Hud=preload("res://specialists/hud.gd")
const Stage=preload("res://specialists/platform.gd")
const Bindings=preload("res://ui/bindings.gd")
const TRIAL_CUE:={
	"loop":"sample","glow":"power","vista":"slide",
	"gust":"fan_in","level":"observe","pen":"flow",
	"iris":"fixture","halo":"orbit_move","sun":"probe_live",
	"whorl":"orbit_pick","reef":"orbit_hit","atlas":"orbit_clear","beacon":"lab_launch"
}
const WORK_CUE:={"drive":"anchor","clean":"swab","ribbon":"ribbon","bridge":"solder",
	"orbit":"orbit_move","weave":"orbit_pick","chorus":"orbit_hit"}
var game
var s:Dictionary
var platform:=Stage.new()
var hud:=Hud.new()
var layer:=CanvasLayer.new()
var reach:=Reach.new()
var capture:Stroke
var pointer:=Vector2(-1.,-1.)
var hovered:Dictionary={}
var button:=""
var focus:=""
var panning:=false
var active:=false
var voice:=""
var was_moving:=false
var cue_time:=0.
var last_step:=-1

func setup(host,state:Dictionary):
	if active or game!=null:return
	game=host
	if not C.valid(state):
		leave.emit()
		return
	s=state
	add_child(platform)
	platform.prepare(s,game.ui,game.reduced)
	if not platform.started:
		leave.emit()
		return
	layer.layer=7
	add_child(layer)
	layer.add_child(hud)
	hud.setup(self)
	active=true
	_sync_hover()
	if not s.isolated and not s.signed and not s.survey:
		var opening:bool=K.tier(s.id)==1 and ("d" not in game or "spec1" not in game.d.career.heard)
		_say("spec1" if opening else "spec_"+s.id)
	if s.open and N.complete(s) and s.tray==-1:_say(_check_voice())

func key(k:int)->String:
	return Bindings.cap(Bindings.label(game.bindings,k))

func _available()->bool:
	if not active or not is_instance_valid(game):return false
	if game.mode!="specialist" or game.exiting or not game.active_window:return false
	if "specialist_departing" in game and game.specialist_departing:return false
	return true

func caption(copy:String,duration:float):
	if active:hud.caption(copy,duration)

func _say(id:String):
	if game.has_method("special_say"):
		voice=id
		game.special_say(id)

func replay_guide():
	if not _available():return
	# F3 must also work with coaching or audio disabled. Bring back the
	# log so path numbers and measurements stay visible after the hint.
	var control:String=hovered.get("code","")
	var line:=N.instruction(s,platform.pane,platform.glass,control)
	if line=="spec_"+s.id and voice=="spec1" and not s.survey:line=voice
	hud.folded=false
	voice=line
	game.special_say(line,true)
	hud.queue_redraw()

func _check_voice()->String:
	return "spec"+str(K.tier(s.id))+"_check"

func _stop_voice(keep_instruction:=false):
	if voice and game.has_method("special_cancel"):game.special_cancel()
	if not keep_instruction:voice=""
	if active:hud.caption("",0.)

func _sound(cue:String):
	if cue and is_instance_valid(game.cues):game.cues.play(cue)

func _drop():
	if capture:
		capture.cancel()
		capture=null
	panning=false
	button=""
	_focus("")
	hud.queue_redraw()

func _exit_tree():
	if active:
		lost_focus()
		active=false

func _notification(what:int):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and active:lost_focus()

func lost_focus():
	if not active:return
	_drop()
	_stop_voice(true)
	pointer=Vector2(-1.,-1.)
	hovered={}
	hud.hover=""

func _leave():
	if not active:return
	lost_focus()
	voice=""
	active=false
	leave.emit()

func _sync_hover():
	if not active:return
	reach.visible(platform)
	var old:=hovered
	if capture:hovered=capture.hit
	elif focus:hovered=reach.find(focus)
	else:hovered=reach.over(pointer) if not hud.hit(pointer) else {}
	if not hovered and old or hovered and hovered.get("key")!=old.get("key"):hud.queue_redraw()

func _process(dt:float):
	if not _available():return
	var delta:=minf(dt,.077)
	var moving:=platform.busy()
	cue_time=maxf(.0,cue_time-delta)
	if capture:
		capture.step(delta)
		if capture.stale:_drop()
		elif capture.hit.feel not in Stroke.CLICK and cue_time<=.0:
			var notch:=roundi(capture.dial)
			if notch!=last_step:
				last_step=notch
				if capture.hit.code in ["adjust","scan","run"]:_sound("lab_pick")
				cue_time=.077
	platform.frozen=hud.help
	var previous_dial:=platform.face.dial
	platform.step(delta)
	hud.tick(delta)
	if moving or was_moving or not is_equal_approx(previous_dial,platform.face.dial):
		_sync_hover()
		hud.queue_redraw()
	was_moving=moving

func _input(event:InputEvent):
	if not _available():return
	if event is InputEventKey:
		if not event.pressed or event.echo:return
		var physical:int=event.physical_keycode if event.physical_keycode else event.keycode
		if physical in [KEY_F11,KEY_F3] or Bindings.mute_event(game,event):return
		var logical:=Bindings.logical(game.bindings,physical)
		_key(physical,logical,event.shift_pressed)
	elif event is InputEventMouseButton:_mouse(event)
	elif event is InputEventMouseMotion:_move(event)
	else:return
	get_viewport().set_input_as_handled()

func _key(raw:int,logical:int,shift:bool):
	if raw==KEY_ESCAPE:
		if hud.help:_ui("keys")
		elif capture or panning or button:
			_drop()
			_sound("cancel")
		elif platform.pane!=-1 and not platform.busy():_ui("retract")
		else:_leave()
		return
	if raw==KEY_F1:
		if not platform.busy():_ui("keys")
		return
	if platform.busy() or panning or button:return
	if raw==KEY_TAB:
		if capture:_drop()
		_cycle(-1 if shift else 1)
		return
	if raw in [KEY_ENTER,KEY_KP_ENTER]:
		if capture:
			if capture.keyboard:
				if capture.ready:_finish()
				else:
					# Keep a partial turn. Early confirmation must not undo a
					# physical step while leaving its old amount on screen.
					_sound("error")
					hud.queue_redraw()
			return
		if focus and hud.areas.has(focus):
			_ui(focus)
			return
		var item:=reach.find(focus)
		if item and not hud.help:
			_start(item,item.point,true)
			if item.feel in Stroke.CLICK:_finish()
		return
	if owns_arrow(raw):
		if capture and not capture.keyboard:return
		if not capture:
			var item:=reach.find(focus)
			_start(item,item.point,true)
		if capture:
			capture.key_step(-1 if raw in [KEY_LEFT,KEY_UP] else 1)
			hud.queue_redraw()
		return
	if hud.help:return
	if logical==KEY_R:
		_drop()
		platform.home()
		_sound("reset")
		_sync_hover()
	elif logical==KEY_H:_ui("hint")
	elif logical==KEY_J:_ui("log")

# A dial can claim the arrows. Buttons and switches have only one action,
# so a key assigned to the log, guide, mute or reset stays usable there.
func owns_arrow(raw:int)->bool:
	if raw not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] or hud.help:return false
	if capture:return true
	if not focus:return false
	var item:=reach.find(focus)
	return not item.is_empty() and item.feel not in Stroke.CLICK

func focus_hint()->String:
	if not focus or hud.help or platform.busy():return ""
	if hud.areas.has(focus):return "Press Enter to choose this button."
	var item:=reach.find(focus)
	if item.is_empty():return ""
	if item.feel in Stroke.CLICK:return "Enter   ·   "+str(item.verb)
	return Stroke.key_hint(item)

func _focus(id:String):
	focus=id
	hud.focus=id
	hud.queue_redraw()

func _cycle(direction:int):
	var choices:=[]
	if not hud.help:
		for target in reach.hits:choices.append(target.key)
	for key_id in hud.areas:choices.append(key_id)
	if choices.is_empty():return
	var idx:=choices.find(focus)
	if idx<0:idx=-1 if direction>0 else 0
	_focus(choices[posmod(idx+direction,choices.size())])
	var target:=reach.find(focus)
	if target:
		if not Rect2(40.,111.,924.,503.).has_point(target.point):
			platform.pan_to(target.point)
	_sync_hover()
	_sound("board")

func _move(event:InputEventMouseMotion):
	pointer=event.position
	if capture and capture.keyboard:return
	if focus:_focus("")
	if panning:
		platform.translate_by(event.relative)
		_sync_hover()
		hud.queue_redraw()
		return
	if capture:capture.point(pointer)
	hud.popup(pointer)
	_sync_hover()

func _mouse(event:InputEventMouseButton):
	pointer=event.position
	if event.button_index==MOUSE_BUTTON_RIGHT:
		if event.pressed:
			if hud.help or platform.busy():return
			_drop()
			panning=true
		else:panning=false
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed and not capture and not button and not hud.help and not platform.busy():
			var k:=1.17 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.17
			platform.zoom_at(platform.zoom*k,pointer)
			_sync_hover()
			hud.queue_redraw()
			if cue_time<=0.:_sound("zoom")
			cue_time=.161
		return
	if event.button_index!=MOUSE_BUTTON_LEFT or panning:return
	if event.pressed:
		if capture and capture.keyboard:_drop()
		if capture or button:return
		_focus("")
		button=hud.hit(pointer)
		if button:return
		if platform.busy() or hud.help:return
		_sync_hover()
		if hovered:_start(hovered,pointer)
		elif not hud.folded:hud.report("Move over a control or press "+key(KEY_H)+" to see the active targets.",false,2.1)
		return
	if button:
		var stored:=button
		button=""
		if stored==hud.hit(pointer) and stored!="block":_ui(stored)
		return
	if capture and not capture.keyboard:
		capture.point(pointer)
		_finish()

func _start(target:Dictionary,at:Vector2,keys:=false):
	if capture or platform.busy() or hud.help:return
	capture=Stroke.new()
	capture.start(platform,target,at,keys,game.assist)
	last_step=roundi(capture.dial)
	hud.report("",false,.0)
	if target.code=="turn":_sound("driver")
	elif target.code=="lift":_sound("unslot")
	elif target.feel in ["guide","sweep","dial","rotor","ring","slide","thermal"]:_sound("lab_pick")
	hud.queue_redraw()

func _finish():
	var cmd:=capture.result()
	var message:=capture.message()
	capture.cancel()
	capture=null
	if not cmd:
		hud.report(message,true)
		_sound("error")
	elif cmd.op=="view":_view(cmd.at)
	else:_commit(cmd)
	_sync_hover()
	hud.queue_redraw()

func _view(at:int):
	_stop_voice()
	_focus("")
	platform.view(at)
	hud.folded=false
	hud.report("",false,.0)
	_sound("scope_in" if at>=0 else "scope_out")
	if at>=0 and K.tier(s.id)>1:_say("spec"+str(K.tier(s.id)))
	_sync_hover()

func _ui(op:String):
	if platform.busy() and op!="exit":return
	if capture:_drop()
	match op:
		"keys":
			hud.help=not hud.help
			_stop_voice(true)
			_sound("guide_open" if hud.help else "back")
		"log":
			hud.folded=not hud.folded
			_sound("slide" if hud.folded else "shut")
		"hint":
			hud.guide=not hud.guide
			_sound("guide")
		"exit","finish":
			_leave()
			return
		"retract":_view(-1)
		"sign":_commit(C.request(s,"sign"))
		_:
			if op in ["mark0","mark1","mark2"]:
				var slot:=op.right(1).to_int()
				_commit(C.request(s,"select",-1,s.marked^(1<<slot)))
	_focus("")
	_sync_hover()
	hud.queue_redraw()

func _commit(cmd:Dictionary):
	var previous:=s.duplicate(true)
	var issue:=C.act(s,cmd)
	if issue:
		if cmd.op=="scan" and cmd.rev==s.rev:platform.attempt(cmd.at,cmd.to)
		# Needing another reading is part of the investigation. Reserve
		# the warning and failed-call cue for a recorded contradiction.
		if cmd.op=="sign" and cmd.rev==s.rev and issue==C.next_evidence(s):
			_stop_voice()
			hud.report("Keep testing. Fee unchanged at "+hud.fee_label(s)+".",false)
			_sound("guide")
		else:
			hud.report(issue,true)
			_sound("error")
		return
	var at:int=cmd.get("at",-1)
	platform.commit(previous,cmd.op,at)
	_feedback(cmd,previous,at)
	if cmd.op not in ["run","scan","adjust"]:_focus("")
	if s.rev!=previous.rev:changed.emit()

func _feedback(cmd:Dictionary,old:Dictionary,at:int):
	var op:String=cmd.op
	var slip:bool=hud.charge_count(s)>hud.charge_count(old)
	var status:=""
	var cue:=""
	match op:
		"run":
			if s.proof==7:
				_stop_voice()
				status="Verified. All three readings match."
				cue="lab_pass"
				hud.folded=false
			else:
				var now:=K.response(s.id,s.roll,at,K.faults(s.id,s.roll)&~s.fixed)
				status="%s    ·    %s %s    /    Reference %s"%[K.mark(s.id,at),now,K.display_unit(s.id,now),K.standard(s.id,at)]
				cue=TRIAL_CUE[s.id]
		"plug":
			_stop_voice()
			cue="isolate" if s.isolated else "energize"
			hud.folded=false
		"turn":
			if voice in ["spec_secure","spec_release"] and s.locks in [0,C.full_mask(s.id)]:_stop_voice()
			cue=("turn_loosen" if cmd.to else "turn_tighten")+str(at)
		"case":
			if voice in ["spec_lower","spec_uncover"]:_stop_voice()
			hud.folded=false
			cue="lift" if s.open else "refit"
		"scan":
			_stop_voice()
			status="Reading locked on "+K.module(s.id,at)+"."
			cue="observe"
		"select":
			status="Marked   "+K.codes(s.marked) if s.marked else "Selection cleared."
			cue="pin"
		"sign":
			_stop_voice()
			if s.signed:
				cue="agreement"
				status="Diagnosis recorded   ·   Current fee "+hud.fee_label(s)
			else:
				cue="board_short"
				status="Review the marked rows in the log."
		"lift":
			_stop_voice()
			cue="board_lift"
			hud.folded=false
			if N.active_tools(s):_say("spec_"+K.repair(s.id,at))
		"seat":
			_stop_voice()
			cue="board_seat"
			if N.complete(s):_say(_check_voice())
		"adjust":
			var kind:=K.repair(s.id,at)
			var reset:bool=kind in ["bridge","weave"] and s.work[at]==0
			cue="board_short" if reset else WORK_CUE[kind]
			if reset:status="Point missed. Restart the path."
		"bond":
			_stop_voice()
			if s.fixed&(1<<at):
				cue="board_pass"
				status="Calibration held. Press FIT to return the card."
			else:
				cue="board_short"
				status="Calibration outside tolerance. Check the marks."
	if cue=="board_short":
		# A broken trace counts as soon as the wrong stud is touched,
		# even before SET. Keep the receipt visible over the lift hint.
		if op=="adjust":_stop_voice()
		hud.folded=false
		var amount:=hud.fee_label(s)
		var was:=hud.fee_label(old)
		var cost:="Fee unchanged at "+amount if amount==was else was+" → "+amount
		if slip:cost="Correction recorded   ·   "+cost
		status=cost+"   ·   "+status
	hud.report(status,cue=="board_short",3.1 if slip else 2.2)
	_sound(cue)

