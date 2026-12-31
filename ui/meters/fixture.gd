extends "res://ui/meters/thermal.gd"
## The fictional dock breaks out three insulated ports on an isolated test
## harness. This is a simulator reading, never an instruction to probe a
## customer board directly. A reading becomes durable only through observe().
const Diagnosis=preload("res://bench/diagnosis.gd")
const LOAD_KNOB:=Vector2(139,235)
const SOURCE:=Vector2(103,284)
const RETURN:=Vector2(396,284)
const TEST_POINTS:=["common","input","output"]
const LOAD_TIME:=.88
var watts:=0
var setting:=0
var tripped:=false
var latched:=false
var picked:=""
var plugs:={}
var lens:=Vector2(82,222)
var watch:=false
var _sensor:=""
var _load_progress:=0.
var _simulated:=0.
var _grade:=""
var _feed:=""
var _prior_socket:=""
# Two positive-probe samples share one uninterrupted COM reference.
# Power and reference changes invalidate that pair, even on the same job.
var rail_samples:={}
var _prior_rails:={}
var _attempt_snapshot:={}

func start(id:String,data:Dictionary):
	prepare(id,data)
	watts=roundi(Diagnosis.watts(b.r))
	setting=0
	tripped=false
	latched=false
	picked=""
	plugs={"black":"","red":""}
	lens=Vector2(82,222)
	watch=false
	_sensor=""
	_grade=""
	_feed=""
	_prior_socket=""
	rail_samples.clear()
	_prior_rails.clear()
	_attempt_snapshot.clear()
	_load_progress=0.
	_simulated=0.
	match id:
		"supply","path":
			add_center("isolator",Vector2(83.,81.),116.,40.)
			add_center("feed",Vector2(280.,81.),116.,40.)
			add_center("black",SOURCE,100.,58.)
			add_center("red",RETURN,100.,58.)
			for i in 3:add_center(TEST_POINTS[i],Vector2(100.+150.*i,197.),102.,77.)
			_probe_update()
		"visual":
			for i in 3:add_center("zone"+str(i),Vector2(104.+146.*i,228.),146.,118.)
			hint="Slide the head along the rail. Compare P1, J1 and the local assembly."
			detail="0 / 3 inspected"
		"load":
			add_center("dial",LOAD_KNOB,125.,126.)
			controls.minus=Rect2(57,296,56,37)
			controls.plus=Rect2(166,296,56,37)
			controls.apply=Rect2(248,276,204,51)
			_load_feedback()
		"response":
			if kind in INPUT_DEVICES:
				_input_setup()
				_input_feedback()
			elif kind in SIGNAL_DEVICES:
				_signal_setup()
			else:_thermal_setup()

func press(id:String,pt:Vector2):
	if pressed or id not in controls:return
	# A pointer click cannot supply the release for a physical key still down.
	if mode=="response" and kind=="keyboard" and not _held_keys.is_empty():return
	if mode=="response" and kind in INPUT_DEVICES:_save_attempt()
	pressed=id
	pointer=pt
	first=pt
	held=0.
	match mode:
		"supply","path":
			if id in ["feed","isolator"]:
				_select_power(id)
			elif id in plugs:
				picked=id
				_prior_socket=plugs[id]
				_prior_rails=rail_samples.duplicate()
				plugs[id]=""
				_probe_update()
				cue("probe_off")
		"visual":_inspect(pt)
		"load":
			match id:
				"dial":dial_start(LOAD_KNOB,pt,setting)
				"minus":_set_load(setting-1)
				"plus":_set_load(setting+1)
				"apply":_apply_load()
		"response":
			if kind in INPUT_DEVICES:_input_press(id,pt)
			elif kind in SIGNAL_DEVICES:_signal_press(id,pt)
			else:_thermal_press(id)

func move(pt:Vector2):
	pointer=pt
	if not pressed:return
	match mode:
		"visual":_inspect(pt)
		"load":
			if pressed=="dial":_set_load(roundi(dial_move(LOAD_KNOB,pt,10.,9.)))
		"response":
			if kind in INPUT_DEVICES:_input_motion(pt)
			elif kind in SIGNAL_DEVICES:_signal_motion(pt)

func release(pt:Vector2):
	if not pressed:return
	# Coalesced motion may leave the last pointer position on the up event.
	if pressed in ["track","canvas"] and pt!=pointer and pt.is_finite():move(pt)
	pointer=pt
	match mode:
		"supply","path":
			var dest:=pick(pt)
			if picked and dest in TEST_POINTS:
				_probe_insert(dest)
			elif pressed in TEST_POINTS and not picked and (b.assist or _key_probe):
				# With assist, tap a seated lead to lift it again. This also
				# lets the keyboard recover from a reversed connection.
				if pressed==plugs.black or pressed==plugs.red:
					plugs["black" if pressed==plugs.black else "red"]=""
					_probe_update()
					cue("probe_off")
				else:
					picked="black" if not plugs.black else "red"
					_probe_insert(pressed)
			elif pressed in TEST_POINTS:flash("Use a probe")
			picked=""
		"visual":_inspect(pt)
		"load":
			if pressed=="apply" and not complete and not tripped and setting==watts and not latched:
				_load_progress=0.
				_simulated=0.
				progress=0.
				flash("Hold for a full sample")
		"response":
			if kind in INPUT_DEVICES:_input_release()
			elif kind=="phone":_release_phone()
	pressed=""
	_attempt_snapshot.clear()
	if mode=="response" and kind in INPUT_DEVICES:_input_feedback()
	elif mode=="response" and kind=="tablet":_signal_feedback()

func cancel():
	if pressed and mode=="response" and kind in SIGNAL_DEVICES:_signal_cancel()
	if mode in ["supply","path"] and picked:
		plugs[picked]=_prior_socket
		rail_samples=_prior_rails.duplicate()
		_probe_update()
	elif _attempt_snapshot:_restore_attempt()
	elif mode=="response" and kind=="keyboard" and not _held_keys.is_empty():
		_cancel_typing()
		selected=""
		flash("Key canceled")
	pressed=""
	travel=Vector2.ZERO
	picked=""
	_held_keys.clear()
	if mode=="response" and kind in INPUT_DEVICES:_input_feedback()
	if mode=="response" and _returns.size()>0:signal_at(Vector2(.8 if _sticky_space() else 0.,0.))
	if mode=="load":
		latched=false
		if not complete:
			_load_progress=0.
			_simulated=0.
			progress=0.
	if mode=="response" and kind in THERMAL_DEVICES:_thermal_cancel()

func adjust(step:int):
	if not step or pressed:return
	if mode=="load":_set_load(setting+step)
	elif mode=="response":
		match kind:
			"radio","speaker":_tuning(_tuned+step*.05)
			"router":
				_slide_receiver(Vector2(116.+293.*(_tuned+step*.2),0))
				_signal_feedback()
			"mouse":wheel_sample(step)

var _key_probe:=false

func keyboard(id:String):
	if pressed or id not in controls:return
	if mode in ["supply","path"] and id in TEST_POINTS:
		_key_probe=true
		press(id,controls[id].get_center())
		release(pointer)
		_key_probe=false
		return
	var at:Vector2=controls[id].get_center()
	if mode=="load" and id=="apply":
		if tripped or complete:press(id,at);release(at)
		else:_apply_load();latched=not tripped and setting==watts
		return
	if mode=="load" and id=="dial":
		_set_load((setting+1)%11)
		return
	if mode=="response" and id in _stick and id!="joystick" and _banks[id]==15:
		press(id,at)
		release(at)
		return
	if mode=="response" and id=="track":
		press(id,at)
		move(at+Vector2.RIGHT*TRACK_LENGTH)
		release(pointer)
		return
	if mode=="response" and id=="wheel":
		wheel_sample(-1 if _wheel[0]<4 else 1)
		return
	if mode=="response" and (id in _stick or id in ["range","tuner","canvas","plug"]):
		var next:=int(_numeric.get(id,0))
		match id:
			"left","right","joystick":
				var n:=8 if id=="joystick" else 4
				for i in n:
					if not _banks[id]&(1<<i):next=i;break
				press(id,at)
				move(at+Vector2.from_angle(next*TAU/n)*42.)
				release(at)
			"range","tuner":
				if id=="range":_slide_receiver(Vector2(116.+293.*(next%3)*.5,0))
				elif kind=="radio":_tuning((STATIONS[next%3]-88.)/20.,false)
				else:_tuning(float(next%3)*.5)
				_signal_feedback()
			"canvas":
				if next%3==0:_pen.clear()
				_draw_ink(at+Vector2(-148.+148.*(next%3),[24.,-24.,24.][next%3]))
				_signal_feedback()
			"plug":
				press(id,at)
				move(at+Vector2([0.,60.,-60.][next%3],-60.))
				release(at)
		_numeric[id]=next+1
		return
	press(id,at)
	release(at)

func update(dt:float):
	tick(dt)
	if mode=="load":
		if (latched or pressed=="apply") and not tripped and setting==watts and not complete:
			var previous:=_load_progress
			_load_progress=minf(1.,_load_progress+dt/LOAD_TIME)
			_simulated=lerpf(22. if reading.unit=="°C" else 0.,float(reading.value),smoothstep(0.,.91,_load_progress))
			progress=_load_progress
			if previous<1. and _load_progress>=1.:
				complete=true
				latched=false
				_load_feedback()
				cue("probe_live",true)
	elif mode=="response":
		if kind in SIGNAL_DEVICES:_signal_tick(dt)
		elif not kind in INPUT_DEVICES:_thermal_tick(dt)

func _set_load(n:int):
	if tripped:return
	var old:=setting
	setting=clampi(n,0,10)
	if old==setting:return
	complete=false
	latched=false
	progress=0.
	_load_progress=0.
	_simulated=0.
	note=""
	_load_feedback()
	cue("sample_dpad")

func _apply_load():
	if tripped:
		tripped=false
		setting=0
		latched=false
		_load_progress=0.
		note=""
		cue("probe_off")
	elif setting>watts:
		tripped=true
		latched=false
		flash("Limit tripped")
		cue("error",true)
	elif setting<watts:
		flash("Below test load")
		cue("probe_off")
	else:
		_load_progress=0.
		complete=false
		note=""
		latched=b.assist
		cue("start_load")
	_load_feedback()

# The display can be finished and still show an open circuit. Keep the
# pair's health separate from the voltage under the positive probe.
# Voltage is the red contact's potential minus the black contact's.
# The saved verdict always refers to OUT, whichever rail was measured last.
func probe_pair()->String:
	var code:={"common":"COM","input":"IN","output":"OUT","":"–"}
	return "%s−%s"%[code[plugs.red],code[plugs.black]]

func verdict()->String:
	if not complete:return ""
	if mode=="response":return measure_name()
	if not suspect:return "In range"
	match mode:
		"supply":return "OUT low"
		"path":return "Open" if reading.value>=999. else "High"
		"visual":return "Marked"
		"load":
			if not has_load():return "No load"
			if reading.unit=="°C":return "Hot"
			return "High" if reading.value>watts else "Low"
	return "Off spec"

func has_load()->bool:
	if mode!="load" or _load_progress<=0. or tripped:return false
	# A disconnected thermal unit still has a room temperature reading.
	return _simulated>(22. if reading.unit=="°C" else 0.)

func _load_feedback():
	hint="Turn the dial or use + and − to match the rating. Then "+("tap Apply." if b.assist else "hold Apply for one second.")
	if tripped:hint="The limit opened. Reset, then check the fixture rating."
	elif setting<watts and note:hint="Below the reference. Match the wattage on the plate."
	elif setting>watts:hint="Above the fixture limit. Lower the dial before applying."
	detail=("Board  •  " if reading.unit=="°C" else "Output  •  ")+ref_text()
	progress=_load_progress

func _save_attempt():
	# A lost pointer or a pan must not qualify an unfinished key release,
	# half-dragged mouse, or an interrupted stick sweep.
	_attempt_snapshot={
		"seen":seen,"note":note,"selected":selected,"voice":_voice,"since":since,
		"banks":_banks.duplicate(),"visited":_visited_keys.duplicate(),
		"attempts":_attempts.duplicate(),"wheel":_wheel.duplicate(),"counts":_wheel_pulses,
		"rotation":_rotation,"ticks":_returned_ticks,"events":_events,"track":_tracking,
		"missed":_missed_notes,"lost_a":_lost_voice_a,"tone":_reference_returned,
		"sensor_path":_sensor_path.duplicate()}

func _restore_attempt():
	seen=_attempt_snapshot.seen
	note=_attempt_snapshot.note
	selected=_attempt_snapshot.selected
	_voice=_attempt_snapshot.voice
	since=_attempt_snapshot.since
	_banks=_attempt_snapshot.banks
	_visited_keys=_attempt_snapshot.visited
	_attempts=_attempt_snapshot.attempts
	_wheel=_attempt_snapshot.wheel
	_wheel_pulses=_attempt_snapshot.counts
	_rotation=_attempt_snapshot.rotation
	_returned_ticks=_attempt_snapshot.ticks
	_events=_attempt_snapshot.events
	_missed_notes=_attempt_snapshot.missed
	_lost_voice_a=_attempt_snapshot.lost_a
	_reference_returned=_attempt_snapshot.tone
	_tracking=_attempt_snapshot.track
	_sensor_path=_attempt_snapshot.sensor_path
	_attempt_snapshot.clear()

func _select_power(id:String):
	if mode=="path" and id=="feed":
		# Hardware interlock, including when the leads are already in place.
		_feed=""
		_probe_update()
		cue("error",true)
		flash("Interlock open")
		hint="Continuity requires isolation. The hub blocked power."
		return
	_feed=id
	mark(id)
	cue("probe_live" if id=="feed" else "probe_off",true)
	_probe_update()

func _probe_insert(dest:String):
	var probe:=picked
	picked=""
	var other:="black" if probe=="red" else "red"
	if plugs[other]==dest:
		_probe_update()
		cue("probe_off")
		flash("Occupied")
		hint="That point already has a lead. Try another."
		return
	plugs[probe]=dest
	_probe_update()
	cue("probe_live" if complete else "sample",true)

func _probe_update():
	var supply:=mode=="supply"
	note=""
	detail="Reference  "+ref_text()
	complete=false
	if _feed!="feed" or plugs.black!="common":rail_samples.clear()
	if not _feed or supply and _feed!="feed":
		_grade="0.00 V" if _feed=="isolator" and plugs.black and plugs.red else "— —"
		progress=0.
		hint="Turn on 5 V. Keep black on COM. Use red to compare IN and OUT." if supply else "Isolate the link before checking resistance from IN to OUT."
		return
	_grade="— —"
	if supply:
		if plugs.black and plugs.red:
			var volt:={"common":0.,"input":5.,"output":reading.value}
			_grade=number(float(volt[plugs.red])-float(volt[plugs.black]),"V")
			if plugs.black=="common" and plugs.red in ["input","output"]:
				rail_samples[plugs.red]=float(volt[plugs.red])
				complete=rail_samples.size()==2
		progress=rail_samples.size()*.5
		if complete:hint=""
		elif plugs.red=="common":hint="Lift red from COM. Place black there, then compare IN and OUT with red."
		elif plugs.black and plugs.black!="common":hint="Use black on COM as the reference. Try IN and OUT with red."
		elif "input" in rail_samples:hint="Keep black on COM. Move red to OUT to read the device side."
		elif "output" in rail_samples:hint="Keep black on COM. Move red to IN to check the source."
		else:hint="Place black on COM. Use red to check both IN and OUT."
		return
	# The isolated link is resistive. Either lead orientation is valid.
	var ends:=["input","output"]
	complete=plugs.red in ends and plugs.black in ends
	progress=0.5*float(int(plugs.red in ends)+int(plugs.black in ends))
	if complete:
		_grade=measure_name()
		hint=""
	elif plugs.black and plugs.red:
		_grade="OL"
		hint="The isolated path runs from IN to OUT. Either lead can go first."
	else:hint="Drag the probes to IN and OUT in either order."

func _inspect(pt:Vector2):
	if pt.x<0. or pt.y<0.:return
	lens=pt.clamp(Vector2(104.,207.),Vector2(396.,254.))
	for i in 3:
		var id:="zone"+str(i)
		if (controls[id] as Rect2).has_point(pt):
			_sensor=id
			flash(["P1   Edge","J1   Harness + link","Local assembly"][i])
			mark(id)
			check_in(i,"sample_left")
	complete=enough(3)
	progress=count_bits(seen,3)/3.
	detail="%d / 3 inspected"%count_bits(seen,3)

func _visible_defect()->int:
	if not suspect:return -1
	return Diagnosis.visible_defect(b.r)
