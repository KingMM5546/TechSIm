extends RefCounted
## Small faceplates drawn directly into the tester, in its 500 x 498 view.
## All measurements come from Diagnosis. Moving the controls only changes
## the local fixture until the player deliberately records the sample.
const Surface=preload("res://ui/meters/surface.gd")
const PAPER=Color("fff7e6")
const INK=Color("133633")
const NIGHT=Color("132c2d")
const GREEN=Color("146b55")
const RUST=Color("a4492b")
const BRICK=Color("c05735")
const MILK=Color("fffdf4")
const MIST=Color("e2ebde")
const MUTED=Color("41605a")
const EDGE=Color("cbd7ca")
const DEEP=Color("081d20")
const GRID=Color("284749")
const FOG=Color("a5c7bc")
const MINT=Color("88e7c1")
const GOLD=Color("efbb65")
const STEEL=Color("688281")
const CLAY=Color("d8ccb1")
const AMBER=Color("fda575")
const CASE=Color("e8dac0")
const COPPER=Color("cba16a")
const SCOPE=Rect2(18,56,464,72)
const PLATE=Rect2(18,139,464,207)
const RECORD=Rect2(249,427,233,51)

var h # diagnostics.gd owns the Control, text and style cache
var b
var kind:="pad"
var mode:=""
var reading:Dictionary={}
var suspect:=false
var pressed:=""
var selected:=""
var first:=Vector2.ZERO
var pointer:=Vector2.ZERO
var seen:=0
var progress:=0.
var travel:=Vector2.ZERO
var time:=0.
var since:=0.
var pulse:=-1.
var note:=""
var hint:=""
var detail:=""
var score:=0.
var complete:=false
var controls:Dictionary={}
var cooldown:=0.
var held:=0.
var repeats:=0
var scroll:=0.
var _dial:=0.
var _angle:=0.
var _radial:=false
var _dial_start:=0.
var _numeric:Dictionary={}
const SAMPLE_COUNT:=112
var _returns:=PackedVector2Array()
var _next_sample:=0
var _interval:=0.
var _channel:=Vector2.ZERO
var _decay:=0.

func attach(dock):
	h=dock
	b=h.bench

func prepare(id:String,data:Dictionary):
	kind=b.kind()
	mode=id
	reading=data
	suspect=reading.get("suspect",false)
	pressed=""
	selected=""
	first=Vector2.ZERO
	pointer=Vector2.ZERO
	seen=0
	progress=0.
	travel=Vector2.ZERO
	time=0.
	since=0.
	pulse=-1.
	note=""
	hint=""
	detail=""
	score=0.
	complete=false
	held=0.
	repeats=0
	scroll=0.
	_dial=0.
	_radial=false
	cooldown=0.
	controls.clear()
	_numeric.clear()
	_returns.resize(SAMPLE_COUNT)
	_returns.fill(Vector2.ZERO)
	_next_sample=0
	_interval=0.
	_channel=Vector2.ZERO
	_decay=0.

func tick(dt:float):
	if not b.reduced:time+=dt
	cooldown=maxf(0.,cooldown-dt)
	since+=dt
	if pressed:held+=dt
	if not b.reduced and mode=="response":
		_interval+=minf(dt,.1)
		while _interval>=1./55.:
			_interval-=1./55.
			if _decay>0.:
				_decay=maxf(0.,_decay-1./55.)
				if _decay<=0.:_channel=Vector2.ZERO
			_store_sample(_channel)

func _store_sample(level:Vector2):
	_returns[_next_sample]=level
	_next_sample=(_next_sample+1)%SAMPLE_COUNT

func signal_at(level:Vector2,hold:=0.):
	# Hold very short in-game edges in the trace so a tap between render
	# frames leaves an observable return too. Never modify the actual fault.
	_channel=level if alive() else Vector2.ZERO
	_decay=hold
	_store_sample(_channel)
	if b.reduced:
		for i in 4:_store_sample(_channel)
		if hold>0.:
			_channel=Vector2.ZERO
			_store_sample(_channel)

func cue(id:="sample",force:=false):
	if cooldown<=0. or force:
		b.sound.emit(id)
		cooldown=.066

func flash(text:String):
	since=0.
	note=text

func mark(id:String):
	selected=id
	pulse=time
	since=0.

func hit(id:String)->bool:
	return h.hover==id or h.focus==id or pressed==id

func number(value:float,unit:String)->String:
	if unit in ["%","°C"]:return "%.0f"%value+(" " if unit!="%" else "")+unit
	if unit=="Ω" and absf(value)>=999.:return "OL"
	return "%.2f"%value+" "+unit

func measure_name()->String:
	if reading.unit=="%":return preload("res://bench/diagnosis.gd").response_label(reading)
	return number(float(reading.value),reading.unit)

func ref_text()->String:
	return str(reading.get("reference",""))

func sample_text()->String:
	return str(reading.get("detail",""))

func line(a:Vector2,c:Vector2,col:Color,weight:=1.5):
	h.draw_line(a,c,col,weight,true)

func dot(c:Vector2,r:float,col:Color,width:=-1.):
	h.draw_circle(c,maxf(.1,r),col,width<0.,width,true)

func ring(c:Vector2,r:float,col:Color,width:=1.6):
	dot(c,r,col,width)

func label(text:String,x:float,y:float,px:int,col:Color,width:float,align_center:=false,font:Font=null):
	h.label(text,x,y,px,h.bold if font==null else font,col,width,align_center)

func mono(text:String,x:float,y:float,px:int,col:Color,width:float,align_center:=false):
	h.label(text,x,y,px,h.mono,col,width,align_center)

func caption(c:Vector2,text:String,width:float,size:=14,col:=INK):
	mono(text,c.x-width*.5,c.y,size,col,width,true)

func wave(pts:PackedVector2Array,c:Color,w:=2.):
	if pts.size()>1: h.draw_polyline(pts,c,w,true)

func plate(color:=MIST):
	Surface.plate(h,PLATE,color)

func grid(r:Rect2,columns:=10,rows:=4,color:=GRID):
	for i in range(columns+1):
		var px:=r.position.x+i*r.size.x/columns
		line(Vector2(px,r.position.y),Vector2(px,r.end.y),color,.8)
	for i in range(rows+1):
		var py:=r.position.y+i*r.size.y/rows
		line(Vector2(r.position.x,py),Vector2(r.end.x,py),color,.8)

func trace(r:Rect2,type:String,amp:float,live:bool,ink:=MINT):
	h.box(r.grow(2.),Color("0c2425"),4)
	grid(r,12,4)
	for i in 13:
		var x:=r.position.x+r.size.x*i/12.
		line(Vector2(x,r.get_center().y-1.7),Vector2(x,r.get_center().y+1.7),Color("49706b"),1.)
	if type in ["axes","events"]:
		_history_trace(r,type=="axes")
		return
	var pts:=PackedVector2Array()
	for i in 113:
		var u:=i/112.
		var t:=u*TAU
		var y:=0.
		if live:
			match type:
				"ac":y=.74*sin(3.*t+time*6.)+.15*sin(6.*t+time*5.)
				"logic":y=.6*signf(sin(t*4.-time*5.))
				"heat":y=-.83+1.6*smoothstep(.0,.95,u)+.025*sin(t*4.+time)
				"trend":y=-.76+1.42*(1.-exp(-6.*u))+.05*sin(t*4.+time*3.)
				"burst":y=-.46+1.21*maxf(0.,sin(t*4.-time*6.))**5.
				"noise":y=.32*sin(t*7.+time*4.)+.22*cos(t*18.+time*3.)+.22*sin(t*15.-time*4.)
				_:y=.52+.015*sin(t*3.+time)
			y=clampf(y*amp,-1.,1.)
		pts.append(Vector2(r.position.x+u*r.size.x,r.get_center().y-y*r.size.y*.45))
	var col:Color=ink if live else STEEL
	_phosphor(pts,col,live)

func _history_trace(r:Rect2,axes:bool):
	for channel in (2 if axes else 1):
		var pts:=PackedVector2Array()
		var col:=MINT if channel==0 else GOLD
		for i in SAMPLE_COUNT:
			var v:Vector2=_returns[(_next_sample+i)%SAMPLE_COUNT]
			var amount:float=v[channel]
			var px:=r.position.x+r.size.x*i/float(SAMPLE_COUNT-1)
			var py:=r.get_center().y-amount*r.size.y*.44
			if not axes and i>0:pts.append(Vector2(px,pts[pts.size()-1].y))
			pts.append(Vector2(px,py))
		_phosphor(pts,col if alive() and progress>0. else STEEL,alive() and progress>0.)

func _phosphor(pts:PackedVector2Array,col:Color,live:bool):
	if live:wave(pts,Color(col,.07),6.5)
	wave(pts,Color(col,.14),3.8)
	wave(pts,col,1.5)
	if live:
		var end:=pts[pts.size()-1]
		dot(end,3.6,Color(col,.23))
		dot(end,1.8,col)

func scope(legend:String,readout:String,graph:="dc",amp:=1.,live:=true):
	Surface.glass(h,SCOPE)
	Surface.led(h,Vector2(35,76),GOLD if live else STEEL,live)
	mono(legend.to_upper(),46,81,14,FOG,193)
	mono(readout,31,112,24,MINT if live else FOG,209)
	trace(Rect2(251,68,217,47),graph,clampf(amp,-1.25,1.25),live)

func cap(id:String,text:String,active:=false,small:=false):
	var r:Rect2=controls[id]
	var down:=pressed==id
	h.box(r,INK if active else STEEL,7)
	var fg:=r
	fg.size.y-=1. if down else 4.
	if down:fg.position.y+=.6
	h.box(fg,GOLD if hit(id) and not down else GREEN if active else MILK,7)
	Surface.edge(h,fg,not active)
	var ink:=PAPER if active and (not hit(id) or down) else INK
	label(text,r.position.x+4.,fg.get_center().y+5.,14 if small else 16,ink,r.size.x-8.,true)
	if h.focus==id:h.outline(r.grow(2),GREEN,8,2)

func knob(at:Vector2,r:float,amount:float,active:bool):
	var theta:=deg_to_rad(135.+amount*270.)
	dot(at+Vector2(2,6),r+3.,Color("132c2d33"))
	dot(at+Vector2(1,4),r+2.,STEEL)
	dot(at,r+2.,INK)
	dot(at,r,Color("456062"))
	for i in 36:
		var d:=Vector2.from_angle(theta+i*TAU/36.)
		line(at+d*(r-6.),at+d*(r-2.),Color("7f9d97"),1.25)
	dot(at,r-7.,NIGHT)
	h.draw_arc(at,r-7.,PI*.93,PI*1.76,40,Color("ffffff61"),1.6,true)
	h.draw_arc(at,r-7.,.04*PI,.82*PI,40,DEEP,1.6,true)
	ring(at,r*.75,Color("64837d44"),1.5)
	if active:ring(at,r+3.,GREEN,2.2)
	line(at+Vector2.from_angle(theta)*r*.5,at+Vector2.from_angle(theta)*(r-3.),GOLD,3.8)
	dot(at,r*.40,DEEP)
	dot(at,r*.37,Color("1d3938"))
	h.draw_arc(at,r*.37,PI,PI*1.8,23,Color("6f968e99"),1.,true)
	var intervals:=10 if mode=="load" else 12
	for i in intervals+1:
		var dir:=Vector2.from_angle(deg_to_rad(135.+270.*i/intervals))
		var major:=i%(5 if mode=="load" else 3)==0
		line(at+dir*(r+8.),at+dir*(r+(15. if major else 11.)),INK if major else STEEL,1.7)
	if amount>.001:h.draw_arc(at,r+6.,deg_to_rad(135.),theta,48,GREEN,3.3,true)

func dial_start(at:Vector2,pt:Vector2,setting:float):
	_dial=setting
	_dial_start=setting
	var v:=pt-at
	_angle=v.angle()
	_radial=v.length()>=13.

func dial_move(at:Vector2,pt:Vector2,span:float,unit:float)->float:
	if _radial:
		var v:=pt-at
		if v.length()>=9.:
			var angle:=v.angle()
			_dial=clampf(_dial+angle_difference(_angle,angle)*span/(PI*1.5),0.,span)
			_angle=angle
	else:
		var d:=pt-first
		_dial=clampf(_dial_start+(d.x if absf(d.x)>absf(d.y) else -d.y)/unit,0.,span)
	return _dial

func wire(start:Vector2,target:Vector2,color:Color,dip:=38.,width:=5.):
	var pts:=PackedVector2Array()
	for i in 25:
		var t:=i/24.
		pts.append(start.lerp(target,t)+Vector2(0,dip*sin(PI*t)))
	var shadow:=PackedVector2Array()
	var light:=PackedVector2Array()
	for p in pts:
		shadow.append(p+Vector2(1.7,1.9))
		light.append(p-Vector2(.65,.45))
	wave(shadow,Color("06161543"),width+2.5)
	wave(pts,Color("061615"),width+1.6)
	wave(pts,color,width)
	wave(light,Color("ffffff45"),1.1)


func add_center(id:String,at:Vector2,w:float,ht:float):
	controls[id]=Rect2(at-Vector2(w,ht)*.5,Vector2(w,ht))

func pick(pt:Vector2)->String:
	for id in controls:
		if controls[id].has_point(pt):return id
	return ""

func check_in(idx:int,sound:="sample"):
	var fresh:bool=(seen&(1<<idx))==0
	seen|=1<<idx
	if fresh and sound:cue(sound)

func caught(i:int)->bool:
	return (seen&(1<<i))!=0

func enough(count:int)->bool:
	return (seen&((1<<count)-1))==((1<<count)-1)

func count_bits(n:int,count:=32)->int:
	var total:=0
	for i in count:
		if n&(1<<i): total+=1
	return total

func alive()->bool:
	return not (suspect and is_zero_approx(float(reading.value)))

func local_fault()->bool:
	# A corrupt signal on the shared circuit must not imitate a mechanical
	# symptom. Only the local item profile changes the physical response.
	return suspect and b.r.casefile.variant==0

func return_level()->float:
	return float(reading.value)*.01

func valid_sample(index:int)->bool:
	if not alive():return false
	if not suspect or local_fault():return true
	return (index*97+int(b.r.casefile.serial)*11)%10 < roundi(return_level()*10.)

func lamp(id:int,at:Vector2):
	dot(at,5.,MINT if caught(id) else STEEL)
	if caught(id):line(at-Vector2(2,0),at+Vector2(2,0),NIGHT,1.8)

