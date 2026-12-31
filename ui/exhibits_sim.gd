extends RefCounted
## The four cabinet experiments are self-contained. The live world supplies
## a display mesh only. Nothing here owns a ticket, inventory, XP or a save.
## Commands return the name of an existing sound for the UI to play.
const IDS:=["compact","pocket","circuit","fan"]
const LABEL:=["Steady the picture","Pine Post","Find the break","Quiet cooling"]
const MAX_STEP:=16
const TRIM:=[[10,6],[5,12],[12,9],[6,3]]
const DIRECTION:=[Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]
const MAP:=[".......#",".##..#..","..##..#.",".#....#.","....#...","##....#."]
const START:=[Vector2i(0,4),Vector2i(7,4),Vector2i(0,0),Vector2i(2,5)]
const ADDRESS:=[Vector2i(7,1),Vector2i(0,1),Vector2i(7,5),Vector2i(6,0)]
const BOUNCE:=[5,3,7,6]
const PAIR:=[11,9,13,12]
const LINKS:=[8,11,7,9]
const PADS:="ABCDE"
const HISTORY:=96
const TEMP_LIMIT:=69.
const NOISE_LIMIT:=32.
const VENTS:=7
var id:=""
var index:=-1
var profile:=0
var dials:Array[int]=[0,0]
var done:=false
var dwell:=0.
var message:=""
var warn:=false
var change:=0
var age:=0.
var courier:=Vector2i.ZERO
var destination:=Vector2i.ZERO
var pulses:Array[int]=[]
var received:Array[int]=[]
var clean_pair:=false
var moves:=0
var checked:=false
var last_key:=-1
var since_key:=0.
var gap:=-1
var patched:=false
var reference:=false
var pending:=-1
var readings:Array[Dictionary]=[]
var filter_mask:=0
var loaded:=false
var tripped:=false
var temp:=0.
var samples:Array[float]=[]
var sample_timer:=0.
var phase:=0.

func configure(which:String,variant:int)->bool:
	if which not in IDS or variant<0 or variant>=4:return false
	id=which
	index=IDS.find(id)
	profile=variant
	dials=[2,13]
	done=false
	dwell=0.
	warn=false
	age=0.
	match id:
		"compact":
			message="Both signals are out of step. Line timing tilts the picture. Frame timing makes it roll."
		"pocket":
			dials[0]=0
			pulses.clear()
			received.clear()
			checked=false
			clean_pair=false
			last_key=-1
			since_key=1.
			courier=START[profile]
			destination=ADDRESS[profile]
			moves=0
			message="A generates two test presses. The scope compares the raw switch with the filtered input."
		"circuit":
			gap=[2,0,3,1][profile]
			patched=false
			reference=false
			pending=-1
			readings.clear()
			message="Drag between two pads. A low reading means a continuous path. OL means an open path."
		"fan":
			dials[0]=[11,9,10,8][profile]
			filter_mask=(1<<VENTS)-1
			loaded=false
			tripped=false
			temp=target_temp()
			samples=[temp]
			sample_timer=0.
			phase=0.
			message="Try the full load. Watch how heat changes as the fan draws air through the grille."
	change+=1
	return true

func _say(line:String,cue:String,alert:=false)->String:
	message=line
	warn=alert
	change+=1
	return cue

func _finish(line:String)->String:
	done=true
	return _say(line,"lab_pass")

func set_dial(which:int,value:int)->String:
	if done or id not in ["compact","pocket","fan"] or which<0 or which>int(id=="compact"):return ""
	var next:=clampi(value,0,MAX_STEP)
	if dials[which]==next:return ""
	dials[which]=next
	dwell=0.
	match id:
		"compact":
			if in_sync():return _say("Both dials match. Watch the picture settle.","align")
			if dials[0]==TRIM[profile][0]:return _say("The lines are straight. Match the frame clock to stop the roll.","toggle")
			if dials[1]==TRIM[profile][1]:return _say("The roll has stopped. Match the line clock to straighten the picture.","toggle")
			return _say("Compare each clock with its reference. Use the wheel over a dial for fine adjustments.","toggle")
		"pocket":
			clean_pair=false
			checked=false
			pulses.clear()
			received.clear()
			return _say("Filter changed. Tap A to check both presses again.","toggle")
	return _heat_note("toggle")

func in_sync()->bool:
	return id=="compact" and dials[0]==TRIM[profile][0] and dials[1]==TRIM[profile][1]

func clock(which:int,ref:=false)->String:
	if which not in [0,1]:return ""
	var value:int=TRIM[profile][which] if ref else dials[which]
	return "%.3f kHz"%(15.5+value*.025) if not which else "%.2f Hz"%(59.6+value*.05)

func error(which:int)->int:
	if which not in [0,1]:return 0
	return dials[which]-int(TRIM[profile][which])

func _presses(pair:bool):
	# Edges closer than the holdoff to the last accepted edge are ignored.
	# A sends one noisy transition and a second clean transition. The D-pad
	# emits one noisy transition per step. B only returns the courier home.
	pulses=[0,BOUNCE[profile]]
	if pair:pulses.append(PAIR[profile])
	received.clear()
	for t in pulses:
		if received.is_empty() or t-received.back()>=dials[0]:received.append(t)

func key(which:int)->String:
	if id!="pocket" or done or which<0 or which>5:return ""
	last_key=which
	since_key=0.
	if which==5:
		courier=START[profile]
		moves=0
		return _say("The courier is home. Your filter setting stays in place.","reset")
	_presses(which==4)
	if which==4:
		checked=true
		clean_pair=received.size()==2 and received[1]==PAIR[profile]
		if not clean_pair:
			if received.size()==2:return _say("That second edge was bounce. The real press got cut off. Try a slightly longer window.","orbit_hit",true)
			if received.size()>2:return _say("Three edges got through. The extra one is contact bounce. Try a longer window.","orbit_hit",true)
			return _say("Only one edge got through. The filter swallowed a real press. Shorten the window.","orbit_hit",true)
		if courier==destination:return _finish("Delivered. Your filter rejected the bounce and kept the next real press.")
		return _say("Two presses received. Guide the courier to the mailbox using the D-pad.","orbit_pick")
	moves+=1
	var origin:=courier
	for i in received.size():
		var into:Vector2i=courier+DIRECTION[which]
		if not walkable(into):break
		courier=into
	if clean_pair and courier==destination:return _finish("Delivered. A good debounce window gives one move per tap and keeps fast inputs.")
	if received.size()>1:return _say("One tap produced two events. Adjust the filter and run A to check it.","orbit_hit",true)
	if courier==destination:return _say("At the mailbox. Tap A to check that a rapid pair of presses still gets through.","orbit_pick")
	if courier==origin:return _say("A tree blocks that direction. Try another street.","orbit_hit",true)
	if not clean_pair:return _say("One step registered. Tap A to check that a rapid pair still gets through.","orbit_move")
	return _say("One step per tap. Follow the streets to the mailbox.","orbit_move")

static func walkable(pos:Vector2i)->bool:
	return pos.x>=0 and pos.x<8 and pos.y>=0 and pos.y<6 and MAP[pos.y][pos.x]!="#"

func pad(which:int)->String:
	if id!="circuit" or done or which<0 or which>4:return ""
	if pending==which:
		pending=-1
		return _say("Lead lifted. Pick any two different pads.","cancel")
	if pending==-1:
		pending=which
		return _say("One lead on "+PADS[which]+". Touch another pad to complete the measurement.","pickup")
	return probe(pending,which)

func probe(a:int,b:int)->String:
	if id!="circuit" or done or a<0 or b<0 or a>4 or b>4 or a==b:return ""
	pending=-1
	var first:=mini(a,b)
	var last:=maxi(a,b)
	var open:=not patched and first<=gap and last>gap
	var cents:=0
	for i in range(first,last):cents+=LINKS[i]
	var text:="OL" if open else "%.2f Ω"%(cents*.01)
	readings.push_front({"a":first,"b":last,"ol":open,"text":text})
	if readings.size()>4:readings.pop_back()
	if patched and first==0 and last==4:return _finish("The full path conducts again. Local tests found the break. The end-to-end check proved the repair.")
	if patched:return _say("This stretch conducts. Check the full run from A to E.","probe_live")
	if not open:
		reference=true
		return _say("Low resistance here. Use this as your working reference and check a different span.","probe_live")
	if last-first>1:return _say("There is a break somewhere in this span. Try checking a shorter section.","probe_off")
	if not reference:return _say("This one joint reads open. Compare it with a working span, then select this joint again.","probe_off")
	return _say("One joint reads open. Fit a link across the selected span, then test the whole path.","probe_off")

func patch()->String:
	if id!="circuit" or done or patched:return ""
	if pending!=-1 or readings.is_empty():return _say("Finish a measurement before fitting the new link.","lab_warn",true)
	var pair:Dictionary=readings[0]
	if pair.b-pair.a!=1:return _say("This clip spans just one joint. Select two neighboring pads.","lab_warn",true)
	if not pair.ol:return _say("That section conducts. Look for a gap along the other sections.","lab_warn",true)
	if not reference:return _say("First check a working span to confirm the meter response.","lab_warn",true)
	patched=true
	return _say("Link seated. Test from A to E to confirm that every section now conducts.","board_seat")

func speed()->int:
	return 20+dials[0]*5

func clogged(i:int)->bool:
	return i>=0 and i<VENTS and (filter_mask & (1<<i))!=0

func blocks()->int:
	var n:=0
	for i in VENTS:n+=int(clogged(i))
	return n

func airflow()->float:
	return speed()*.01*(1.-blocks()*.105)

func noise()->float:
	return 17.4+32.*pow(speed()*.01,2.)+blocks()*.5

func target_temp()->float:
	# Fictional accelerated thermal model. The load sets heat input.
	# Blocked passages reduce air velocity without slowing the rotor.
	return 23.+(9. if loaded else 3.)*7.2/(.26+1.95*airflow())

func qualified()->bool:
	return loaded and temp<=TEMP_LIMIT and target_temp()<=TEMP_LIMIT and noise()<=NOISE_LIMIT

func clear_vent(slot:int)->String:
	if id!="fan" or done or not clogged(slot):return ""
	filter_mask&=~(1<<slot)
	dwell=0.
	return _heat_note("lint" if not filter_mask else "swab")

func power()->String:
	if id!="fan" or done:return ""
	loaded=not loaded
	tripped=false
	dwell=0.
	return _heat_note("energize" if loaded else "line_stop")

func _heat_note(cue:String)->String:
	if not loaded:
		if tripped:return _say("The guard lowered the load. Clear the grille or raise the fan speed, then try 9 W again.",cue,true)
		return _say("At idle the unit makes less heat. Test under 9 W to check your setting.",cue)
	if filter_mask and target_temp()>TEMP_LIMIT:return _say("The blades are turning but the grille is clogged. Sweep the dust off the bars.",cue)
	if noise()>NOISE_LIMIT:return _say("The noise level is high. Reduce fan speed while keeping the unit cool.",cue,true)
	if target_temp()>TEMP_LIMIT:return _say("Airflow is low for this load. Try increasing the fan speed.",cue,true)
	return _say("Watch the trace settle. Hold both readings within limits for two seconds.",cue)

func advance(dt:float)->String:
	if not is_finite(dt) or dt<=0. or not id:return ""
	var elapsed:=minf(dt,.125)
	age+=elapsed
	since_key+=elapsed
	if id=="fan":
		phase=fposmod(phase+elapsed*(2.+speed()*.075),TAU)
		temp=lerpf(temp,target_temp(),1.-exp(-elapsed*1.23))
		sample_timer+=elapsed
		if sample_timer>=.125:
			sample_timer-=.125
			samples.append(temp)
			if samples.size()>HISTORY:samples.pop_front()
		if loaded and temp>=91.:
			dwell=0.
			tripped=true
			loaded=false
			return _heat_note("guard")
	if done:return ""
	if id=="compact" and in_sync():
		dwell+=elapsed
		if dwell>=1.25:return _finish("Picture locked. Each line starts in the right place and the frames arrive on time.")
	elif id=="fan":
		if qualified():
			dwell+=elapsed
			if dwell>=2.:return _finish("Stable at 9 W. A clear air path moves heat away without running the fan flat out.")
		else:dwell=0.
	return ""
