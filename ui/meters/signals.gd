extends "res://ui/meters/inputs.gd"
## Transient response samples. Fixture owns dispatch, capture and cancellation.
## start() gets an immutable Diagnosis reading. A sample is an attempted stimulus,
## including an open path. Only the console's Record command can write a ticket.
## Controls use logical fixture coordinates. The live deck projects centimetres to
## these rectangles before press/move/release. Indicators never advance a check.
const SIGNAL_DEVICES=["tablet","phone","radio","router","camera","tv","reader","speaker","player"]
const INKED:=Rect2(58,162,384,159)
const WHEEL_AT:=Vector2(388,240)
const STATIONS:=[91.,97.,106.]
const RF_LOCK:=.2
const FM_CYCLE:=1.32
const FULL_BAND:=.8
const PATTERNS:=["Bars","White","Red","Grid"]
const ROUTES:=["Stereo","Left","Right"]
const TAPE_CM:=4.76
const TAPE_REF:=3150.
const BAND_STEPS:=49
const PROBE_COUNT:=10
const INK_LIMIT:=800
enum Return { CLEAN, LOCAL, MODULE, SILENT, BURST, CORRUPT }
# Gesture checkpoint. Only the active device's bounded transient values
# participate. Closing the deck, panning or Esc cannot accept a half-stroke.
const CANCEL_FIELDS:={
	"tv":["_mode","pattern_signal"],
	"camera":["_mode","focused","frame_written","shots","writes","image_frame","_camera_check"],
	"reader":["_pages","last_page","page_event","page_steps","ghost_line"],
	"phone":["_jack","charge","data_link","usb_samples"],
	"tablet":["_pen","ink_valid","_pen_bounds","_stroke","_lost"],
	"radio":["_scanning","_tuned","station","extended","_level","peak","fm_samples"],
	"router":["_scanning","_tuned","_level","echoes","rssi","gateway_ms","range_replies","_range_error"],
	"speaker":["_scanning","_tuned","_level","routing","output","sweep","tones","channel_bands","bands_heard","_band_error"],
	"player":["_mode","_paused","reel_angles","motor_angle","tape_rate","motor_rpm","tape_hz","_tape_clock","play_sample"]}
var pattern_signal:=""
var bands_heard:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var _band_error:=[Vector2.ONE,Vector2.ONE,Vector2.ONE]
var play_sample:=Vector2i.ZERO
var _checkpoint:={}
var signal_revision:=0
var response_profile:=Return.CLEAN
var _mode:=""
var _pages:=35
var last_page:=35
var page_event:=false
var ghost_line:=false
var page_steps:=[-1,-1,-1]
var _camera_check:=0.
var focused:=false
var frame_written:=false
var shots:=0
var writes:=0
var image_frame:=0
var _tuned:=0.
var _level:=0.
var extended:=true
var peak:=0.
var station:=-1
var fm_samples:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var output:=Vector2.ZERO
var routing:=0
var channel_bands:=Vector2i.ZERO
var sweep:=PackedVector2Array()
var tones:=0
var _scanning:=false
var echoes:=0
var rssi:=-100
var gateway_ms:=0
var range_replies:=[-1,-1,-1]
var _range_error:=[1.,1.,1.]
var _jack:=Vector2.ZERO
var charge:=false
var data_link:=false
var usb_samples:=[-1,-1,-1]
var _pen:=PackedVector2Array()
var ink_valid:=PackedByteArray()
var _pen_bounds:=Vector2.ZERO
var _stroke:=0.
var _lost:=0
var _paused:=""
var reel_angles:=Vector2.ZERO
var motor_angle:=0.
var tape_rate:=0.
var motor_rpm:=0
var tape_hz:=0
var _tape_clock:=0.

func _signal_setup():
	_checkpoint.clear()
	response_profile=Return.CLEAN
	if suspect:
		if not alive():response_profile=Return.SILENT
		elif local_fault():response_profile=Return.LOCAL
		elif b.r.casefile.variant==7:response_profile=Return.MODULE
		# A partial repair of a two-fault ticket may leave just one symptom.
		# Use the current measured result, never the original answer index.
		elif is_equal_approx(float(reading.value),32.):response_profile=Return.CORRUPT
		else:response_profile=Return.BURST
	_mode=""
	pattern_signal=""
	bands_heard.fill(Vector2.ZERO)
	_band_error.fill(Vector2.ONE)
	play_sample=Vector2i.ZERO
	_pages=35
	last_page=35
	page_event=false
	ghost_line=false
	page_steps.fill(-1)
	_camera_check=0.
	focused=false
	frame_written=false
	shots=0
	writes=0
	image_frame=0
	_level=0.
	_tuned=.5 if kind=="router" else 0.
	extended=true
	peak=0.
	station=-1
	fm_samples.fill(Vector2.ZERO)
	routing=0
	channel_bands=Vector2i.ZERO
	output=Vector2.ZERO
	_scanning=false
	tones=0
	sweep.resize(BAND_STEPS)
	sweep.fill(Vector2(-1.,-1.))
	echoes=0
	rssi=-100
	gateway_ms=0
	range_replies.fill(-1)
	_range_error.fill(1.)
	_jack=Vector2(162.,296.)
	charge=false
	data_link=false
	usb_samples.fill(-1)
	_pen.clear()
	ink_valid.clear()
	_stroke=0.
	_lost=0
	_paused=""
	reel_angles=Vector2.ZERO
	motor_angle=0.
	tape_rate=0.
	motor_rpm=0
	tape_hz=0
	_tape_clock=0.
	match kind:
		"tablet":
			controls.canvas=INKED
			hint="Draw one wavy line through A, B and C. Watch for gaps."
		"reader":
			controls.next=Rect2(327,228,117,50)
			controls.previous=Rect2(327,169,117,50)
			controls.tap=Rect2(64,163,225,157)
			hint="Try both page keys and tap the page. Watch the number and the ink."
		"camera":
			for id in ["focus","capture","review","finder"]:add_center(id,Vector2(82.+controls.size()*111.,228.),89.,70.)
			hint="Try Live, take a shot and open Saved. AF checks focus."
			_mode="finder"
		"tv":
			for i in 4:controls["pattern"+str(i)]=Rect2(321,153.+i*46.,137,41)
			hint="Press all four remote keys. Compare stripes on a solid field and a grid."
		"phone":
			add_center("plug",_jack,128.,100.)
			hint="Slide the gold grip up the jig. Move it left and right in the slot."
		"router":
			add_center("range",Vector2(262.5,246.),492.,96.)
			hint="Slide from near to far. Compare signal (dBm) and gateway replies (GW)."
			_network()
		"radio","speaker":
			add_center("tuner",WHEEL_AT,123.,128.)
			controls.minus=Rect2(309,296,54,36)
			controls.plus=Rect2(413,296,54,36)
			if kind=="radio":
				add_center("aerial",Vector2(110.,158.),136.,43.)
				for i in 3:add_center("preset"+str(i),Vector2(84.+84.*i,250.),72.,42.)
				hint="Tune 91, 97 and 106 MHz with the dial or presets. Compare signal and audio."
			else:
				add_center("channel",Vector2(103.,245.),92.,49.)
		"player":
			for id in ["rewind","play","forward","stop","pause"]:add_center(id,Vector2(80.+controls.size()*85.,257.),76.,54.)
			hint="Try Play, rewind and fast-forward. Watch both reels and the tape speed."
	_signal_feedback()

func _signal_feedback():
	signal_revision+=1
	var total:=4 if kind=="tv" else 3
	complete=enough(total)
	var n:=count_bits(seen,total)
	progress=float(n)/total
	detail="%d / %d sampled"%[n,total]
	match kind:
		"reader":
			if complete:detail="Back %d   Next %d   Tap %d"%page_steps
		"radio":
			detail="%d / 3 frequencies"%n
			if complete:
				var counts:=_fm_counts()
				detail="%d RF lock%s · Steady audio %d/3"%[counts.x,"" if counts.x==1 else "s",counts.y]
			if n==2:
				var missing:=0 if not caught(0) else 1 if not caught(1) else 2
				hint="Tune %d MHz with the dial or press its preset. Compare signal and audio."%STATIONS[missing]
		"router":
			detail="%d / 3 distances"%n
			if n==2:hint="Check the "+("near" if not caught(0) else "middle" if not caught(1) else "far")+" mark on the receiver rail."
			elif n==3:detail="GW / 10     %d  →  %d  →  %d"%range_replies
		"speaker":
			var left:=count_bits(channel_bands.x,3)
			var right:=count_bits(channel_bands.y,3)
			detail=bands_log() if complete else "Tried  L %d/3  R %d/3"%[left,right]
			progress=(left+right)/6.
			if left==3 and right!=3:hint="Tap L/R to include the right channel. Sweep low to high."
			elif right==3 and left!=3:hint="Tap L/R to include the left channel. Sweep low to high."
			else:hint="Sweep low to high. Full bands reach %s. L/R isolates a channel."%band_label(FULL_BAND)
		"phone":
			detail="%d / 3 positions"%n
			if caught(0) and not complete and plugged():
				hint="Slide the gold grip "+("left." if caught(1) else "right." if caught(2) else "to both ends.")
			elif not plugged():hint="Slide the gold grip up the jig. Move it left and right in the slot."
		"tablet":
			var vertical:=_pen_bounds.y-_pen_bounds.x>=INKED.size.y*.12
			if complete and not vertical:
				complete=false
				progress=.8
				if pressed=="canvas":
					detail="3 bands   ·   move up or down"
					hint="Keep drawing. Move up or down to check the other axis."
				else:
					detail="3 bands   ·   line too flat"
					hint="Draw a new angled line through A, B and C in one stroke."
			else:
				detail="%d / 3 bands   ·   "%n+gap_count()
				hint="Draw one wavy line through A, B and C. Watch for gaps."
		"camera":
			if complete:detail="%d fps   ·   %d/%d written"%[camera_fps(),writes,shots]
			if not caught(2):hint="Press Live to check preview. Compare a shot with Saved."
			elif not caught(0):hint="Press the red shutter. AF lets you check focus first."
			elif not caught(1):hint="Open Saved to see the known good photo."
		"player":detail="%d / 3 transport modes"%n

func _signal_cancel():
	if _checkpoint.is_empty():return
	for k in _checkpoint:set(k,_checkpoint[k])
	_checkpoint.clear()
	signal_revision+=1

func _signal_press(id:String,pt:Vector2):
	if id not in controls or not pt.is_finite():return
	_checkpoint={"seen":seen,"complete":complete,"progress":progress,"detail":detail,"note":note,"hint":hint,"selected":selected,"since":since}
	for k in CANCEL_FIELDS[kind]:
		var value:Variant=get(k)
		_checkpoint[k]=value.duplicate() if value is Array or value is PackedVector2Array or value is PackedByteArray else value
	mark(id)
	match kind:
		"reader":_turn_page(id)
		"camera":_camera_key(id)
		"tv":
			_mode=id
			var i:=int(id.right(1))
			check_in(i,"sample_dpad")
			var state:String=["clean","bands","columns","no return","drops","bad pixels"][response_profile]
			pattern_signal=state
			flash(PATTERNS[i]+" / "+state)
		"player":_transport(id)
		"radio","speaker":
			if id=="tuner":
				dial_start(WHEEL_AT,pt,_tuned)
				_tuning(_tuned)
			elif id in ["minus","plus"]:
				var step:=.05 if kind=="radio" else .1
				_tuning(_tuned+(step if id=="plus" else -step))
			elif id=="channel":
				routing=(routing+1)%3
				cue("sample_buttons")
				_speaker()
			elif id=="aerial":
				extended=not extended
				cue("sample_buttons")
				_receiver()
			elif id.begins_with("preset"):_tuning((STATIONS[int(id.right(1))]-88.)/20.,false)
		"router":_slide_receiver(pt)
		"phone":
			if plugged():first.y+=61.
		"tablet":
			_pen.clear()
			_draw_ink(pt)
	_signal_feedback()

func _signal_motion(pt:Vector2):
	if not pt.is_finite():return
	match kind:
		"phone":_move_cradle(pt-first)
		"tablet":_draw_ink(pt)
		"radio","speaker":
			if pressed=="tuner":_tuning(dial_move(WHEEL_AT,pt,1.,108.))
		"router":_slide_receiver(pt)
	_signal_feedback()

func _turn_page(id:String):
	var i:=["previous","next","tap"].find(id)
	check_in(i,"sample_buttons")
	last_page=_pages
	page_event=alive()
	match response_profile:
		Return.LOCAL:page_event=id!="next"
		Return.BURST:page_event=valid_sample(i)
		Return.CORRUPT:page_event=id!="tap"
	if page_event:
		var step:=2 if response_profile==Return.CORRUPT else 1
		_pages=clampi(_pages+(-step if i==0 else step),1,99)
	page_steps[i]=absi(_pages-last_page)
	if page_steps[i]:ghost_line=response_profile==Return.MODULE
	flash((["Back","Next","Touch"][i]+" / %02d"%_pages) if page_event else ["Back","Next","Touch"][i]+" / no event")

func camera_live()->bool:
	return response_profile not in [Return.LOCAL,Return.SILENT]

func camera_fps()->int:
	if not camera_live():return 0
	return 12 if response_profile==Return.BURST else 30

func _camera_key(id:String):
	_mode=id
	_camera_check=0.
	if id=="focus":
		cue("sample_left")
		focused=camera_live() and response_profile!=Return.CORRUPT
		flash("AF locked" if focused else "No focus lock")
		return
	check_in(["capture","review","finder"].find(id),"sample_left")
	match id:
		"capture":
			shots=mini(shots+1,9999)
			focused=camera_live() and response_profile!=Return.CORRUPT
			frame_written=focused and (response_profile!=Return.MODULE or shots%2==0) and (response_profile!=Return.BURST or valid_sample(shots))
			if frame_written:writes=mini(shots,writes+1)
			image_frame=floori(time*camera_fps())
			if not camera_live():flash("No live frame")
			else:flash("Stored / %04d"%shots if frame_written else "Write missed" if focused else "Frame corrupt")
		"finder":
			focused=false
			flash("Live / data error" if response_profile==Return.CORRUPT else "Live / %d fps"%camera_fps())
		"review":
			focused=false
			flash("No return" if not alive() else "Playback errors" if response_profile in [Return.BURST,Return.CORRUPT] else "Saved reference")

func plugged()->bool:
	return _jack.y<250.

func _move_cradle(p:Vector2):
	if p.y< -37. or plugged() and p.y< -12.:
		_jack=Vector2(162.+clampf(p.x,-64.,64.),235.)
		if not caught(0):_usb(0)
		_usb(1 if p.x>32. else 2 if p.x< -32. else 0)
	else:
		_jack=Vector2(162.,clampf(296.+p.y,255.,296.))
		data_link=false
		charge=false
		flash("Align grip")

func _usb(i:int):
	check_in(i,["fixture","sample_left","sample_right"][i])
	charge=alive()
	data_link=alive()
	match response_profile:
		Return.LOCAL:
			charge=i!=1
			data_link=i==0
		Return.MODULE:data_link=i==0
		Return.BURST:
			charge=i!=2
			data_link=charge and valid_sample(i)
		Return.CORRUPT:data_link=false
	usb_samples[i]=int(charge)+2*int(data_link)
	flash("Charge + data" if data_link else "Charge only" if charge else "No connection")

func _release_phone():
	# Locked cradle until release. Logical span stays fixed for a re-grab.
	if not plugged():
		_jack=Vector2(162.,296.)
		charge=false
		data_link=false
		if caught(0):flash("Disconnected")
	else:
		_jack.x=162.
		_usb(0)
	_signal_feedback()
	add_center("plug",_jack,128.,100.)

func gap_count()->String:
	return str(_lost)+(" gap" if _lost==1 else " gaps")

func pen_uv(pt:Vector2)->Vector2:
	return (pt-INKED.position)/INKED.size

func _draw_ink(pt:Vector2):
	if not pt.is_finite():return
	var next:=pt.clamp(INKED.position+Vector2(8.,7.),INKED.end-Vector2(8.,7.))
	if _pen.is_empty():
		seen=0
		_lost=0
		_stroke=0.
		ink_valid.clear()
		_pen_bounds=Vector2(next.y,next.y)
		_ink_point(next)
	else:
		# Traverse each crossed strip even at very low pointer sample rates.
		var prev:=_pen[-1]
		var length:=next.distance_to(prev)
		if length<.6:return
		var steps:=maxi(1,ceili(length/3.))
		for i in range(1,steps+1):
			_stroke+=length/steps
			_ink_point(prev.lerp(next,float(i)/steps))
	if _pen.size()>INK_LIMIT:
		_pen=_pen.slice(_pen.size()-INK_LIMIT)
		ink_valid=ink_valid.slice(ink_valid.size()-INK_LIMIT)
	var v:=pen_uv(next)
	flash("X %03d  Y %03d"%[roundi(v.x*999.),roundi(v.y*999.)] if ink_valid[-1] else "No coordinates")

func _ink_point(pt:Vector2):
	var u:=pen_uv(pt).x
	_pen_bounds.x=minf(_pen_bounds.x,pt.y)
	_pen_bounds.y=maxf(_pen_bounds.y,pt.y)
	if u<=.23:check_in(0,"probe_live")
	if u>.40 and u<.60:check_in(1,"probe_live")
	if u>=.77:check_in(2,"probe_live")
	var ok:=alive()
	match response_profile:
		Return.LOCAL:ok=absf(u-.5)>.072
		Return.MODULE:ok=_stroke<140. or fposmod(_stroke-140.,80.)>27.
		Return.BURST:ok=valid_sample(floori(_stroke/16.))
		Return.CORRUPT:ok=posmod(floori(pt.x/17.),3)==0
	if not ok and (ink_valid.is_empty() or ink_valid[-1]):_lost+=1
	_pen.append(pt)
	ink_valid.append(int(ok))

func _crossed(a:float,c:float,x:float,tolerance:float)->bool:
	return minf(a,c)<=x+tolerance and maxf(a,c)>=x-tolerance

func _tuning(t:float,continuous:=true):
	if not is_finite(t):return
	var last:=_tuned
	_tuned=clampf(t,0.,1.)
	if kind=="radio":_tuned=roundf(200.*_tuned)/200.
	var a:=last if continuous and _scanning else _tuned
	_scanning=true
	if kind=="radio":
		if roundi(last*20.)!=roundi(_tuned*20.):cue("sample_dpad")
		_receiver()
	else:
		# Keep the closest stimulus to each band center independently for
		# each channel. Dragging past a notch cannot erase its reading.
		for i in 3:
			if not _crossed(a,_tuned,i*.5,.174):continue
			var point:=clampf(i*.5,minf(a,_tuned),maxf(a,_tuned))
			var distance:=absf(point-i*.5)
			var sample:=_stereo(point)
			if routing!=2 and distance<=_band_error[i].x:
				channel_bands.x|=1<<i
				bands_heard[i].x=sample.x
				_band_error[i].x=distance
			if routing!=1 and distance<=_band_error[i].y:
				channel_bands.y|=1<<i
				bands_heard[i].y=sample.y
				_band_error[i].y=distance
		seen=channel_bands.x&channel_bands.y
		var first_step:=roundi(minf(a,_tuned)*(BAND_STEPS-1))
		var last_step:=roundi(maxf(a,_tuned)*(BAND_STEPS-1))
		for i in range(first_step,last_step+1):
			var response:=_stereo(float(i)/(BAND_STEPS-1))
			if routing==1:response.y=sweep[i].y
			if routing==2:response.x=sweep[i].x
			sweep[i]=response
		_speaker()
	_signal_feedback()

func frequency_hz()->int:
	return roundi(62.5*pow(2.,_tuned*7.))

func fm_mhz()->float:
	return 88.+20.*_tuned

# The preset lamp, LCD, readout and notebook classify the same measured
# RF/audio pair. A short aerial attenuates both signals together.
func fm_steady(pair:Vector2)->bool:
	return pair.x>=RF_LOCK and pair.y>pair.x*.5

func fm_cutout()->bool:
	return station>=0 and peak>0. and not fm_steady(fm_samples[station])

func fm_status()->String:
	if station<0:return "Scan"
	if peak<=0.:return "Silent"
	return "Cuts" if fm_cutout() else "Lock"

# At each detent the jig measures one complete simulated cycle. The stored
# audio is its mean. In a cutout the signal returns at full strength for
# only part of the cycle. Reduced motion holds the mean and the same label.
func fm_audio()->float:
	if b.reduced or not fm_cutout():return peak
	return _level if fposmod(time,FM_CYCLE)<FM_CYCLE*peak/_level else 0.

func _fm_counts()->Vector3i:
	var counts:=Vector3i.ZERO
	for pair in fm_samples:
		if pair.x<RF_LOCK:continue
		counts.x+=1
		if fm_steady(pair):counts.y+=1
		elif pair.y>0.:counts.z+=1
	return counts

func fm_log()->String:
	if kind!="radio" or mode!="response" or not complete:return ""
	var counts:=_fm_counts()
	var summary:="RF lock %d/3 · Steady audio %d/3"%[counts.x,counts.y]
	if counts.z:summary+=" · %d cut out"%counts.z
	return summary

func band_full(level:float)->bool:
	return level>=FULL_BAND

func band_label(level:float)->String:
	# A value just under the mark must not round up to a passing display.
	var percent:=roundi(level*100.)
	var below:=not band_full(level) and percent==roundi(FULL_BAND*100.)
	return ("<" if below else "")+"%d%%"%percent

# Three center readings alone can miss a recurring dip between marks.
# Count distinct, sharp falls from at least half output to less than a
# quarter in one sweep step. A smooth, weak response alone is not a cut.
func _sweep_dips()->bool:
	for side in 2:
		var drops:=0
		var last:=-1.
		for pair in sweep:
			if pair[side]<0.:drops=0
			elif last>=.5 and pair[side]<.25:
				drops+=1
				if drops>1:return true
			last=pair[side]
	return false

func bands_log()->String:
	if kind!="speaker" or mode!="response" or not complete:return ""
	var full:=Vector2i.ZERO
	var weak:=false
	for pair in bands_heard:
		for side in 2:
			if band_full(pair[side]):full[side]+=1
			elif pair[side]>0.:weak=true
	var summary:="Full bands L %d/3 R %d/3"%[full.x,full.y]
	if _sweep_dips():return summary+" · Dips"
	if weak:return summary+" · Weak"
	if full==Vector2i.ZERO:return summary+" · Silent"
	return summary

func _receiver():
	station=-1
	_level=0.
	for i in 3:
		var error:=absf(STATIONS[i]-fm_mhz())
		if error<1.:
			_level=(1.-smoothstep(.05,1.,error))*(1. if extended else .37)
			if error<=.45:station=i
	match response_profile:
		Return.SILENT,Return.LOCAL:_level=0.
		Return.BURST:_level*=.55 if station>=0 and valid_sample(station) else 0.
		Return.CORRUPT:_level*=.32
	if _level<RF_LOCK:station=-1
	peak=_level if station>=0 else 0.
	if response_profile==Return.MODULE:peak*=.27
	if response_profile==Return.CORRUPT:peak=0.
	# Store only the observed point, including a silent station. Rechecking
	# with the aerial extended replaces the attenuated sample at that point.
	for i in STATIONS.size():
		if absf(fm_mhz()-STATIONS[i])>.45:continue
		fm_samples[i]=Vector2(_level,peak)
		check_in(i,"")
	flash("%.1f MHz · %s"%[fm_mhz(),fm_status()] if alive() else "No return")

func _stereo(t:float)->Vector2:
	var amplitude:=Vector2(.93-.032*cos(9.*t),.91-.04*cos(8.*t+.7))
	match response_profile:
		Return.SILENT:amplitude=Vector2.ZERO
		Return.LOCAL:amplitude*=smoothstep(.415,.57,t)
		Return.MODULE:amplitude.y*=smoothstep(.09,.155,absf(t-.51))
		Return.BURST:amplitude*=.18 if not valid_sample(roundi(20.*t)) else .8
		Return.CORRUPT:amplitude=Vector2(.16+.2*absf(cos(25.*t)),.04+.5*absf(sin(14.*t)))
	return amplitude

func _speaker():
	output=_stereo(_tuned)
	if routing==1:output.y=0.
	elif routing==2:output.x=0.
	_level=maxf(output.x,output.y)
	tones+=1
	var value:="%d Hz"%frequency_hz()
	if routing!=2:value+=" L"+band_label(output.x)
	if routing!=1:value+=" R"+band_label(output.y)
	flash(value)

func _slide_receiver(pt:Vector2):
	if not pt.is_finite():return
	_tuned=clampf((pt.x-116.)/293.,0.,1.)
	_scanning=true
	_network()
	# Keep the nearest actual sample to each printed mark, even while the
	# receiver travels on. A jump from end to end leaves the middle blank.
	for i in 3:
		var distance:=absf(_tuned-i*.5)
		if distance>.12 or distance>_range_error[i]:continue
		_range_error[i]=distance
		range_replies[i]=echoes
		check_in(i,"sample")
	flash("%d/10 replies"%echoes)

func _network():
	# A private fixture replay. No host, socket or network APIs are involved.
	var strength:=-37.-23.*_tuned
	var lost:=0
	match response_profile:
		Return.SILENT:
			strength=-100.
			lost=PROBE_COUNT
		Return.LOCAL:
			strength-=43.*smoothstep(.04,.87,_tuned)
			lost=roundi(10.*smoothstep(.24,.91,_tuned))
		Return.MODULE:
			strength-=29.*smoothstep(.54,.94,_tuned)
			lost=roundi(7.*smoothstep(.55,.94,_tuned))
		Return.BURST:
			strength-=18.
			lost=roundi(6.-return_level()*5.+_tuned*4.)
		Return.CORRUPT:lost=7
	rssi=clampi(roundi(strength),-100,-30)
	echoes=clampi(PROBE_COUNT-lost,0,PROBE_COUNT)
	gateway_ms=0 if echoes==0 else roundi(2.+_tuned*4.+lost*2.3)
	_level=clampf((float(rssi)+95.)/58.,0.,1.)

func _transport(id:String):
	if id=="pause":
		if _mode=="pause":_mode=_paused
		elif _mode in ["play","rewind","forward"]:
			_paused=_mode
			_mode="pause"
		cue("sample_buttons")
	elif id=="stop":
		_mode="stop"
		_paused=""
		cue("sample_buttons")
	else:
		_mode=id
		_paused=""
		check_in(["play","rewind","forward"].find(id),"sample_buttons")
	_tach()

func _tach():
	var running:=_mode in ["play","rewind","forward"] and alive()
	var factor:=1.
	match response_profile:
		Return.LOCAL:factor=0.
		Return.MODULE:factor=.73+.136*sin(9.*_tape_clock)
		Return.BURST:factor=.66 if valid_sample(floori(_tape_clock*5.)) else .08
		Return.CORRUPT:factor=.39 if _mode=="play" else .27
	motor_rpm=0 if not running else 1540 if response_profile==Return.LOCAL else roundi(1240.*factor)
	tape_rate=0. if not running else TAPE_CM*factor*(1. if _mode=="play" else -3.5 if _mode=="rewind" else 3.5)
	tape_hz=roundi(TAPE_REF*factor) if running and _mode=="play" else 0
	if _mode=="play":play_sample=Vector2i(tape_hz,motor_rpm)
	if not alive():note="No return"
	elif not running:note="Paused" if _mode=="pause" else "Stopped"
	elif is_zero_approx(tape_rate):note="Tape stopped"
	elif _mode=="play":note="%.2f cm/s"%tape_rate
	else:note=("REW" if _mode=="rewind" else "FF")+" ×%.1f"%(absf(tape_rate)/TAPE_CM)

func _signal_tick(dt:float):
	if not is_finite(dt) or dt<=0.:return
	if kind=="camera":_camera_check=minf(1.,_camera_check+dt*4.)
	if kind=="player" and _mode in ["play","rewind","forward"]:
		var previous:=floori(_tape_clock*5.)
		_tape_clock+=dt
		if b.reduced:
			# Retain real slip and dropout measurements without moving the reels.
			if previous!=floori(_tape_clock*5.) and response_profile in [Return.BURST,Return.MODULE]:
				_tach()
				signal_revision+=1
			return
		_tach()
		motor_angle=fposmod(motor_angle+float(motor_rpm)*dt*TAU/60.,TAU)
		# Both spools move the same length of tape per second. The smaller
		# take-up pack spins faster. Clockwise on rewind, opposite on play.
		reel_angles.x=fposmod(reel_angles.x-dt*tape_rate/1.62,TAU)
		reel_angles.y=fposmod(reel_angles.y-dt*tape_rate/1.23,TAU)

func _signal_draw():
	# A missing adapter cannot substitute a 2D response test.
	scope("Device display","Reconnect", "dc",0.,false)

