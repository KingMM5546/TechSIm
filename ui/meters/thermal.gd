extends "res://ui/meters/signals.gd"
## The clamped service hub reads board telemetry over the protected link.
## Compare steady-state idle and loaded measurements, never case temperature
## with the internal junction. These are fictional device and fixture limits.
const THERMAL_DEVICES=["pc","console","mini","laptop","gpu"]
const TACH_RPM={"pc":2080,"console":2280,"mini":2050,"gpu":2180,"laptop":2460}
const RUN_TIME:=.86
const MEMORY_TIME:=.61
# An interrupted ramp must return to the previous observation, including
# its chosen workload. Sensors already sampled at steady state stay held.
const RAMP_FIELDS:=["fan","_second_fan","_target_rpm","_junction","temperature",
	"_heat","_speed","_exhaust","_air","_fps","_clock_mhz","_vram_error",
	"_preset","_operating_point","_settled","_trial_time","selected"]
var _prior_ramp:={}
var temperature:=22.
var fan:=0.
var _rotor:=0.
var _heat:=0.
var _speed:=0.
var _junction:=22.
var _sampled:=["","",""]
var _fps:=0
var frame_samples:=[0,0,0]
var frame_artifacts:=[false,false,false]
var stress_fans:=[0,0]
var _second_fan:=0.
var _right_rotor:=0.
var _target_rpm:=0.
var _air:=0.
var _exhaust:=22.
var _memory_gb:=[0,0,0]
var _memory_errors:=0
var _bus_errors:=0
var _cold_rpm:=0.
var _cold_junction:=0.
var _step_id:=""
var _step_time:=0.
var _step_limit:=0.
var _operating_point:=""
var _clock_mhz:=0
var _preset:=-1
var _vram_error:=false
var _settled:=false
var _trial_time:=0.

func _thermal_setup():
	_prior_ramp.clear()
	temperature=22.
	fan=0.
	_fps=0
	frame_samples.fill(0)
	frame_artifacts.fill(false)
	stress_fans.fill(0)
	_sampled=["","",""]
	_junction=22.
	_heat=22.
	_speed=0.
	_rotor=0.
	_second_fan=0.
	_right_rotor=0.
	_target_rpm=0.
	_air=0.
	_exhaust=22.
	_memory_gb=[0,0,0]
	_memory_errors=0
	_bus_errors=0
	_cold_rpm=0.
	_cold_junction=0.
	_step_id=""
	_step_time=0.
	_step_limit=0.
	_operating_point=""
	_clock_mhz=0
	_preset=-1
	_vram_error=false
	_settled=false
	_trial_time=0.
	var ids:Array
	match kind:
		"laptop":ids=["bankA","bankB","dual","stress"]
		"gpu":ids=["render0","render1","render2"]
		_:
			ids=["idle","stress","temp0","temp1","temp2"]
			if kind=="pc":ids.append("dual")
	for i in ids.size():add_center(ids[i],Vector2(38.+70.*i,212.),62.,65.)
	_thermal_feedback()

func _thermal_feedback():
	var total:=controls.size()
	progress=float(count_bits(seen,total))/total
	complete=enough(total) and not _step_id
	detail="%d / %d readings"%[count_bits(seen,total),total]
	match kind:
		"laptop":
			hint="Use F5 and F6 to check each bank. F7 pairs them. F8 runs both fans."
		"gpu":
			hint="Compare idle, 3D load and texture memory on the test monitor."
		_:
			hint="Select Idle for a baseline, then run Load on the service hub."
			if caught(1):
				hint="At load, sample the fan, core and exhaust on the test clips."
				if kind=="pc" and enough(5):hint="Use RAM to compare both memory banks under load."
				if not caught(0):hint="Take an Idle reading to compare with Load."
	if _step_id:hint="Let the reading settle. Changing the test restarts the sample."
	elif complete:hint="Sample held. Compare readings or record your result."

func _thermal_press(id:String):
	if not id in controls:return
	if id.begins_with("temp"):
		if _step_id or _operating_point!="stress":
			flash("Wait for Load" if _step_id else "Select Load first")
			cue("probe_off")
			return
		var i:=int(id.right(1))
		mark(id)
		var value:String=["%d / %d rpm"%[roundi(fan),roundi(_target_rpm)],"Core   %d °C"%roundi(_junction),"%.1f m/s   %d °C"%[_air,roundi(_exhaust)]][i]
		_sampled[i]=value if alive() else "No signal"
		flash(_sampled[i])
		check_in(controls.keys().find(id),"probe_live" if alive() else "probe_off")
		_thermal_feedback()
		return
	if id=="dual" and kind=="pc" and (_step_id or _operating_point!="stress"):
		flash("Choose Load first")
		cue("probe_off")
		return
	if not _step_id:
		_prior_ramp.clear()
		for k in RAMP_FIELDS:_prior_ramp[k]=get(k)
	mark(id)
	_step_id=id
	_step_time=0.
	_step_limit=MEMORY_TIME if id in ["bankA","bankB","dual"] else RUN_TIME
	_settled=false
	_trial_time=0.
	if id in ["bankA","bankB","dual"]:
		flash("Checking memory")
		if kind=="laptop" and not _target_rpm:_profile(false)
	elif kind=="gpu":
		_preset=int(id.right(1))
		_profile(_preset>0)
		flash(["Idle frame","3D workload","Texture check"][_preset])
	else:
		_profile(id=="stress")
		flash("Ramping load" if id=="stress" else "Settling idle")
	cue("start_load" if id=="stress" else "sample_buttons")
	_thermal_feedback()

func _profile(loaded:bool):
	var setpoint:float=TACH_RPM[kind]
	_target_rpm=setpoint if loaded else setpoint*.45
	fan=roundf(_target_rpm*.983)
	_second_fan=roundf(_target_rpm*.972)
	_junction=58. if loaded else 34.
	_exhaust=39. if loaded else 28.
	_air=2.6 if loaded else 1.4
	_fps=60 if loaded else 30
	_clock_mhz=1840 if loaded else 520
	_vram_error=false
	if not alive():
		fan=0.
		_second_fan=0.
		_junction=22.
		_exhaust=22.
		_air=0.
		_fps=0
		_clock_mhz=0
	elif local_fault():
		match kind:
			"pc":
				_junction=94. if loaded else 45.
				_exhaust=34. if loaded else 28.
			"console":
				_junction=89. if loaded else 46.
				_air=.32 if loaded else .15
				_exhaust=58. if loaded else 32.
			"mini":
				_junction=91. if loaded else 47.
				fan=0. if loaded else 280.
				_air=0. if loaded else .4
				_exhaust=37.
			"gpu":
				_junction=[45.,103.,89.][_preset]
				_fps=[30,19,36][_preset]
				_clock_mhz=[520,660,980][_preset]
	elif _module_fault():
		match kind:
			"console","mini":
				if loaded:
					_junction=87.
					fan=520. if kind=="console" else 0.
					_air=.62 if kind=="console" else 0.
			"laptop":
				if loaded:
					_second_fan=370.
					_junction=89.
			"gpu":_vram_error=true
	elif suspect:
		fan=roundf(fan*return_level())
		_second_fan=roundf(_second_fan*return_level())
		_air*=return_level()
		_junction+=10.
		_fps=roundi(_fps*return_level())
		_clock_mhz=roundi(_clock_mhz*return_level())
	temperature=_junction

func _finish_step():
	var id:=_step_id
	_step_id=""
	_prior_ramp.clear()
	_settled=true
	_heat=_junction
	_speed=fan
	if id in ["bankA","bankB","dual"]:
		var i:=["bankA","bankB","dual"].find(id)
		var a:=_digital_ok(0)
		var c:=_digital_ok(1) and not (kind=="laptop" and local_fault())
		_memory_gb[i]=8*int(a and i!=1)+8*int(c and i!=0)
		# Distinguish dropped replies on the shared link from bad data in
		# an identified bank. A partial transfer cannot clear either bank.
		_bus_errors=0
		for packet in 4:
			if not _digital_ok(packet):_bus_errors+=1
		_memory_errors=13 if kind=="pc" and _module_fault() else 0
		if _bus_errors:flash("%d GB   ·   link errors"%_memory_gb[i])
		else:flash("%d GB   ·   %d errors"%[_memory_gb[i],_memory_errors])
	elif kind=="gpu":
		_operating_point=id
		frame_samples[_preset]=_fps
		frame_artifacts[_preset]=_vram_error and alive()
		flash("%d fps   ·   %d °C"%[_fps,temperature])
	else:
		_operating_point=id
		if id=="idle":
			_cold_rpm=fan
			_cold_junction=_junction
		if kind=="laptop":
			stress_fans=[roundi(fan),roundi(_second_fan)]
			flash("L %d   R %d rpm"%stress_fans)
		else:flash("%d rpm   ·   %d °C"%[fan,_junction])
	if not alive():flash("No response")
	check_in(controls.keys().find(id),"probe_live" if alive() else "probe_off")
	_thermal_feedback()

func _thermal_tick(dt:float):
	# Measurements advance on the game's clock. Reduced motion removes the
	# movement of spinning parts without changing the sampled value or delay.
	_trial_time+=dt
	_heat=lerpf(_heat,_junction,1.-exp(-dt*6.))
	_speed=lerpf(_speed,fan,1.-exp(-dt*8.))
	if not b.reduced:
		_rotor=fposmod(_rotor+dt*_speed*.005,TAU)
		_right_rotor=fposmod(_right_rotor+dt*_second_fan*.005,TAU)
	if _step_id:
		_step_time+=dt
		if _step_time>=_step_limit:_finish_step()

func _thermal_cancel():
	if not _step_id:return
	_step_id=""
	for k in _prior_ramp:set(k,_prior_ramp[k])
	_prior_ramp.clear()
	flash("Sample stopped")
	_thermal_feedback()

func live_fps()->int:
	if kind!="gpu" or not local_fault() or _preset<=0:return _fps
	return roundi(lerpf(60.,float(_fps),smoothstep(68.,87.,_heat)))

func live_clock()->int:
	if kind!="gpu" or not local_fault() or _preset<=0:return _clock_mhz
	return roundi(lerpf(1840.,float(_clock_mhz),smoothstep(68.,87.,_heat)))
