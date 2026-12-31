extends RefCounted
## The device stays on the mat throughout. The keyed adapter on its edge
## terminates an insulated test link, never a hole through the enclosure.
const Hub=preload("res://bench/live/hub.gd")
const Pixels=preload("res://bench/live/pixels.gd")
const Viewer=preload("res://bench/live/viewer.gd")
const JACK=Vector3(-7.486,-.57,-4.06)
const JOBS=["supply","path","visual","load"]
var d
var g
var h:Hub
var m
var lcd:Pixels
var plate:Node3D
var dial:Node3D
var viewer:Viewer
var heads:={}
var cables:={}
var last_pos:={}
var parks:={}
var pads:={}
var plug:Node3D
var status:MeshInstance3D
var _unit:=1.
var _apply:Label3D
var _tone:=""
var _bulb:MeshInstance3D
var _tag:Label3D

func setup(deck):
	d=deck
	g=d.geo
	m=d.m
	h=Hub.new(d)
	if m.mode=="visual":
		viewer=Viewer.new()
		viewer.setup(d,h)
		return
	d.pitch=76. if d.kind!="pc" else 78.
	var e:Vector2=d.ext
	_unit=clampf(maxf(e.x/18.,e.y/14.5),.885,1.298)
	if d.kind in ["pad","mouse","phone","reader","arcade","camera"]:_unit=.765
	var base:Node3D=g.group(d.root,Vector3(e.x+5.14+7.52*_unit,.051,-.896))
	base.scale=Vector3.ONE*_unit
	plate=h.body(base,Vector3.ZERO,Vector2(15.042,22.334),h.PAINT)
	var jack_y:=maxf(.54,d.face.position.y*.54)
	if d.kind=="pad":jack_y=2.08
	var plug_x:float=e.x-(1.071 if d.kind=="pad" else .563)
	h.link(d.root,Vector3(plug_x,jack_y,-1.617 if d.kind=="pad" else -3.188),plate,JACK)
	h.lamp(plate,"on",Vector3(-5.941,.066,-10.391))
	h.legend(plate,Vector3(.007,.026,-10.376),"WORKS     /     L V  -  5",.413,h.RUBBER,true)
	var at:=Vector3(0.,.234,-7.716)
	var size:=Vector2(12.673,3.735)
	h.bezel(plate,at,size)
	lcd=Pixels.new()
	lcd.attach(d,"Reading",at,size,Vector2i(584,172),_display,plate)
	if m.mode=="load":_load_head()
	else:_meter()

func cleanup():
	if viewer:viewer.cleanup()
	if is_instance_valid(lcd):lcd.paint=Callable()
	viewer=null
	d=null
	m=null
	h=null

func _meter():
	h.trim.meter_plate(plate)
	var lockout:bool=m.mode=="path"
	h.key(plate,"isolator",Vector3(-3.136,.026,-3.861),Vector2(5.272,1.934),"ISOLATE","Disconnect the supply",h.MINT if lockout else h.PLASTIC,h.RUBBER if lockout else h.PRINT,.649)
	h.key(plate,"feed",Vector3(3.136,.026,-3.861),Vector2(5.272,1.934),"5 V LOCK" if lockout else "5 V ON","Power locked in resistance mode" if lockout else "Enable the protected feed",h.PLASTIC if lockout else h.AMBER,"b8c8bf" if lockout else h.RUBBER,.68)
	for i in 3:
		var id:String=m.TEST_POINTS[i]
		var x:float=(i-1)*4.733
		var pos:=Vector3(x,.219,.304)
		pads[id]=pos
		var names:=["COM","IN","OUT"]
		h.legend(plate,pos+Vector3(0.,-.187,-1.836),names[i],.697,h.RUBBER)
		d.area(id,pos+Vector3.UP*.174,Vector2.ONE*2.891,2,plate)
		var info:=["COM   ·   common reference","IN   ·   source side","OUT   ·   device side"]
		d.tip(id,info[i])
	for i in 2:
		var id:="black" if i==0 else "red"
		var direction:=-1. if i==0 else 1.
		var center:=Vector3(4.161*direction,.533,3.165)
		parks[id]=center
		var handle:Node3D=g.group(plate,center)
		heads[id]=handle
		h.trim.probe(handle,i==1)
		var mark:=Vector3(0.,.694,2.02)
		h.legend(handle,mark,"–" if i==0 else "+",.547,h.PRINT)
		d.area(id,center+Vector3(0.,.463,2.476),Vector2(2.076,4.038),1,plate)
		d.tip(id,"Black probe   ·   drag to a pad" if i==0 else "Red probe   ·   drag to a pad")
		var base:=Vector3(1.464*direction,.212,8.343)
		d.include(base+Vector3.BACK*2.74,Vector2(7.435,1.318),plate)
	h.legend(plate,Vector3(0.,.019,3.182),"TEST   /   LV",.382,h.RUBBER,true)
	h.legend(plate,Vector3(0.,.019,4.261),"5 V   MAX",.51,h.RUBBER,true)
	_tag=h.legend(plate,Vector3(0.,.021,5.678),"",.643,"98422d",true)

func _probe_pose(id:String):
	var handle:Node3D=heads[id]
	var point:Vector3=parks[id]
	if m.picked==id:
		point=d.surface_point(plate,.721)
		point=point.clamp(Vector3(-8.1,.72,-1.887),Vector3(8.1,.72,5.865))
	elif m.plugs[id]:
		point=pads[m.plugs[id]]+Vector3.UP*.213
	if id in last_pos and point.is_equal_approx(last_pos[id]):return
	handle.position=point
	last_pos[id]=point
	if m.picked!=id:d.areas[id][1]=point+Vector3(0.,.456,2.485)
	var dir:=-1. if id=="black" else 1.
	var cable_color:String=h.RUBBER if id=="black" else "ac3728"
	var a:=point+Vector3(0.,.523,4.5)
	var b:=Vector3(1.464*dir,.897,8.343)
	var bend:=maxf(a.z+.92,10.15)
	var mid:=Vector3(a.x*.871+dir*1.144,.813,bend+.336)
	var curve:=[a,a+Vector3(.075*dir,.138,.914),mid,b+Vector3(.14*dir,.79,1.642),b+Vector3(0.,.671,.456),b]
	if id in cables:cables[id].free()
	cables[id]=g.flex(plate,curve,.153,cable_color,6)

func _load_head():
	var center:=Vector3(0.,.257,.467)
	h.trim.scale_marks(g.group(plate,center))
	g.disk(plate,center,4.645,.332,h.RUBBER)
	g.disk(plate,center+Vector3.UP*.234,4.361,.189,h.PLASTIC)
	g.disk(plate,center+Vector3.UP*.336,3.149,.171,h.RUBBER)
	for i in 11:
		var angle:=-PI*1.25+PI*1.5*i/10.
		var radial:=Vector3(cos(angle),0.,sin(angle))
		var tint:String=h.AMBER if i==m.watts else h.PRINT
		g.box(plate,center+radial*3.116+Vector3.UP*.483,Vector3(.361,.069,.096),tint).rotation.y=-angle
		h.legend(plate,center+radial*3.79+Vector3.UP*.439,str(i),.652,tint,true)
	dial=g.group(plate,center+Vector3.UP*.446)
	h.trim.load_knob(dial)
	h.legend(plate,center+Vector3(0.,.484,3.688),"W",.774,h.PRINT)
	d.area("dial",center+Vector3.UP*1.12,Vector2.ONE*5.814,1,plate)
	d.tip("dial","Turn the dial or scroll   ·   0–10 W")
	for i in 2:
		var id:="minus" if i==0 else "plus"
		h.key(plate,id,Vector3(-5.52+11.04*i,.037,4.319),Vector2(2.21,2.14),"−" if i==0 else "+","Decrease 1 W" if i==0 else "Increase 1 W",h.PLASTIC,h.PRINT,.992)
	h.legend(plate,Vector3(0.,.036,5.984),"SERVICE LIMIT    %d W"%m.watts,.583,h.RUBBER,true)
	h.key(plate,"apply",Vector3(0.,.038,8.367),Vector2(9.476,2.35),"APPLY","Apply the test load",h.AMBER,h.RUBBER,.816)
	_apply=h.glyphs.back()
	h.lamp(plate,"running",Vector3(-5.817,.043,8.367),.29)
	h.lamp(plate,"tripped",Vector3(5.817,.043,8.367),.29)
	_bulb=g.disk(d.root,Vector3(d.ext.x+.811,maxf(.54,d.face.position.y*.54)+.422,-3.188),.188,.054,"42534c")

func _display(s):
	var captured:bool=m.complete
	var main:String=m._grade
	var subtitle:String="ISOLATED" if m._feed=="isolator" else "5 V FEED" if m._feed=="feed" else "STANDBY"
	var unit:="DC V" if m.mode=="supply" else "OHMS"
	if m.mode=="load":
		main=m.number(m._simulated,m.reading.unit) if m._load_progress>0. else "Limit open" if m.tripped else "%d W"%m.setting
		unit="RETURN" if m._load_progress>0. else "SET"
		subtitle="RATED  %d W"%m.watts
	var accent:Color=s.WARN if m.suspect else s.GOOD
	if captured:
		subtitle=m.verdict().to_upper()
		if m.mode=="path":subtitle="ISO  ·  "+subtitle
	if m.mode=="supply" and (m.plugs.red or m.plugs.black):unit=m.probe_pair()
	s.text(subtitle,23.,46.,36,accent if captured else s.MUTED)
	s.text(unit,568.-20.5*unit.length(),46.,33,s.TRACE)
	# With red back on IN, the number is the good source. Only OUT is low.
	var source:bool=m.mode=="supply" and m.plugs.red=="input"
	var ink:Color=s.WARN if m.tripped else accent if captured and not source else s.LIT
	s.text(main,21.,133.,78,ink)
	if m.mode=="load":s.bar(Vector2(16.,153.),Vector2(553.,6.),m.progress)

func update(delta:float):
	if viewer:
		viewer.update(delta)
		return
	h.update()
	h.glow("on",m._feed=="feed" or m.mode=="load")
	if m.mode=="load":
		dial.rotation.y=PI*1.25-PI*1.5*m.setting/10.
		h.glow("running",m._load_progress>0.)
		h.glow("tripped",m.tripped,h.ORANGE)
		_apply.text="RESET" if m.tripped else "APPLY"
		_bulb.material_override=g.mat(h.MINT if m.has_load() else "42534c")
	else:
		for id in ["black","red"]:_probe_pose(id)
		_tag.text="OFF" if not m._feed else "ISO" if m._feed=="isolator" else "DC"
		h.press("feed",m.mode!="path" and (m._feed=="feed" or m.pressed=="feed"))
		h.press("isolator",m._feed=="isolator" or m.pressed=="isolator")
	lcd.queue_redraw()
