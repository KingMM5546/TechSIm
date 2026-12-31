extends Control
## A portrait ticket, a six-part assembly and three manually operated tests.
## Only Commission mutates the draft. Camera motion, half-finished tests and
## controls stay in this session, so they cannot turn into a saved verdict.
const Parts=preload("res://lab/parts.gd")
const Commission=preload("res://lab/commission.gd")
const Stage=preload("res://ui/design/model.gd")
const Face=preload("res://ui/design/canvas.gd")
const TABS:=["parts","tests","compare"]
const Service=preload("res://ui/design/service.gd")
const VIEWS:=["closed","open","service"]
const METRICS:={"heat":"temp","noise":"noise","speed":"pace"}
const DIAL:=Vector2(954.,475.)
const LEAD:=Rect2(879.,393.,56.,56.)
const MIC_START:=910.
const MIC_LENGTH:=300.
signal changed
signal close_requested
signal submit_requested
var g
var record:Dictionary
var brief:Dictionary
var brief_index:=0
var stage:=Stage.new()
var canvas:=Face.new()
var tab:="parts"
var slot:=0
var tool:="heat"
var modal:=""
var pointer:=Vector2(-100.,-100.)
var hover:=""
var held:=""
var focus:=""
var note:=""
var note_time:=0.
var warning:=false
var preview_pin:=false
var readout:Dictionary={}
var old_readout:Dictionary={}
var conflicts:Array=[]
var running:=false
var progress:=0.
var probe:=-1
var mic:=4
var minutes:=5
var picked:=-1
var _live:=false
var _start:=Vector2.ZERO
var _last:=Vector2.ZERO
var _distance:=0.
var _angle:=0.
var _drive:=0.
var _radial:=false
var _right:=false
var _pressed_part:=-1
var _reason:=""
var _elapsed:=0.
var _run_parts:Array=[]

func setup(game,state:Dictionary,index:int):
	assert(Commission.valid(state,index),"A studio needs a valid commission")
	g=game
	record=state
	_reference_settings()
	brief_index=index
	brief=Commission.BRIEFS[index]
	position=Vector2.ZERO
	size=Vector2(1280,720)
	mouse_filter=MOUSE_FILTER_STOP
	stage.attach(self,g.reduced)
	canvas.attach(self)
	add_child(canvas)
	_live=true
	if record.submitted:tab="compare"
	elif record.measured and not Commission.full(record):
		tab="tests"
		for id in Commission.TESTS:
			if not id in record.measured:
				tool=id
				break
	_refresh()

func _reference_settings():
	# Completed rows were sampled under these reference conditions. Show
	# their exact settings after restoring, re-opening or archiving a build.
	probe=0 if "heat" in record.measured else -1
	if "noise" in record.measured:mic=10
	if "speed" in record.measured:minutes=15

func _refresh():
	conflicts=Parts.conflicts(record.draft.parts)
	_reason=Commission.missing(record)
	readout=Parts.measure(record.draft.parts)
	old_readout=Parts.measure(record.baseline.parts) if record.baseline else {}
	stage.rebuild(visible_draft(),brief.model)
	canvas.queue_redraw()

func visible_draft()->Dictionary:
	return record.baseline if preview_pin and record.baseline else record.draft

func _commit():
	assert(Commission.valid(record,brief_index),"Invalid studio action")
	_refresh()
	changed.emit()

func _cue(id:String):
	if g.cues:g.cues.play(id)

func _say(text:String,problem:=false):
	note=text
	note_time=4.5
	warning=problem
	canvas.queue_redraw()

func _reset_grip():
	held=""
	_right=false
	_distance=0.
	_pressed_part=-1

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and _live:
		_reset_grip()
		hover=""
		picked=-1
		# Cancel an unfinished click or drag. A timed instrument that the
		# player already started can keep sampling without a held input.
		canvas.queue_redraw()

func _process(delta:float):
	if not _live or g.mode!="studio" or not is_visible_in_tree():return
	var dt:=minf(.08,delta)
	var paint:=stage.step(dt,running)
	if stage.listen(mic if tab=="tests" and tool=="noise" and not conflicts else -1):paint=true
	if note_time>0.:
		note_time=maxf(0.,note_time-dt)
		if note_time<=0.:paint=true
	if running and stage.seated() and stage._power:
		_elapsed+=dt
		progress=clampf(_elapsed/(1.25 if g.reduced else 2.6),0.,1.)
		paint=true
		if progress>=1.:_finish()
	if paint:
		if hover=="model" and not held and not running:picked=stage.hit(pointer)
		canvas.queue_redraw()

func targets(behind:=false)->Dictionary:
	var out:={}
	if modal and not behind:
		if modal=="fit":
			for i in conflicts.size():out["conflict"+str(i)]=Rect2(344.,232.+i*47.,592.,43.)
			out.cancel=Rect2(344.,571.,592.,47.)
		else:
			out.cancel=Rect2(375.,488.,198.,52.)
			out.confirm=Rect2(587.,488.,318.,52.)
		return out
	for i in 3:
		out[TABS[i]]=Rect2(313.+i*165.,16.,157.,48.)
	out.leave=Rect2(1098.,16.,162.,48.)
	for i in 6:
		out["slot"+str(i)]=Rect2(30.,375.+i*41.,251.,38.)
	for i in 3:
		out[VIEWS[i]]=Rect2(448.+i*131.,95.,126.,36.)
	out.model=Stage.VIEW
	if not running and not preview_pin and not record.submitted:
		if tab=="parts" or tab=="tests" and tool=="heat" and not conflicts:out.merge(stage.sites())
		for i in stage.rig.out:out["well"+str(i)]=stage.well(i)
	out.smaller=Rect2(695.,546.,43.,34.)
	out.larger=Rect2(743.,546.,43.,34.)
	out.home=Rect2(791.,546.,49.,34.)
	if not record.submitted and not preview_pin and not running:
		for i in 5:out["paint"+str(i)]=Rect2(434.+i*48.,581.,45.,44.)
		if service_action()>=0:out.handle=Rect2(502.,546.,182.,34.)
	if tab=="parts":
		for i in 4:out["pick"+str(i)]=Rect2(879.,192.+i*77.,367.,71.)
		out.fit=Rect2(879.,504.,367.,111.)
	if tab=="tests":
		for i in 3:out[Commission.TESTS[i]]=Rect2(879.+i*124.,143.,119.,55.)
		if not record.submitted:
			if not running and not conflicts:
				match tool:
					"heat":
						out.lead=LEAD
						if probe>=0 and stage.mode>0 and held!="lead":
							var tip:=stage.anchor(probe)
							if Stage.VIEW.grow(-12.).has_point(tip):
								out.lead_tip=Rect2(tip-Vector2(12.,12.),Vector2(24.,24.))
						for i in 3:out["sensor"+str([1,0,4][i])]=Rect2(879.+i*124.,457.,119.,45.)
					"noise":
						out.mic=Rect2(888.,430.,345.,86.)
						out.micbody=Rect2(Stage.VIEW.position+Stage.Acoustic.at(mic)-Vector2(29.,37.),Vector2(58.,147.))
					"speed":
						out.dial=Rect2(894.,424.,120.,104.)
						out.less=Rect2(1050.,466.,87.,47.)
						out.more=Rect2(1145.,466.,87.,47.)
			out.run=Rect2(879.,565.,367.,50.)
	if tab=="compare" and not record.submitted:
		out.pin=Rect2(879.,565.,177.,50.)
		out.restore=Rect2(1065.,565.,181.,50.)
	if tab=="compare" and record.baseline:out.preview=Rect2(879.,511.,367.,44.)
	if running:return out
	if not record.submitted:
		out.reset=Rect2(908.,653.,146.,51.)
		# On an unfinished test the instrument already owns the next action.
		# The footer only offers a switch once the current reading is saved.
		if tab!="tests" or known(tool):out.submit=Rect2(1065.,653.,195.,51.)
	else:out.done=Rect2(1065.,653.,195.,51.)
	out.review=Rect2(20.,653.,221.,51.)
	return out

func at(point:Vector2)->String:
	var areas:=targets()
	for id in areas:
		if id!="model" and areas[id].has_point(point):return id
	if areas.has("model") and Stage.VIEW.has_point(point):return "model"
	return ""

func calibration()->String:
	match tool:
		"heat":
			if probe<0:return "Measure CPU heat at the source. Nearby components can have different temperatures."
			if probe!=0:return "A nearby component can run cooler or hotter than the processor. Move the probe."
		"noise":
			if mic!=10:return "Place the mic at the 1 m listening mark to compare revisions."
		"speed":
			if minutes!=15:return "Set the sustained run to the full 15 minutes."
	return ""

func known(id:String)->bool:
	return id in record.measured

func value(test:Dictionary,id:String)->float:
	return float(test[METRICS[id]])*(.1 if id=="noise" else 1.)

func passed(id:String)->bool:
	return value(readout,id)>=value(brief,id) if id=="speed" else value(readout,id)<=value(brief,id)

func curve(id:String,t:float,prior:=false)->float:
	# Interpolate a repeatable 15-minute trace. The right-hand sample is
	# always the exact catalog measurement, including thermal throttling.
	var reading:=old_readout if prior else readout
	var finish:=value(reading,id)
	if t>=1.:return finish
	match id:
		"heat":return 23.+(finish-23.)*(1.-exp(-3.5*t))/(1.-exp(-3.5))
		"noise":
			var ramp:=1.-exp(-5.*t)
			return finish-3.8*(1.-ramp)+(.75*sin(14.*t)+.45*sin(63.*t)+.22*cos(128.*t))*(1.-t)
		"speed":
			var design:Dictionary=record.baseline if prior else record.draft
			var cpu:Dictionary=Parts.CPUS[design.parts[0]]
			var ram:Dictionary=Parts.MEMORY[design.parts[2]]
			var peak:=float(cpu.pace+ram.pace)
			var path:=maxf(finish,peak-maxf(0.,curve("heat",t,prior)-78.)*2.)
			return path*(.84+.16*smoothstep(0.,.14,t))+.75*sin(40.*t)*(1.-t)
	return finish

func _start_run():
	if running or record.submitted:return
	if conflicts:
		_popup("fit")
		return
	if stage.rig.out:
		_refit_notice()
		return
	var reason:=calibration()
	if reason:
		_say(reason,true)
		_cue("lab_warn")
		return
	_run_parts=record.draft.parts.duplicate()
	if stage.mode==2:
		stage.show(1)
		_cue("board_seat")
	running=true
	progress=0.
	_elapsed=0.
	note_time=0.
	focus=""
	_cue("lab_test")

func _abort():
	_reset_grip()
	running=false
	stage.step(0.,false)
	progress=0.
	_say("Run stopped. Existing measurements are unchanged.")
	_cue("line_stop")

func _finish():
	# A press arriving in the last instant of a run belongs to that run
	# alone. Never let its release trigger a newly available control.
	if held not in ["model","smaller","larger","home"]:_reset_grip()
	running=false
	stage.step(0.,false)
	if _run_parts!=record.draft.parts or calibration() or not Commission.record(record,tool):
		_say("This draft changed. Check fit before measuring again.",true)
		return
	_commit()
	if passed(tool):
		_cue("lab_pass")
		if Commission.full(record):
			if _reason:_say(_reason+". Review this revision before submitting.",true)
			else:_say("All targets met. Review the design and send it to "+brief.owner+".")
		else:_say("This reading meets the brief. It’s saved with this revision.")
	else:
		_cue("lab_warn")
		if tool=="heat" and readout.temp>=Parts.THERMAL_LIMIT:
			_say("Thermal limit reached. Heat reduces sustained speed in this simulation.",true)
		else:_say("This reading misses the brief. You can test the other limits before revising.",true)

func _popup(id:String):
	_reset_grip()
	focus="cancel"
	hover=""
	modal=id
	_cue("guide_open")
	canvas.queue_redraw()

func _confirm():
	var action:=modal
	modal=""
	focus=""
	if action=="pack":
		_leave()
		return
	if action=="submit":
		if not stage.rig.out and not record.submitted and not Commission.missing(record):
			submit_requested.emit()
		return
	if action=="reset" and Commission.reset(record):
		preview_pin=false
		tab="parts"
		slot=0
		probe=-1
		stage.clear_parts()
		_commit()
		_say("Starter design restored. Run fresh measurements on these parts.")
		_cue("lab_recycle")
	elif action=="pin":_pin()
	elif action=="restore":_restore()

func _pin():
	if Commission.pin(record):
		preview_pin=false
		_commit()
		_cue("lab_pass")
		_say("Pinned a copy of this design, finish and all three readings.")

func _restore():
	var swap:=Commission.full(record)
	if Commission.restore(record):
		stage.clear_parts()
		preview_pin=false
		_reference_settings()
		_commit()
		_cue("lab_build")
		_say("Swapped the two tested revisions." if swap else "Restored the pinned design and its original measurements.")

func _section(id:String):
	_reset_grip()
	var redraw:=preview_pin
	preview_pin=false
	tab=id
	focus=""
	note_time=0.
	if redraw:_refresh()
	_cue("directory")

func service_action()->int:
	if record.submitted or preview_pin or running:return -1
	if tab=="parts":
		var current:int=stage.rig.action_for(slot)
		return current if current>=0 else stage.rig.refit()
	if stage.rig.out:return stage.rig.refit()
	if tab=="tests" and tool=="heat" and not conflicts:return Service.COOLER
	return -1

func _open_tray():
	if stage.mode!=2:stage.show(2)

func _refit_notice():
	_open_tray()
	var i:=stage.rig.refit()
	_say(stage.rig.verb(i)+" from the tray before continuing.",true)
	_cue("lab_warn")

func _move_part(i:int):
	if running or record.submitted or preview_pin or i<0:return
	if i==Service.CASE:
		_slot(i)
		return
	_open_tray()
	var next:=stage.rig.action_for(i)
	if next!=i:
		_say(stage.rig.verb(next)+" first.",true)
		_cue("lab_warn")
		return
	var keep_goal:=_service_goal()
	if not stage.transfer(i):return
	if not keep_goal:slot=i
	var out:bool=i in stage.rig.out
	if out and i==probe:probe=-1
	_cue("board_lift" if out else "board_seat")
	if tab=="tests" and i==Service.COOLER and out and probe!=Service.CPU:
		_say("CPU exposed. Attach the probe to the chip, then refit the cooler.")
	elif out:
		_say(Parts.CATEGORIES[i]+" in the tray. Choose a replacement or click the part to refit it.")
	elif stage.rig.out:
		if tab=="parts":slot=stage.rig.refit()
		_say(Parts.CATEGORIES[i]+" fitted. "+stage.rig.verb(stage.rig.refit())+" next.")
	else:
		_say("All parts fitted. The CPU sensor stays connected." if probe==Service.CPU else "All parts fitted.")
	hover=""
	picked=-1

func _service_goal()->bool:
	return tab=="parts" and (slot==Service.CASE or slot==Service.BOARD or slot==Service.CPU) and not stage.rig.ready_to_change(slot)

func _leave():
	running=false
	_live=false
	close_requested.emit()

func _slot(i:int):
	_section("parts")
	slot=i
	if record.submitted:
		stage.show(0 if i==Service.CASE else 1)
	else:
		_open_tray()

func _select(i:int):
	if record.submitted:
		_say("Archived designs remain as commissioned.")
		return
	if i==record.draft.parts[slot]:return
	if not stage.rig.ready_to_change(slot):
		_open_tray()
		_say(stage.rig.verb(stage.rig.action_for(slot))+" first. Choose the replacement with the part in the tray.",true)
		_cue("lab_warn")
		return
	var was_tested:bool=not record.measured.is_empty()
	var first_pin:bool=Commission.full(record) and not record.baseline
	if not Commission.choose(record,slot,i):return
	probe=-1
	progress=0.
	_commit()
	_cue("board_seat")
	if conflicts:_say(conflicts[0][2],true)
	elif first_pin:_say("Previous results pinned for comparison. Test this revision again.")
	elif was_tested:_say("Parts changed. This revision needs fresh measurements.")
	else:note_time=0.

func _mic_at(x:float):
	var n:=clampi(roundi((x-MIC_START)*12./MIC_LENGTH)+2,2,14)
	if mic!=n:
		mic=n
		_cue("sample")
		note_time=0.

func _time_at(n:int):
	if minutes==clampi(n,1,20):return
	minutes=clampi(n,1,20)
	note_time=0.
	_cue("sample")

func _dial_at(point:Vector2):
	if _radial:
		if point.distance_to(DIAL)<8.:return
		var theta:float=(point-DIAL).angle()
		_drive=clampf(_drive+angle_difference(_angle,theta)*19./(PI*1.5),1.,20.)
		_angle=theta
		_time_at(roundi(_drive))
	else:
		var d:=point-_start
		_time_at(roundi(_drive+(d.x if absf(d.x)>absf(d.y) else -d.y)/7.))

func lead_target()->int:
	if hover.begins_with("site"):return hover.trim_prefix("site").to_int()
	if hover=="model":return stage.hit(pointer)
	return -1

func _drop_lead():
	# The move is provisional until release. An aborted drag cannot clear a
	# previous attachment or activate whichever control is beneath the tip.
	var target:=lead_target()
	var from_socket:=LEAD.has_point(_start)
	# A coalesced mouse-up can be delivered at a different position without
	# an intervening motion event. It is still a drag, never a disconnect.
	var tapped:=maxf(_distance,pointer.distance_to(_start))<5. and (not from_socket or hover=="lead")
	var stowed:=not from_socket and hover=="lead"
	_reset_grip()
	if tapped or stowed:_toggle_lead()
	elif target>=0:
		_bind(target)
	else:
		_say("No change. Release the lead over a component or its number.")
		_cue("back")

func _toggle_lead():
	if probe!=-1:
		probe=-1
		_cue("board_lift")
		note_time=0.
	else:
		stage.show(2)
		_say("Drag the lead to a part or its number. Click a source to connect without dragging.")

func _bind(i:int):
	if running or record.submitted or conflicts or i not in range(6):return
	if i in stage.rig.out:
		_say("Refit the "+Service.LABEL[i]+" before connecting the probe.",true)
		_cue("lab_warn")
		return
	if i==Service.CPU and not stage.rig.exposed(i) and probe!=i:
		_open_tray()
		_say("Lift the cooler to reach the processor. Attach the CPU probe, then refit the cooler.",true)
		_cue("lab_warn")
		return
	probe=i
	note_time=0.
	if stage.mode==0:stage.show(1)
	if i==Service.CPU and Service.COOLER in stage.rig.out:
		_say("CPU probe attached. Refit the cooler before starting a load test.")
	_cue("observe")

func _click(id:String):
	if not id:return
	if id=="leave" or id=="done":
		if stage.rig.out:_popup("pack")
		else:_leave()
		return
	if modal:
		if id=="cancel":
			modal=""
			focus=""
			_cue("back")
		elif id=="confirm":_confirm()
		elif id.begins_with("conflict"):
			var issue:Array=conflicts[id.trim_prefix("conflict").to_int()]
			modal=""
			_slot(issue[1])
			_say(issue[2],true)
		return
	if id in VIEWS:
		if running and id=="service":
			_say("Stop the run before opening the case.")
			return
		if stage.rig.out and id!="service":
			_refit_notice()
			return
		stage.show(VIEWS.find(id))
		_cue("board_lift" if id!="closed" else "board_seat")
		return
	if id=="smaller" or id=="larger":
		stage.magnify(1. if id=="larger" else -1.)
		_cue("orbit_move")
		return
	if id=="home":
		stage.home()
		_cue("orbit_pick")
		return
	if running:
		if id=="run":_abort()
		else:_say("Stop the active run before switching tools or parts.")
		return
	if id=="handle":
		_move_part(service_action())
		return
	if id.begins_with("well"):
		var i:=id.trim_prefix("well").to_int()
		if i in stage.rig.out:_move_part(i)
		return
	if id.begins_with("site"):
		var selected_slot:=id.trim_prefix("site").to_int()
		if tab=="tests":_bind(selected_slot)
		else:
			slot=selected_slot
			_move_part(selected_slot)
		return
	if id=="model":
		var i:=stage.hit(pointer)
		if i<0:return
		if tab=="tests" and tool=="heat" and not record.submitted and not conflicts:_bind(i)
		elif tab=="parts" and stage.mode==2 and not record.submitted:
			slot=i
			_move_part(i)
		elif not preview_pin:_slot(i)
		return
	if id in TABS:
		_section(id)
		return
	if id.begins_with("slot"):
		_slot(id.trim_prefix("slot").to_int())
		return
	if id.begins_with("pick"):
		_select(id.trim_prefix("pick").to_int())
		return
	if id.begins_with("paint"):
		if Commission.paint(record,id.trim_prefix("paint").to_int()):
			_commit()
			_cue("lab_pick")
			_say("Finish changed. Paint does not affect the measured results.")
		return
	if id in Commission.TESTS:
		tool=id
		focus=""
		progress=0.
		note_time=0.
		_cue("lab_pick")
		return
	if id.begins_with("sensor"):
		_bind(id.trim_prefix("sensor").to_int())
		return
	match id:
		"more":_time_at(minutes+1)
		"less":_time_at(minutes-1)
		"lead":_toggle_lead()
		"review","fit":_popup("fit")
		"run":_start_run()
		"reset":_popup("reset")
		"submit":
			if stage.rig.out:
				_refit_notice()
				return
			if preview_pin:
				preview_pin=false
				_refresh()
			if not _reason:_popup("submit")
			elif conflicts:_popup("fit")
			else:
				if Commission.full(record):
					_section("compare")
					_say(_reason,true)
					_cue("lab_warn")
				else:
					_section("tests")
					for id0 in Commission.TESTS:
						if not known(id0):
							tool=id0
							break
		"pin":
			if stage.rig.out:
				_refit_notice()
				return
			if not Commission.full(record):
				_say("Finish all three measurements before pinning a revision.",true)
			elif record.baseline and record.baseline!=record.draft:_popup("pin")
			else:_pin()
		"restore":
			if not record.baseline:_say("Pin a tested design first.",true)
			elif record.draft==record.baseline and Commission.full(record):_say("This is the pinned design.")
			else:_popup("restore")
		"preview":
			if stage.rig.out:
				_refit_notice()
				return
			preview_pin=not preview_pin
			_refresh()
			_cue("lab_pick")

func _button(event:InputEventMouseButton):
	var b:=event.button_index
	if b in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if not event.pressed:return
		var n:=1 if b==MOUSE_BUTTON_WHEEL_UP else -1
		if hover=="model" or hover.begins_with("site"):stage.magnify(n)
		elif hover in ["dial","less","more"]:_time_at(minutes+n)
		elif hover in ["mic","micbody"]:_mic_at(MIC_START+(mic+n-2)*MIC_LENGTH/12.)
		return
	if b not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:return
	if event.pressed:
		if held=="lead" and b==MOUSE_BUTTON_RIGHT:
			_reset_grip()
			_cue("back")
			return
		if held:return
		if b==MOUSE_BUTTON_RIGHT and hover not in ["model","lead_tip"] and not hover.begins_with("site"):
			if modal:_click("cancel")
			return
		held="model" if b==MOUSE_BUTTON_RIGHT and hover.begins_with("site") else hover
		if hover=="lead_tip":held="model" if b==MOUSE_BUTTON_RIGHT else "lead"
		_pressed_part=stage.hit(pointer) if held=="model" else -1
		focus=""
		_right=b==MOUSE_BUTTON_RIGHT
		_distance=0.
		_start=pointer
		_last=pointer
		if held=="lead":
			note_time=0.
			if stage.mode!=2 and probe<0:stage.show(2)
			_cue("lab_pick")
		if held=="mic":_mic_at(pointer.x)
		if held=="micbody":_drive=mic
		if held=="dial":
			_radial=pointer.distance_to(DIAL)>11.
			_drive=float(minutes)
			_angle=(pointer-DIAL).angle()
	elif _right==(b==MOUSE_BUTTON_RIGHT):
		if held=="lead":
			_drop_lead()
			return
		var id:=held
		var can_click:=not _right and id==hover and maxf(_distance,pointer.distance_to(_start))<5.
		if id=="model":can_click=can_click and _pressed_part==stage.hit(pointer)
		_reset_grip()
		if can_click:_click(id)

func _key(event:InputEventKey)->bool:
	var key:int=event.keycode if event.keycode else event.physical_keycode
	if key in [KEY_F11] or preload("res://ui/bindings.gd").mute_event(g,event):return false
	if key==KEY_ESCAPE:
		if held=="lead":
			if event.pressed:
				_reset_grip()
				_cue("back")
			return true
		if not modal and not running:
			if not stage.rig.out:return false
			if event.pressed and not event.echo:_popup("pack")
			return true
		if event.pressed and not event.echo:
			if modal:_click("cancel")
			else:_abort()
		return true
	if not event.pressed:return true
	if event.echo and key not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:return true
	if key==KEY_TAB:
		_reset_grip()
		var ids:=targets().keys()
		# The tip and socket are two handles for the same keyboard command.
		ids.erase("lead_tip")
		if running:ids=["run","closed","open","model","smaller","larger","home","leave"]
		var i:=ids.find(focus)
		focus=ids[posmod(i+(-1 if event.shift_pressed else 1),ids.size())] if i>=0 else (ids.back() if event.shift_pressed else ids.front())
		return true
	if key in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER] and focus:
		if targets().has(focus):
			var activated:=focus
			# A keyboard activation never picks an unrelated part behind the
			# stationary mouse cursor. Component callouts have their own focus.
			_click("home" if activated=="model" else activated)
			if _live and not modal and not focus and targets().has(activated):focus=activated
		return true
	if modal:return true
	if key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		var change:=1 if key in [KEY_RIGHT,KEY_UP] else -1
		if focus in ["mic","micbody"] and targets().has("mic"):_mic_at(MIC_START+(mic-2+change)*MIC_LENGTH/12.)
		elif focus=="dial" and targets().has("dial"):_time_at(minutes+change)
		else:stage.rotate(Vector2(0.,11.*change) if key in [KEY_UP,KEY_DOWN] else Vector2(13.*change,0.))
	elif key>=KEY_1 and key<=KEY_6 and not running:
		_slot(key-KEY_1)
		focus="handle" if service_action()>=0 and not event.shift_pressed else "pick"+str(record.draft.parts[slot])
	elif key in [KEY_EQUAL,KEY_MINUS]:stage.magnify(1. if key==KEY_EQUAL else -1.)
	elif key==KEY_HOME:stage.home()
	return true

func _input(event):
	if not _live or g.mode!="studio" or not is_visible_in_tree():return
	var viewport:=get_viewport()
	if event is InputEventJoypadButton and event.pressed:
		var button:int=event.button_index
		if button==JOY_BUTTON_X and not modal and not held and targets().has("handle"):
			_move_part(service_action())
		elif button==JOY_BUTTON_Y and not modal and not held and not running:_click("service")
		else:
			var map:={JOY_BUTTON_DPAD_LEFT:KEY_TAB,JOY_BUTTON_DPAD_RIGHT:KEY_TAB,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_LEFT_SHOULDER:KEY_1+posmod(slot-1,6),JOY_BUTTON_RIGHT_SHOULDER:KEY_1+posmod(slot+1,6)}
			if not button in map:return
			var ev:=InputEventKey.new()
			ev.keycode=map[button]
			ev.shift_pressed=button==JOY_BUTTON_DPAD_LEFT
			ev.pressed=true
			if not _key(ev) and button==JOY_BUTTON_B:_click("leave")
		viewport.set_input_as_handled()
		if _live:canvas.queue_redraw()
		return
	if event is InputEventKey:
		if _key(event):
			viewport.set_input_as_handled()
			if _live:canvas.queue_redraw()
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):return
	if event is InputEventMouseMotion and event.relative.length_squared()<.0001 and not held:return
	pointer=event.position
	hover=at(pointer)
	if event is InputEventMouseMotion:
		if event.relative.length_squared()>.01 and not held:focus=""
		if held and event.relative.length_squared()>.001:
			_distance=maxf(_distance,pointer.distance_to(_start))
			match held:
				"model":stage.rotate(pointer-_last)
				"mic":_mic_at(pointer.x)
				"micbody":_mic_at(MIC_START+(_drive-2.-(pointer.x-_start.x)/5.8)*MIC_LENGTH/12.)
				"dial":_dial_at(pointer)
			_last=pointer
		picked=stage.hit(pointer) if hover=="model" and not held else -1
	else:_button(event)
	viewport.set_input_as_handled()
	if _live:
		var cursor:=CURSOR_ARROW
		if held=="lead":cursor=CURSOR_CROSS
		elif hover in ["lead_tip","lead","dial"]:cursor=CURSOR_DRAG
		elif hover in ["mic","micbody"]:cursor=CURSOR_HSIZE
		elif hover=="model":cursor=CURSOR_MOVE
		elif hover:cursor=CURSOR_POINTING_HAND
		mouse_default_cursor_shape=cursor
		canvas.queue_redraw()

func status()->String:
	if held=="lead":return "Release on an exposed part or its number. Right-click or press Esc to cancel."
	if note_time>0. and warning:return note
	if focus=="handle" and tab=="parts":return "Enter handles the part. Tab reaches the options, or press Shift with a part number."
	if hover.begins_with("well") or focus.begins_with("well"):return "Click a part in the tray to refit it. Fit the mainboard first and the cooler last."
	if hover=="lead_tip" and not focus:return "Drag to another part or back to the socket. Click to disconnect."
	if tab=="tests" and tool=="heat" and not running and (hover=="lead" or focus=="lead") and not record.submitted and not conflicts:
		return "Click to disconnect. Drag to move the probe." if probe!=-1 else "Lift the cooler, then drag the probe to the exposed CPU or its number."
	if focus=="model":return "Arrow keys turn the model. Use + or − to zoom and Home to reset."
	if focus in ["mic","micbody"]:return "Use the arrows to set microphone distance or drag the mic beside the PC."
	if focus=="dial":return "Use the arrows to set duration or turn the dial."
	var candidate:=focus if focus else hover
	if tab=="parts" and candidate.begins_with("pick") and not record.submitted:
		var idx:=candidate.trim_prefix("pick").to_int()
		if idx!=record.draft.parts[slot]:
			var trial:Array=record.draft.parts.duplicate()
			trial[slot]=idx
			var cost:=Parts.cost(trial)
			for problem in Parts.conflicts(trial):
				if slot==problem[0] or slot==problem[1]:return problem[2]
			if cost>brief.budget:return "These parts would exceed "+brief.owner+"’s budget."
			return "This choice would bring the parts total to $%.2f."%(cost*.01)
	if note_time>0.:return note
	if running and not stage.seated():return "Seating the components before the run. The timer starts once everything is fitted."
	if running:return "The enclosure is sealed. Stopping now discards the current run."
	if record.submitted:return brief.owner+" approved this design. The archived parts and readings are locked."
	if stage.rig.out:
		if tab=="tests" and tool=="heat" and probe!=0 and stage.rig.out==[5]:return "Drag the lead to the CPU, then refit the cooler."
		return stage.rig.verb(stage.rig.refit())+" from the tray. Fit every component before testing or submitting."
	if tab=="parts" and stage.mode==2:return "Click a component or number to lift it. Click its tray slot to refit."
	if conflicts:return conflicts[0][2]
	if Parts.cost(record.draft.parts)>brief.budget:return _reason
	if not _reason:return "All three readings meet "+brief.owner+"’s brief. Ready to submit."
	if Commission.full(record):return _reason+". Revise a part and test the change."
	if tab=="tests":
		if calibration():return calibration()
		return "Ready for a run. Each test samples the same workload."
	if tab=="compare":return "Pin a fully tested build to see how each revision changes the readings."
	return "Choose parts, check the fit, then measure all three targets on the test bench."

