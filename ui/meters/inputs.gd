extends "res://ui/meters/display.gd"
## Transient input fixture. Contacts describe physical travel. The returned
## signal is independent: a bad switch must still count as an attempted test.
signal monitor_pitch(midi:int)
const INPUT_DEVICES=["pad","keyboard","synth","mouse","handheld","arcade"]
# Widths are the actual keycaps in bench/neighborhood/faces.gd in key units.
# The two halves of the space bar are distinct sampling points on one cap.
const KEYS=[
	["Esc","1","2","3","4","5","6","7","8","9","0","–","=","Bksp","Del"],
	["Tab","Q","W","E","R","T","Y","U","I","O","P","[","]","\\","Home"],
	["Caps","A","S","D","F","G","H","J","K","L",";", "'", "Enter","End"],
	["Shift","Z","X","C","V","B","N","M",",",".","/","RSh","↑","PgUp"],
	["Ctrl","Fn","Alt","spaceL","spaceR","AltR","Menu","RCtrl","←","↓","→"]]
const KEYS_WIDE=[{13:2.}, {0:1.5,13:1.5}, {0:1.75,12:2.25}, {0:2.25,11:1.75}, {0:1.25,1:1.25,2:1.25,3:3.125,4:3.125}]
const AUX_KEYS={
	KEY_LEFT:"←",KEY_UP:"↑",KEY_RIGHT:"→",KEY_DOWN:"↓",KEY_HOME:"Home",KEY_END:"End",KEY_PAGEUP:"PgUp",
	KEY_TAB:"Tab",KEY_BACKSPACE:"Bksp",KEY_DELETE:"Del",KEY_ENTER:"Enter",KEY_KP_ENTER:"Enter",
	KEY_SHIFT:"Shift",KEY_CAPSLOCK:"Caps",KEY_MINUS:"–",KEY_EQUAL:"=",KEY_BRACKETLEFT:"[",
	KEY_BRACKETRIGHT:"]",KEY_BACKSLASH:"\\",KEY_SEMICOLON:";",KEY_APOSTROPHE:"'",
	KEY_COMMA:",",KEY_PERIOD:".",KEY_SLASH:"/"}
const DIRECTIONS=["Right","Down","Left","Up"]
const FACES=["B","A","X","Y"]
const PIANO_NAMES=["C","C♯","D","D♯","E","F","F♯","G","G♯","A","A♯","B"]
const TRACK_LENGTH:=182.
const TRACK_RADIUS:=.17
const TRACK_SAMPLES:=24
var _keys:={}
var _held_keys:={}
# Physical keys in a chord may release in a different order. Track their
# positions only while down, so an abandoned chord cannot hide a dropout.
var _pending_keys:={}
var _sample_start:=0
var _visited_keys:={}
var _space_side:="spaceL"
var _banks:={}
var _stick:={}
var _wheel:=[0,0]
var _wheel_pulses:=0
var _returned_ticks:=0
var _rotation:=0.
var _mouse_travel:=0.
var _tapped:=false
var _events:=0
# Split sample counts from the per-key fault map. Playing one pitch on
# alternating voices is a real diagnostic, even when the same key repeats.
var _missed_notes:=0
var _lost_voice_a:=0
var _reference_returned:=false
var _attempts:={}
var _tracking:=Vector2.ZERO
var _sensor_path:=PackedVector2Array()
var _voice:=""
var _tone_serial:=0

func _input_setup():
	_keys.clear()
	_held_keys.clear()
	_pending_keys.clear()
	_sample_start=0
	_visited_keys.clear()
	_space_side="spaceL"
	_stick.clear()
	_banks.clear()
	_wheel=[0,0]
	_wheel_pulses=0
	_returned_ticks=0
	_rotation=0.
	_events=0
	_missed_notes=0
	_lost_voice_a=0
	_reference_returned=false
	_attempts.clear()
	_tracking=Vector2.ZERO
	_sensor_path.clear()
	_tapped=false
	_voice=""
	_tone_serial=0
	match kind:
		"keyboard":
			for row in KEYS.size():
				var x:=0.
				for col in KEYS[row].size():
					var width:float=KEYS_WIDE[row].get(col,1.)
					var tag:String=KEYS[row][col]
					var id:String=tag if tag.begins_with("space") else "key"+tag
					_keys[id]=tag
					controls[id]=Rect2(x*24.,row*32.,width*24.,32.)
					x+=width
		"synth":
			var whites:=0
			var keybeds:={}
			for i in 25:
				var black:=i%12 in [1,3,6,8,10]
				var key:="note"+str(i)
				_keys[key]=PIANO_NAMES[i%12]+str(3+int(i/12))
				if black:
					controls[key]=Rect2(31.+whites*29.-9.,191.,18.,70.)
				else:
					keybeds[key]=Rect2(31.+whites*29.,191.,28.,134.)
					whites+=1
			controls.merge(keybeds)
			for i in 8:add_center("tone"+str(i),Vector2(300.+(i%4)*35.,94.+floori(i/4.)*36.),33.,32.)
		"pad","handheld":
			for i in 2:
				var id:="left" if i==0 else "right"
				add_center(id,Vector2(163.+i*174.,256.),85.,85.)
				_stick[id]=0
				_banks[id]=0
				var side:="dpad" if i==0 else "face"
				_banks[side]=0
				var pivot:=Vector2(79.+i*342.,214.)
				for j in 4:add_center(side+str(j),pivot+Vector2.from_angle(j*PI*.5)*27.,26.,26.)
				if kind=="pad":add_center("rumble"+str(i),Vector2(190.+i*120.,103.),52.,42.)
			if kind=="pad":add_center("wake",Vector2(250.,243.),42.,42.)
		"arcade":
			add_center("joystick",Vector2(150,242),137.,137.)
			_stick["joystick"]=0
			_banks["joystick"]=0
			add_center("fire",Vector2(307,259),64.,64.)
			add_center("jump",Vector2(391,222),64.,64.)
		"mouse":
			add_center("mouseL",Vector2(193,222),61.,114.)
			add_center("mouseR",Vector2(307,222),61.,114.)
			add_center("wheel",Vector2(250,225),48.,118.)
			controls.track=Rect2(56.,324.,130.,104.)

func _input_feedback():
	match kind:
		"pad","handheld":
			var n:=0
			for mask in _banks.values():n+=count_bits(mask,4)
			var clicks:=count_bits(seen,2)
			var motors:=count_bits(seen>>2,2) if kind=="pad" else 0
			var total:=20 if kind=="pad" else 18
			complete=n+clicks+motors==total and not pressed
			progress=float(n+clicks+motors)/total
			hint="Circle each stick out to all four edges, then tap each center."
			if _banks.left==15 and _banks.right==15:
				hint="Tap the stick centers for L3 and R3." if clicks<2 else "Press each direction and all four face buttons."
				if n==16 and clicks==2 and motors<2 and kind=="pad":hint="Use − and + to pulse the left and right motors."
			detail="%d / %d inputs checked"%[n+clicks+motors,total]
			if kind=="pad" and not complete:
				if failed_wake():
					complete=not pressed
					progress=1.
					detail="Power LED   ·   dark"
				elif n+clicks+motors==0 and not _attempts.has("wake"):
					hint="Press Power to check the link. Circle both sticks at full travel."
				elif not alive() and not pressed:
					hint="No return. Press the center power button to check the link."
		"arcade":
			var n:=count_bits(_banks.joystick,8)+count_bits(seen,2)
			complete=n==10 and not pressed
			progress=float(n)*.1
			detail="%d / 10 inputs checked"%n
			hint="Circle the stick through eight gates. Release, then try both buttons."
		"mouse":
			complete=enough(5) and not pressed
			detail="%d / %d pulses   ·   %d / 5 checks"%[_returned_ticks,_wheel_pulses,count_bits(seen,5)]
			progress=count_bits(seen,5)*.2
			hint="Click both switches and roll the wheel four steps each way."
			if pressed=="track" and palm_on_target():
				hint="Release the palm here. Check where the sensor dot lands."
			elif enough(4) or pressed=="track":
				hint="Drag the palm crosshair into the ring. Watch the sensor dot."
		"keyboard":
			var n:=_tested_letters()
			var run:=_events-_sample_start
			complete=enough(2) and n>=2 and _held_keys.is_empty() and run>=4
			progress=minf(count_bits(seen,2)+minf(2,n),run)*.25
			var reporting:=_held_keys.values().count(true)+int(_sticky_space() and not _held_keys.has("spaceL"))
			# The bar measures the four required checks. The counters follow
			# every distinct contact, including optional keys and live presses.
			var contacts:=_visited_keys.size()
			for key in _held_keys:
				if not _visited_keys.has(key):contacts+=1
			var noun:="contact" if contacts==1 else "contacts"
			detail="%d %s · %d missed · %d held"%[contacts,noun,missed_count(),reporting]
			hint=keyboard_prompt(false)
		"synth":
			complete=enough(4) and _held_keys.is_empty() and not pressed
			detail="%d / 3 registers   ·   Tone %s"%[count_bits(seen,3),"✓" if caught(3) else "—"]
			if complete:detail="%d presses   ·   %d missed"%[_events,_missed_notes]
			progress=float(count_bits(seen,4))*.25
			hint="Tap a colored pad for a test tone. Play low, middle and high notes."
	if complete:hint="Sample held. Repeat a control or record the reading."

func failed_wake()->bool:
	return kind=="pad" and _attempts.has("wake") and not _attempts.wake

func _module_fault()->bool:
	return suspect and b.r.casefile.variant==7

func _digital_ok(n:int)->bool:
	# A module fault on an actuator or one analog channel cannot silence
	# unrelated digital switches. Shared bus faults still affect both.
	return alive() if _module_fault() else valid_sample(n)

func _input_press(id:String,pt:Vector2):
	if id in _keys:
		_key_make(id)
	elif id=="wake":
		mark(id)
		cue("sample_buttons")
		flash("Checking link")
	elif id in _stick:
		travel=Vector2.ZERO
		_tapped=first.distance_to(controls[id].get_center())<23.
		mark(id)
		cue("sample_left" if id=="left" else "sample_right")
		_stick_sample(id,pt)
	elif id.begins_with("dpad") or id.begins_with("face"):
		var group:=id.left(4)
		var j:=int(id.right(1))
		_banks[group]=_banks[group]|(1<<j)
		var returned:=_digital_ok(j+int(group=="face")*4)
		_attempts[id]=returned
		signal_at(Vector2(.8 if returned else 0.,0.))
		mark(id)
		var key:String="D-pad "+DIRECTIONS[j] if group=="dpad" else "Key "+FACES[j]
		flash(key+" down" if returned else "No return")
		cue("sample_dpad" if group=="dpad" else "sample_buttons")
	elif id.begins_with("rumble"):
		var idx:=int(id.right(1))
		check_in(2+idx,"sample_left" if idx==0 else "sample_right")
		mark(id)
		var level:=motor_level(idx)
		signal_at(Vector2(level if idx==0 else 0.,level if idx==1 else 0.),.35)
		_attempts[id]=level>.9
		flash(("Left" if idx==0 else "Right")+" motor   %d%%"%roundi(level*100.))
	elif id in ["jump","fire","mouseL","mouseR"]:
		var idx:=int(id in ["jump","mouseR"])
		check_in(idx,"sample_buttons" if kind=="arcade" else "sample_left" if idx==0 else "sample_right")
		mark(id)
		var returned:=_digital_ok(idx)
		_attempts[id]=returned
		signal_at(Vector2(.8 if returned else 0.,0.))
		var key:=id.capitalize() if kind=="arcade" else "Left" if idx==0 else "Right"
		flash(key+" down" if returned else "No edge")
	elif id=="wheel":
		_mouse_travel=pt.y
		mark(id)
	elif id=="track":
		travel=Vector2.ZERO
		_tracking=Vector2.ZERO
		_sensor_path.clear()
		_sensor_path.append(Vector2.ZERO)
		# A fresh run must qualify its own endpoint. Cancel restores the prior run.
		seen&=~(1<<4)
		_attempts.erase("track")
		mark(id)
		flash("Tracking" if alive() else "No sensor motion")
	elif id.begins_with("tone"):
		check_in(3,"sample_buttons")
		mark(id)
		var returned:=_digital_ok(0)
		_attempts[id]=returned
		_reference_returned=returned
		if returned:_tone_serial+=1
		monitor_pitch.emit(69 if returned else -1)
		signal_at(Vector2(.9 if returned else 0.,0.),.25)
		flash("Test tone   440 Hz" if returned else "Tone silent")
	_input_feedback()

func motor_level(index:int)->float:
	if not alive():return 0.
	if _module_fault():return 1. if index==0 else .21
	return return_level() if suspect else 1.

func _input_motion(pt:Vector2):
	if pressed in _stick:
		_stick_sample(pressed,pt)
	elif pressed=="wheel":
		var steps:=clampi(int((pt.y-_mouse_travel)/11.),-16,16)
		for i in abs(steps):wheel_sample(signi(steps))
		_mouse_travel+=steps*11.
	elif pressed=="track":
		travel=((pt-first)/TRACK_LENGTH).clamp(Vector2(-.35,-.32),Vector2(1.36,.32))
		_tracking=travel if alive() else Vector2.ZERO
		if _module_fault() and travel.x>.42:_tracking.y-=.26
		elif suspect and not local_fault() and not _module_fault():_tracking*=return_level()
		if _tracking.distance_to(_sensor_path[-1])>=.055:
			if _sensor_path.size()>=TRACK_SAMPLES:_sensor_path.remove_at(0)
			_sensor_path.append(_tracking)
		signal_at(_tracking)
		flash("X %+d   Y %+d"%[roundi(_tracking.x*100.),-roundi(_tracking.y*100.)] if alive() else "No sensor motion")
	elif kind=="synth" and pressed in _keys:
		var next:=pick(pt)
		if next in _keys and next!=pressed:
			_key_break(pressed)
			pressed=next
			_key_make(next)
	_input_feedback()

func _input_release():
	if pressed=="wake":
		# No USB power on the wireless receiver. A failed wake is an
		# observable no-link result. A handshake never certifies inputs.
		_attempts.wake=alive()
		signal_at(Vector2(.93 if alive() else 0.,0.),.18)
		flash("Receiver linked" if alive() else "Wake attempted")
	elif pressed in _stick:
		travel=Vector2.ZERO
		var rest:=_stick_return(pressed,Vector2.ZERO)
		signal_at(Vector2(rest.x,-rest.y))
		if _tapped and pressed!="joystick":
			var idx:=int(pressed=="right")
			var returned:=_digital_ok(idx+8)
			check_in(idx,"sample_buttons")
			_attempts[pressed]=returned
			signal_at(Vector2(.8 if returned else 0.,0.),.07)
			flash(("R3" if idx else "L3")+" click" if returned else "No click")
		elif not alive():flash("No return")
		elif local_fault() and kind=="handheld" and pressed=="right":flash("Right X   +24% at rest")
		elif local_fault() and kind=="arcade":flash("Left held at rest")
		else:flash("At rest   0%")
	elif pressed in _keys:
		_key_break(pressed)
	elif pressed=="track":
		if palm_on_target():
			check_in(4,"sample_right")
			var on_target:=cursor_follows() and _tracking.distance_to(Vector2.RIGHT)<TRACK_RADIUS
			_attempts.track=on_target
			flash("Sensor on target" if on_target else "Sensor offset" if alive() else "No sensor motion")
		else:flash("Aim the palm crosshair")
		travel=Vector2.ZERO
	elif pressed in ["mouseL","mouseR","fire","jump"] or pressed.begins_with("dpad") or pressed.begins_with("face"):
		var returned:bool=_attempts.get(pressed,false)
		var label:String={"mouseL":"Left","mouseR":"Right","fire":"Fire","jump":"Jump"}.get(pressed,"")
		if not label:
			var n:=int(pressed.right(1))
			label="D-pad "+DIRECTIONS[n] if pressed.begins_with("dpad") else "Key "+FACES[n]
		signal_at(Vector2.ZERO)
		flash(label+" released" if returned else "No return")

func palm_on_target()->bool:
	return travel.distance_to(Vector2.RIGHT)<TRACK_RADIUS

func cursor_follows()->bool:
	return alive() and travel.distance_to(_tracking)<.1

func _stick_sample(id:String,pt:Vector2):
	var radius:=40. if id=="joystick" else 26.
	var delta:=pt-first
	# No input until the player moves. Touching an edge cannot clear a gate.
	travel=(delta/radius).limit_length()
	if travel.length()>.22:_tapped=false
	var value:=_stick_return(id,travel)
	signal_at(Vector2(value.x,-value.y))
	if travel.length()<.72:return
	var gates:=8 if id=="joystick" else 4
	var j:=posmod(roundi(travel.angle()/(TAU/gates)),gates)
	# Compare the actual displacement with its measured return. Keep a failed
	# contact visible for this run even if a later sweep briefly made contact.
	var contact:=id+"_gate_"+str(j)
	var direction:=Vector2.from_angle(TAU*j/gates)
	_attempts[contact]=_attempts.get(contact,true) and alive() and value.dot(direction)>.9*travel.dot(direction)
	if not _banks[id]&(1<<j):
		_banks[id]=_banks[id]|(1<<j)
		cue("sample_left" if id=="left" else "sample_right")
	flash("X %+03d  Y %+03d"%[roundi(value.x*100.),roundi(-value.y*100.)] if alive() else "No response")

func _stick_return(id:String,actual:Vector2)->Vector2:
	if not alive():return Vector2.ZERO
	var out:=actual
	if local_fault():
		if kind=="handheld" and id=="right":out.x+=.24
		if kind=="arcade" and out.length()<.12:out.x=-1.
	elif _module_fault():
		if kind=="handheld" and id=="right":out.x=minf(.35,out.x)
		if kind=="arcade" and out.x>.3 and out.y<-.3:out.y=0.
	elif suspect:out*=return_level()
	return out.limit_length()

func wheel_sample(dir:int):
	if kind!="mouse" or mode!="response" or dir==0:return
	var sign_index:=0 if dir<0 else 1
	_wheel[sign_index]+=1
	_wheel_pulses+=1
	_rotation+=dir*9.
	if (local_fault() and _wheel_pulses%3!=0) or (not local_fault() and _digital_ok(_wheel_pulses)):
		_returned_ticks+=1
		signal_at(Vector2.ZERO)
		signal_at(Vector2(-.82*dir,0.),.07)
		flash("Pulse  "+("↑" if dir<0 else "↓"))
	else:
		signal_at(Vector2.ZERO)
		flash("Pulse lost")
	if _wheel[sign_index]>=4:check_in(2+sign_index,"")
	cue("sample_dpad")
	_input_feedback()

func _key_make(id:String):
	if _held_keys.has(id):return
	var idx:int=_keys.keys().find(id)
	# Shared bus faults lose events over time. Sampling the physical key index
	# instead would let a repeated pitch or selected letter always get through.
	var emitted:=valid_sample(_events)
	_events+=1
	if kind=="synth":
		var n:=int(id.substr(4))
		_voice="A" if _events%2==1 else "B"
		if local_fault() and n>=13:emitted=false
		if _module_fault():emitted=_voice=="A"
		if not emitted:
			_missed_notes+=1
			if _voice=="A":_lost_voice_a+=1
		monitor_pitch.emit(48+n if emitted else -1)
		if not _visited_keys.has(id):check_in(mini(2,int(n/8)),"")
		_visited_keys[id]=emitted
		_attempts[id]=_attempts.get(id,true) and emitted
	elif _module_fault():emitted=_events%4 in [0,1]
	# Membership means physically down. A false value is a real press with
	# no electrical return. Only the matching release can qualify the pair.
	_held_keys[id]=emitted
	# A silent switch cannot lower the signal from another held key.
	var active:bool=(_sticky_space() or _held_keys.values().has(true)) if kind=="keyboard" else emitted
	signal_at(Vector2(.8 if active else 0.,0.))
	mark(id)
	var event:="On   " if kind=="synth" else "Down   "
	flash(event+_key_name(id) if emitted else _key_name(id)+" silent")
	cue("sample_buttons" if idx%2 else "sample_dpad")

func _key_name(id:String)->String:
	if id in ["spaceL","spaceR"]:return "Space "+id.right(1)
	if kind=="synth":return _keys[id]+"   ·   "+_voice
	return _keys[id]

# Keep the first failed return on the map even after a good repeat.
# The live trace and last input still describe the current keystroke.
func missed_contact(id:String)->bool:
	return not _attempts.get(id,true) or not _held_keys.get(id,true)

func missed_count()->int:
	var total:=_attempts.values().count(false)
	for id in _held_keys:
		if not _held_keys[id] and _attempts.get(id,true):total+=1
	return total

func _tested_letters()->int:
	# Only completed letter contacts support the letter comparison. Other
	# keycaps still contribute to the bus trace, fault marks and journal.
	var letters:=0
	for id in _visited_keys:
		var cap:String=_keys[id]
		if cap.length()==1 and cap.unicode_at(0)>=KEY_A and cap.unicode_at(0)<=KEY_Z:
			letters+=1
	return letters

func keyboard_prompt(typing:bool)->String:
	var ends:=count_bits(seen,2)
	var letters:=_tested_letters()
	var keys:=""
	var space:=""
	if letters<2:keys="Try two letters." if letters==0 else "Try a different letter."
	if typing:
		if ends<2:space="Tap Space twice." if ends==0 else "Tap Space again."
	elif ends==0:
		space="Press both ends of Space."
	elif ends==1:
		space="Press the right end of Space." if caught(0) else "Press the left end of Space."
	var todo:=" ".join([keys,space]).strip_edges()
	if not todo:
		var needed:=4-(_events-_sample_start)
		if not _held_keys.is_empty():
			todo="Release the remaining keys."
		elif needed>0:
			todo="Tap a key once more." if needed==1 else "Tap a key %d more times."%needed
			if not typing:todo="Sample interrupted. "+todo
	return todo+" Esc ends typing." if typing else todo

func _sticky_space()->bool:
	return kind=="keyboard" and _visited_keys.get("spaceL",false) and is_instance_valid(b) and b.r.has("casefile") and local_fault()

func _key_break(id:String):
	if id not in _held_keys:return
	if kind=="keyboard":
		_visited_keys[id]=_held_keys[id]
		_attempts[id]=_attempts.get(id,true) and _held_keys[id]
		if id in ["spaceL","spaceR"]:check_in(int(id=="spaceR"),"")
	_held_keys.erase(id)
	var active:=_sticky_space() or _held_keys.values().has(true)
	signal_at(Vector2(.8 if active else 0.,0.))
	if local_fault() and id=="spaceL":
		flash("Space L held")
	elif _visited_keys.get(id,false):
		flash(("Off   " if kind=="synth" else "Up   ")+_key_name(id))
	else:flash(_key_name(id)+" silent")

func _cancel_typing():
	# Pointer gestures are restored separately by the fixture. Rewind
	# unfinished presses at the end of this physical input sequence.
	var holes:=_pending_keys.values()
	holes.sort()
	while holes and holes.back()==_events:
		_events-=1
		holes.pop_back()
	# A released key after a canceled press is still valid. Keep it,
	# but collect four consecutive returns or misses before interpreting
	# the timing. A full earlier sequence is never invalidated.
	for gap in holes:
		if int(gap)-_sample_start>4:break
		_sample_start=int(gap)
	for id in ["spaceL","spaceR"]:
		if _pending_keys.has(id):_space_side=id
	_pending_keys.clear()

func type_event(e:InputEventKey)->bool:
	if mode!="response" or kind!="keyboard" or pressed:return false
	var key:=e.keycode if e.keycode else e.physical_keycode
	var id:=""
	if key==KEY_SPACE:
		# Opt-in physical capture owns Space even when the player used Tab
		# to enable it. Repeating a test alternates the two contact points.
		if _held_keys.has("spaceL"):id="spaceL"
		elif _held_keys.has("spaceR"):id="spaceR"
		elif not e.pressed or e.echo:return true
		else:
			id=_space_side
			if not _visited_keys.has("spaceL"):id="spaceL"
			elif not _visited_keys.has("spaceR"):id="spaceR"
			_space_side="spaceR" if id=="spaceL" else "spaceL"
	elif key>=KEY_A and key<=KEY_Z or key>=KEY_0 and key<=KEY_9:
		id="key"+char(key)
	elif key in AUX_KEYS:
		id="key"+str(AUX_KEYS[key])
	if id not in _keys: return false
	if e.echo:return true
	if e.pressed:
		if not _held_keys.has(id):
			_key_make(id)
			_pending_keys[id]=_events
	elif _held_keys.has(id):
		_pending_keys.erase(id)
		_key_break(id)
	_input_feedback()
	return true
