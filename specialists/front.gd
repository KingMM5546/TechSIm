extends "res://specialists/fabrication.gd"
## One physical input and a mechanical or luminous response per instrument.
## The stage only animates the values reported by the command layer.
const K=preload("res://specialists/instruments.gd")
const FACE:=1.06
const START:=.5
var id:=""
var hub:Node3D
var deck:Node3D
var rig:={}
var pivot:=Vector3.ZERO
var gates:Array[Vector3]=[]
var grade:=0.
var radius:=.89
var motion:="tap"
var index:=-1
var selected:=-1
var sweep:=0.
var demand:=START
var observed:=0.
var watched:=0.
var last:=0.
var impulse:=0.
var time:=0.
var spin:=0.
var key_light:Label3D
var meter:Label3D
var pulse:=false
var under:=0.
var change:=0.
var original_color:=FIX
var shape:=Vector2(19.,12.)
var lip:=METAL
var active:=false
var phase:=0.
var dial:=0.
var reduced:=false
var tracking:=false
var pointer_position:=Vector3.ZERO

func build(parent:Node3D,kind:String,mono:Font,copy:Font):
	id=kind
	tiny=mono
	printed=copy
	pearl=K.tier(id)==4
	hub=arm(parent,"LiveControls")
	deck=arm(hub,"Face",Vector3.UP*FACE)
	_fabricate()
	assert(gates.size()==3)
	assert(_batches.is_empty())
	pose(0.,true)

func _fabricate():
	pass

func _response(_dt:float):
	pass

func keep(key:String,at:=Vector3.ZERO,parent:Node3D=null)->MeshInstance3D:
	var n:=bake(parent if parent else deck,key,at)
	rig[key]=n
	return n

func branch(key:String,at:=Vector3.ZERO,parent:Node3D=null)->Node3D:
	var n:=arm(parent if parent else deck,key,at)
	rig[key]=n
	return n

func box(w:float,d:float,r:float,band_col:String,panel:String,upper:String,frame_col:=STEEL):
	shape=Vector2(w,d)
	original_color=band_col
	slab(0,0,w-.59,d-.59,GUN,-1.04,.21,r-.21,METAL)
	slab(0,0,w-.18,d-.18,band_col,-.874,.53,r-.08,RESIN)
	slab(0,0,w,d,BLACK,-.394,.183,r,SOFT)
	slab(0,0,w-.076,d-.076,band_col,-.25,.93,r-.03,RESIN)
	slab(0,0,w-.31,d-.31,frame_col,.61,.192,r-.143,METAL)
	slab(0,0,w-.49,d-.49,upper,.755,.21,r-.187,RESIN)
	slab(0,0,w-.74,d-.74,BLACK,.94,.08,r-.309,SOFT)
	slab(0,0,w-.845,d-.845,panel,1.,.06,r-.351,METAL)
	for side in [-1,1]:
		for edge in [-1,1]:
			pin((w*.5-.82)*side,(d*.5-.82)*edge,FACE,.135,edge*.54,frame_col)
		var x:float=w*.5*side
		for h in [-1.,1.]:
			slab(x-.23*side,h*(d*.5-2.),.62,1.95,BLACK,-.94,1.872,.23,SOFT)
			slab(x-.183*side,h*(d*.5-2.),.57,.53,band_col,.91,.08,.11,RESIN)
	bake(hub,"Housing")

func round_case(r:float,ring:String,panel:String,lid:String,outer:=METAL):
	shape=Vector2(r*2.,r*2.)
	original_color=ring
	disk(0,0,r-.39,BLACK,-1.04,.38,SOFT,80,r-.11)
	disk(0,0,r-.08,ring,-.71,.51,outer,80,r)
	disk(0,0,r-.017,GUN,-.248,.19,METAL,80)
	disk(0,0,r,ring,-.11,.57,outer,80,r-.074)
	disk(0,0,r-.081,lid,.435,.39,outer,80,r-.31)
	disk(0,0,r-.349,BLACK,.793,.12,SOFT,80)
	disk(0,0,r-.473,panel,.893,.167,METAL,80)
	band(0,0,r-.292,.21,ring,.857,.29,outer,80)
	for i in 48:
		var theta:=TAU*i/48.
		radial(0,0,FACE+.082,r-.47,r-.306,theta,.027,BRASS if i%4==0 else DULL,METAL,.019)
	bake(hub,"Housing")

func register_wheel(c:Vector3,r:float,max_angle:float):
	motion="turn"
	pivot=c
	radius=r
	grade=max_angle
	for slot in 3:
		gates.append(c+polar((slot-1)*grade,r*.985))
	dial=START

func register_bar(a:Vector3,b:Vector3,grip:=.88,kind:="slide"):
	motion=kind
	radius=grip
	pivot=a
	dial=START
	for i in 3:gates.append(a.lerp(b,i*.5))

func register_keys(keys:Array[Vector3],size:=.95):
	motion="tap"
	gates=keys
	radius=size
	dial=START

func bearing(at:float)->float:
	return (at-1.)*grade

func spot(at:float)->Vector3:
	if motion=="turn":return pivot+polar(bearing(at),radius*.78)
	if motion=="tap":return gates[clampi(roundi(at),0,2)]
	if at<=1.:return gates[0].lerp(gates[1],at)
	return gates[1].lerp(gates[2],at-1.)

func knob()->Vector3:
	return spot(dial)

func in_world(p:Vector3)->Vector3:
	return deck.to_global(p)

func control_center(at:float)->Vector3:
	return deck.to_global(spot(at))

func display(at:Vector3,w:float,h:float,ink:=AQUA,stamp:=false)->Label3D:
	slab(at.x,at.z,w,h,GUN,at.y,.14,.14,METAL)
	slab(at.x,at.z,w-.15,h-.15,VOID,at.y+.127,.055,.107,GLASS)
	slab(at.x,at.z,w-.21,h-.21,DEEP,at.y+.181,.025,.076,INK)
	var text:=text3(deck,at+Vector3(0,.228,0),"—",h*.48,ink,true)
	if stamp:key_light=text
	else:meter=text
	return text

func analog(at:Vector3,r:float,caption:String,max_value:int,ring:=STEEL,face:=CREAM):
	instrument(at.x,at.z,at.y,r,ring,face)
	mark(at.x,at.z+r*.556,at.y+.395,caption,r*.151,GUN)
	for i in 5:
		var dir:=ray(-2.25+i*1.125,r*.46)
		mark(at.x+dir.x,at.z+dir.y,at.y+.396,str(roundi(max_value*i/4.)),r*.127,GUN)
	bake(deck,"FaceScale")
	slab(0,-r*.252,r*.055,r*.987,"be4325",0.,.051,r*.026,METAL)
	disk(0,0,r*.172,BRASS,.022,.079,METAL)
	disk(0,0,r*.136,BLACK,.097,.031,RESIN)
	keep("Needle",at+Vector3.UP*.433)
	under=max_value

func switch_knob(at:Vector3,r:float,accent:String,max_angle:=1.15):
	disk(at.x,at.z,r+.151,GUN,at.y,.096,METAL,48)
	band(at.x,at.z,r+.155,.068,accent,at.y+.089,.09,METAL,48)
	ruler(at.x,at.z,at.y+.01,r+.215,-max_angle,max_angle,20,10,PALE,.31)
	arc(at.x,at.z,at.y+.01,r+.177,-max_angle,max_angle,.022,PALE)
	for i in 3:
		var pt:=ray((i-1)*max_angle,r+.823)
		mark(at.x+pt.x,at.z+pt.y,at.y+.024,str(K.input(id,i)),.322,PALE)
	bake(deck,"Detents")
	knurl(0,0,0,r,.58,BLACK,GUN,METAL,36)
	radial(0,0,.618,r*.35,r*.89,0.,.083,accent,LAMP)
	keep("Wheel",at+Vector3.UP*.118)
	register_wheel(at+Vector3.UP*.733,r,max_angle)

func track(a:Vector3,b:Vector3,width:float,color:String,front:=true,copy:=true):
	var centre:=(a+b)*.5
	var length:=a.distance_to(b)
	var vertical:=absf(a.z-b.z)>absf(a.x-b.x)
	var turn:float=-PI*.5 if vertical else 0.
	push(centre.x,centre.z,centre.y,turn)
	slab(0,0,length+.71,width*.96,GUN,0,.118,width*.21,METAL)
	slab(0,0,length+.49,width*.66,BLACK,.111,.05,width*.15,SOFT)
	slab(0,0,length+.24,.225,DULL,.158,.074,.09,METAL)
	pop()
	for i in 3:
		var side:=1. if front else -1.
		var p:=a.lerp(b,i*.5)
		if vertical:
			line(p.x+side*width*.52,p.z,p.x+side*(width*.52+.24),p.z,.059,PALE,p.y+.017)
			if copy:mark(p.x+side*(width*.52+.62),p.z,p.y+.03,str(K.input(id,i)),.325,PALE)
		else:
			line(p.x,p.z+side*width*.52,p.x,p.z+side*(width*.52+.24),.059,PALE,p.y+.017)
			if copy:mark(p.x,p.z+side*(width*.52+.54),p.y+.03,str(K.input(id,i)),.325,PALE)
	bake(deck,"Track")
	var w:=width*.94 if vertical else .68
	var depth:=.68 if vertical else width*.94
	slab(0,0,w+.12,depth+.12,BLACK,0,.28,.13,SOFT)
	slab(0,0,w,depth,color,.26,.137,.096,RESIN)
	slab(0,0,w*.75 if vertical else .09,.09 if vertical else depth*.75,PALE,.392,.026,.028,INK)
	keep("Lever")
	register_bar(a+Vector3.UP*.629,b+Vector3.UP*.629,width*.68)

func show_trial(slot:int,value:int):
	tracking=false
	selected=slot
	index=slot
	observed=value
	demand=slot
	pulse=true
	impulse=0.
	active=false

func neutral():
	selected=-1
	index=-1
	observed=0.
	demand=START
	active=false

func hold(mark:float):
	active=true
	pulse=false
	index=clampi(roundi(mark),0,2)
	demand=mark

	
func cancel():
	tracking=false
	demand=selected if selected!=-1 else START
	index=selected
	active=false

func pose(dt:float,snap:=false):
	time+=dt
	var immediate:bool=snap or reduced
	var follow:=1. if immediate else 1.-exp(-dt*14.)
	var follow_output:=1. if immediate else 1.-exp(-dt*8.)
	dial=demand if active else lerpf(dial,demand,follow)
	watched=lerpf(watched,observed,follow_output)
	if absf(watched-observed)<.05 or not pulse:watched=observed
	if pulse:
		impulse=minf(1.,impulse+dt*2.8)
		if impulse>=1.:pulse=false
	if motion=="turn" and rig.has("Wheel"):rig.Wheel.rotation.y=-bearing(dial)
	if motion=="slide" and rig.has("Lever"):rig.Lever.position=spot(dial)-Vector3.UP*.406
	if rig.has("Needle"):rig.Needle.rotation.y=2.25-clampf(watched/under,0.,1.)*4.5
	if meter:
		var content:="—" if selected==-1 else "%d %s"%[roundi(observed),K.display_unit(id,roundi(observed))]
		if id=="iris" and selected!=-1:content=str(roundi(observed))
		if content!=meter.text:meter.text=content
	if key_light:
		var content:="—" if index==-1 else K.mark(id,index)
		if content!=key_light.text:key_light.text=content
	_response(dt)

