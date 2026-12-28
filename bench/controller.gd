extends "res://bench/geometry.gd"

const HOLES=[Vector2(-5.7,-2.96),Vector2(5.7,-2.96),Vector2(-6.6,3.25),Vector2(6.6,3.25)]
const MODULES=["battery","motor_l","motor_r","board"]
const CONTROLS=["left","right","buttons","dpad","led"]
const SOCKET=Vector3(3.35,1.09,-1.42)
const PLUG=Vector3(3.46,1.12,-.06)
const GUIDE=Vector3(3.32,1.15,.88)
const STRIP=Vector3(0,2,-9.4)

var pad:Node3D
var back:bool
var r:Dictionary
var cozy:bool
var housing:Mesh

func shape() -> Mesh:
	if housing: return housing
	var half=[Vector2(0,-3.64),Vector2(4,-3.95),Vector2(5.35,-4.02),Vector2(6.1,-3.84),
		Vector2(6.9,-3.2),Vector2(7.42,-2),Vector2(8.13,.85),Vector2(8.25,2.55),
		Vector2(8.1,4.03),Vector2(7.68,5.02),Vector2(7.15,5.42),Vector2(6.45,5.4),
		Vector2(5.97,5.05),Vector2(4.49,2.65),Vector2(4.04,2.36),Vector2(0,2.25)]
	var path:=PackedVector2Array(half)
	for i in range(half.size()-2,0,-1): path.append(half[i]*Vector2(-1,1))
	housing=extrude(path,1.55,.39)
	return housing

func build(parent:Node,state:Dictionary,rear:bool,tech:bool,selected:int):
	targets=[]
	models={}
	r=state
	back=rear
	cozy=not tech
	pad=group(parent,Vector3(0,2,.6))
	show_mesh(pad,Vector3(0,-.79,0),shape(),WHITE)
	show_mesh(pad,Vector3.ZERO,shape(),BLACK).scale=Vector3(.998,.11,.998)
	for i in [-1,1]:
		box(pad,Vector3(i*4.92,0,-3.86),Vector3(2.84,1.68,1.2),BLACK,.48)
		box(pad,Vector3(i*4.92,.39,-4.25),Vector3(2.4,1.27,.77),"39383a",.3)
		box(pad,Vector3(i*7.53,-.5,2.6),Vector3(.85,1.1,3.6),BLACK,.4).rotation.y=.15*i
	box(pad,Vector3(0,0,-3.74),Vector3(1.3,.58,.36),SILVER,.1)
	box(pad,Vector3(0,0,-3.91),Vector3(.94,.38,.1),BLACK,.03)
	front()
	if r.stage=="inside":
		var tray=group(parent,Vector3(-18.5,1.81,.8))
		models.rear=tray
		shell(tray,true)
		hit(tray,"cover",Vector3(0,.15,0),Vector3(16,1.82,9))
		inside(parent)
	else:
		shell(pad,false)
		hit(pad,"rear",Vector3(0,.92,0),Vector3(15.6,1.33,7.55))
	for i in 4:
		var point=STRIP+Vector3((i-1.5)*3.45,-1.28,0)
		if not r.turns[i]:
			models["screw"+str(i)]=screw(parent,point,.25)
			hit(parent,"slot"+str(i),point,Vector3(3,1.3,3))
		if selected==i: ring(parent,point,1.15)
		if r.stage!="inside":
			var hole=Vector3(HOLES[i].x,1.6,HOLES[i].y)
			disk(pad,hole,.46,.09,"a49377")
			disk(pad,hole+Vector3.UP*.04,.38,.08,BLACK)
			if r.turns[i]:
				models["screw"+str(i)]=screw(pad,hole+Vector3.UP*(.12 if r.turns[i]==2 else .34),.32 if r.turns[i]==2 else 1.14)
			hit(pad,"screw"+str(i),hole+Vector3.UP*.16,Vector3(1.53,.8,1.53))
			label(pad,hole+Vector3(-signf(hole.x)*.8,.027,0),str(i+1),.32,BLACK)
			if cozy and ((r.stage=="loosen" and r.turns[i]) or (r.stage=="tighten" and r.turns[i]<2)):
				ring(pad,hole+Vector3.UP*.16,.65)
	if not rear: pad.rotation.z=PI

func shell(owner:Node3D,tray:bool):
	if tray:
		show_mesh(owner,Vector3(0,-.9,0),shape(),WHITE).scale.y=.42
		for p in HOLES:
			disk(owner,Vector3(p.x,-.22,p.y),.44,1,WHITE)
			disk(owner,Vector3(p.x,.3,p.y),.21,.05,BLACK)
		for s in [-1,1]:
			for i in 5:
				box(owner,Vector3((6.15+i*.22)*s,-.28,-2+i*1.1),Vector3(1.66,.76,.16),"dfcfae")
		box(owner,Vector3(0,-.47,0),Vector3(4,.25,2),"676253",.22)
		return
	show_mesh(owner,Vector3(0,.83,0),shape(),WHITE)
	for s in [-1,1]:
		var grip=group(owner,Vector3(s*6.8,1.61,1.12))
		grip.rotation.y=s*.14
		box(grip,Vector3.ZERO,Vector3(2.04,.09,3.13),"373d3d",.82)
		for i in 13: box(grip,Vector3(0,.05,(i-6)*.18),Vector3(1.65-abs(i-6)*.065,.02,.035),"525955")
	box(owner,Vector3(0,1.61,-.8),Vector3(6.1,.082,2.82),BLACK,.2)
	label(owner,Vector3(0,1.67,-1.46),"A R C   /   R 1",.52)
	label(owner,Vector3(0,1.67,-.72),"WIRELESS   •   3.7 V   /   DC",.28)
	for i in 42:
		box(owner,Vector3((i-20)*.102,1.67,-.14),Vector3(.022+((7*i)%5)*.012,.01,.38),WHITE)

func screw(parent:Node3D,p:Vector3,angle:float):
	var cap=group(parent,p)
	cap.rotation.y=angle
	disk(cap,Vector3.ZERO,.34,.21,SILVER,.31)
	if parent==pad:
		disk(cap,Vector3.DOWN*.34,.17,.62,"5c5552")
		for i in 4: disk(cap,Vector3.DOWN*(i*.12+.19),.205,.043,SILVER)
	disk(cap,Vector3.UP*.104,.29,.026,"585856")
	for i in 2: box(cap,Vector3.UP*.124,Vector3(.48,.025,.105),"16171b").rotation.y=i*PI/2.
	return cap

func front():
	var f=group(pad)
	f.rotation.z=PI
	hit(f,"front",Vector3(0,.81,0),Vector3(15.6,1.50,7.55))
	box(f,Vector3(0,1.59,-2.09),Vector3(6.21,.25,2.59),"373d3d",.53)
	label(f,Vector3(0,1.73,-2.14),"A  R  C",.5,"cec29a")
	for i in [-1,1]:
		var stick=group(f,Vector3(2.93*i,1.63,1.08))
		disk(stick,Vector3.ZERO,1.34,.22,"aea694")
		disk(stick,Vector3.UP*.08,1.19,.31,BLACK)
		disk(stick,Vector3.UP*.48,.86,.54,"454749",.44)
		disk(stick,Vector3.UP*.87,.93,.39,BLACK,1.)
		ring(stick,Vector3.UP*1.06,.92,"555958")
		var key="left" if i<0 else "right"
		models[key]=stick
		hit(stick,key,Vector3.UP*.52,Vector3(2.4,1.53,2.4))
		mark(stick,key,1.34,1.24)
		box(f,Vector3(i*3.65,1.64,-2.68),Vector3(.55,.3,.91),BLACK,.21)
	var cross=group(f,Vector3(-5.47,1.61,-1.17))
	disk(cross,Vector3.ZERO,1.51,.12,"cfc6ae")
	for i in 2: box(cross,Vector3.UP*.21,Vector3(.88,.43,2.74),BLACK,.2).rotation.y=i*PI/2
	disk(cross,Vector3.UP*.42,.4,.035,"393c3d")
	models.dpad=cross
	hit(cross,"dpad",Vector3.UP*.28,Vector3(3,.65,3))
	mark(cross,"dpad",1.63,.32)
	var keys=group(f,Vector3(5.48,1.61,-1.12))
	for i in 4:
		var p=Vector3(cos(i*PI/2.),0,sin(i*PI/2.))*1.04
		disk(keys,p,.62,.12,"aa9e8f")
		disk(keys,p+Vector3.UP*.27,.56,.44,BLACK,.52)
		label(keys,p+Vector3.UP*.5,["B","A","X","Y"][i],.52,["ff9586","94efcb","90c8ea","ffd36b"][i])
	models.buttons=keys
	hit(keys,"buttons",Vector3.UP*.28,Vector3(3.3,.64,3.3))
	mark(keys,"buttons",1.77,.34)
	var power=group(f,Vector3(0,1.66,.31))
	disk(power,Vector3.ZERO,.8,.19,"aa9e8f")
	disk(power,Vector3.UP*.125,.68,.31,BLACK,.63)
	ring(power,Vector3.UP*.29,.34,MINT if r.tested else WHITE)
	box(power,Vector3(0,.32,-.25),Vector3(.11,.05,.45),WHITE)
	models.power=power
	hit(power,"power",Vector3.UP*.2,Vector3(1.82,.54,1.61))
	if cozy and not r.tested and r.stage in ["diagnose","test"]: ring(power,Vector3.UP*.18,.95)
	var light=group(f,Vector3(0,1.68,1.73))
	box(light,Vector3.ZERO,Vector3(2.1,.14,.49),BLACK,.23)
	box(light,Vector3.UP*.08,Vector3(1.91,.12,.32),MINT if r.tested else "747977",.15)
	hit(light,"led",Vector3.UP*.05,Vector3(2.4,.44,1.08))
	mark(light,"led",1.24,.2)

func mark(parent:Node3D,key:String,radius:float,h:float):
	if r.tested and cozy and key not in r.checks: ring(parent,Vector3.UP*h,radius)

func inside(parent:Node3D):
	for p in HOLES:
		disk(pad,Vector3(p.x,.53,p.y),.42,.98,WHITE)
		disk(pad,Vector3(p.x,1.04,p.y),.31,.06,BRASS)
		disk(pad,Vector3(p.x,1.08,p.y),.19,.04,BLACK)
	for s in [-1,1]:
		for i in 4:
			box(pad,Vector3((6.4+i*.25)*s,.32,-2+i*1.15),Vector3(1.1,.5,.15),WHITE)
		box(pad,Vector3(s*6.74,.27,4.2),Vector3(1.81,.62,1.26),BLACK,.46)
	# This fictional revision seats vibration motors on captive spring contacts.
	for s in [-1,1]:
		for n in 2:
			var p=Vector3(5.68*s,.24+n*.022,1.62+n*.37)
			var lead=Vector3((4.38+n*.36)*s,.43,.88)
			rod(pad,p,lead,.057,RED if n==0 else BLACK)
			disk(pad,p,.16,.29,BRASS)
			disk(pad,lead,.13,.12,BRASS)
	for id in MODULES:
		var parked=id in r.removed
		var local=group(parent if parked else pad)
		models[id]=local
		if parked: local.position=Vector3(-23,.64,-9.7)
		match id:
			"battery":
				local.position+=Vector3(0,1.14,-.18) if not parked else Vector3(11,.52,0)
				box(local,Vector3.ZERO,Vector3(5.53,.95,3.65),BLACK,.29)
				box(local,Vector3.UP*.47,Vector3(5.18,.062,3.25),"2f3336",.13)
				box(local,Vector3(2.63,.33,0),Vector3(.23,.2,2.73),BRASS,.04)
				label(local,Vector3(0,.51,-.78),"Li-ion    /    BATTERY PACK",.29)
				label(local,Vector3(0,.51,-.22),"3.7 V    1 450 mAh    5.37 Wh",.27)
				label(local,Vector3(-1.22,.51,.78),"+    −",.51)
				label(local,Vector3(1,.51,.78),"ARC   01",.28)
				hit(local,id,Vector3.ZERO,Vector3(5.56,1.,3.66))
			"board":
				board(local)
			_:
				var s=-1 if id=="motor_l" else 1
				local.position+=Vector3(5.65*s,.9,1.33) if not parked else Vector3(34+3*s,.53,0)
				local.rotation.y=s*.43 if not parked else 0.
				rod(local,Vector3(0,0,-1.23),Vector3(0,0,1.23),.89,SILVER)
				rod(local,Vector3(0,0,-.29),Vector3(0,0,.29),.91,BLACK)
				rod(local,Vector3(0,0,-1.75),Vector3(0,0,-1.23),.13,SILVER)
				rod(local,Vector3(.22,0,-1.96),Vector3(.22,0,-1.55),.56,"909392")
				rod(local,Vector3(0,0,1.22),Vector3(0,0,1.4),.67,BLACK)
				hit(local,id,Vector3(0,0,-.24),Vector3(1.79,1.79,3.34))
	if "battery" not in r.removed: wiring()
	hit(pad,"frame",Vector3(0,-.08,0),Vector3(15,.3,7))

func board(local:Node3D):
	box(local,Vector3(0,.46,-.91),Vector3(10.85,.27,4.58),BOARD,.5)
	hit(local,"board",Vector3(0,.55,-.91),Vector3(10.85,.48,4.59))
	for s in [-1,1]:
		for i in 4:
			var x=(3.2+i*.14)*s
			var path=[Vector3(1.52*s,.6,-2.37+i*.13),Vector3(x-.64*s,.6,-2.37+i*.13),Vector3(x,.6,-1.73+i*.13),Vector3(x,.6,.42+i*.13),Vector3(x+.32*s,.6,.74+i*.13),Vector3(4.5*s,.6,.74+i*.13)]
			for j in path.size()-1: rod(local,path[j],path[j+1],.013,"8c9650")
		for i in 3:
			var p=Vector3((4.92-i*.57)*s,.595,-2.8+i*1.45)
			disk(local,p,.156,.036,BRASS)
			disk(local,p+Vector3.UP*.019,.089,.024,BLACK)
		chip(local,Vector3(4.45*s,.61,-1.35),5)
		chip(local,Vector3(3.42*s,.61,-2.61),7)
		for i in 8:
			var p=Vector3((3.9+i%4*.33)*s,.64,-2.84+floor(i/4.)*.39)
			cap(local,p,i%3!=0)
		for i in 6:
			cap(local,Vector3((4.01+i*.23)*s,.65,-.46),i%2==0)
	for i in 13:
		box(local,Vector3((i-6)*.27,.62,-2.79),Vector3(.16,.06,.66),BRASS,.015)
	for i in 8:
		cap(local,Vector3(-3.35,.62,-1.85+i*.39),i%3!=1)
	label(local,Vector3(-4,.612,-.03),"ARC-R1",.175)
	label(local,Vector3(3.33,.612,-2.08),"BAT    +    −",.13)
	for s in [-1,1]:
		for n in 5:
			var xy=Vector3((2.32+s*.3)*s+.15*n,.605,-2.94)
			disk(local,xy,.049,.014,BRASS)
			disk(local,xy+Vector3.UP*.009,.023,.015,BLACK)
		for i in 2:
			var p=Vector3((3.99+i*.59)*s,.61,-.056)
			disk(local,p,.112,.055,BRASS)
			disk(local,p+Vector3.UP*.03,.065,.014,SILVER)
	var socket=group(local,SOCKET)
	box(socket,Vector3(0,-.38,0),Vector3(1.03,.21,.71),"c3af8d",.09)
	box(socket,Vector3(0,-.02,-.27),Vector3(1.03,.58,.19),"deccab",.05)
	for s in [-1,1]:
		box(socket,Vector3(.46*s,-.02,0),Vector3(.15,.6,.72),WHITE,.046)
		box(socket,Vector3(.55*s,-.33,0),Vector3(.19,.23,.5),SILVER,.06)
		box(socket,Vector3(.18*s,-.06,.025),Vector3(.079,.1,.47),BRASS,.025)
		box(socket,Vector3(.29*s,.21,-.12),Vector3(.42,.15,.34),WHITE,.032)
	hit(socket,"socket",Vector3(0,-.051,.06),Vector3(1.23,.74,.95))
	if cozy and not r.connected and r.removed.is_empty(): ring(socket,Vector3.UP*.34,.68)

func cap(local:Node3D,p:Vector3,tan:bool):
	box(local,p,Vector3(.16,.093,.298),SILVER,.027)
	box(local,p+Vector3.UP*.039,Vector3(.162,.088,.195),"bc884e" if tan else BLACK,.027)

func chip(local:Node3D,p:Vector3,n:int):
	box(local,p+Vector3.UP*.13,Vector3(.61,.27,.18*n),BLACK,.054)
	for s in [-1,1]:
		for i in n: box(local,p+Vector3(s*.38,.069,(i-(n-1)*.5)*.177),Vector3(.25,.148,.079),SILVER,.027)
	disk(local,p+Vector3(-.17,.275,-.18*n*.5+.125),.057,.02,"555555")

func wiring():
	var connected:bool=r.connected
	var pos:=SOCKET+Vector3(0,0,.29) if connected else PLUG
	var plug=group(pad,pos)
	models.plug=plug
	models.leads=[]
	if not connected: plug.rotation.y=-.12
	box(plug,Vector3.ZERO,Vector3(.74,.46,.65),WHITE,.061)
	box(plug,Vector3(0,.252,-.045),Vector3(.14,.13,.49),"dcc7a6",.035)
	for s in [-1,1]:
		box(plug,Vector3(.205*s,.235,-.106),Vector3(.11,.012,.16),"af936b",.012)
	box(plug,Vector3(0,.055,.268),Vector3(.78,.53,.13),WHITE,.035)
	hit(plug,"plug",Vector3.ZERO,Vector3(.91,.68,.83))
	for s in [-1,1]:
		var a=Vector3(.167*s,0,.34)
		box(plug,a,Vector3(.21,.21,.03),BLACK,.028)
		var color=RED if s<0 else "171b1f"
		var path=[plug.transform*a, Vector3(pos.x+a.x,1.07,pos.z+.53),
			Vector3(3.35+s*.14,1.025,.72),Vector3(3.31+s*.14,1.055,.98),
			Vector3(3.12+s*.09,1.095,1.169+s*.11),Vector3(2.62,1.12,1.169+s*.11)]
		if connected and not r.routed:
			path[2]=Vector3(3.8+s*.12,1.69,.52)
			path[3]=Vector3(3.64+s*.12,1.83,1.26)
		for i in path.size()-1:
			var pre=path[maxi(i-1,0)]
			var post=path[mini(i+2,path.size()-1)]
			var divisions=1 if i==0 else 4
			for n in divisions:
				var p=path[i].cubic_interpolate(path[i+1],pre,post,n/float(divisions))
				var q=path[i].cubic_interpolate(path[i+1],pre,post,(n+1)/float(divisions))
				var tangent=(q-p).normalized()*.012
				var segment=rod(pad,p-tangent,q+tangent,.072,color)
				if i==0: models.leads.append([segment,a,path[1]])
				hit(segment,"lead",Vector3.ZERO,Vector3(.19,p.distance_to(q),.19))
	for i in [-1,1]:
		box(pad,GUIDE+Vector3(.32*i,-.17,0),Vector3(.12,.71,.17),WHITE,.032)
	box(pad,GUIDE+Vector3(0,.2,0),Vector3(.74,.13,.17),WHITE,.039)
	hit(pad,"lead",GUIDE,Vector3(1.1,.91,.83))
	if cozy:
		if r.removed.is_empty() and not connected: ring(plug,Vector3.UP*.44,.56)
		elif connected and not r.routed: ring(pad,GUIDE+Vector3.UP*.39,.53)

func move_plug(point:Vector3):
	# The lead remains anchored to the loose loop. Clamp preview to its reach.
	var plug=models.plug
	plug.position=PLUG+(point-PLUG).limit_length(1.62)
	for lead in models.leads:
		var start=plug.transform*lead[1]
		var axis=lead[2]-start
		var part=lead[0]
		part.position=(start+lead[2])*.5
		part.quaternion=Quaternion(Vector3.UP,axis.normalized())
		part.scale.y=maxf(.01,axis.length()/part.mesh.height)


# Tweens never own state. Rebuilding a model cancels its transient press animation.
func respond(id:String,powered:bool):
	if not models.has(id): return
	var part:Node3D=models[id]
	var tween:=part.create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	if id.begins_with("screw"):
		var parked=not r.turns[int(id.right(1))]
		var loosening=r.stage=="loosen"
		var duration=.106 if powered else .18
		var final_angle=part.rotation.y
		var height=part.position.y
		var rise=1.05 if parked else (-.21 if loosening else .39)
		tween.tween_property(part,"rotation:y",final_angle,duration).from(final_angle+(-3.7 if loosening else 3.7))
		tween.parallel().tween_property(part,"position:y",height,duration).from(height+rise)
	elif id in ["left","right"]:
		tween.tween_property(part,"rotation:z",.27,.11)
		tween.tween_property(part,"rotation:z",0.,.13)
	elif id in ["power","dpad","buttons"]:
		var height=part.position.y
		tween.tween_property(part,"position:y",height-.12,.053)
		tween.tween_property(part,"position:y",height,.08)
	elif id in MODULES or id=="rear":
		tween.tween_property(part,"position:y",part.position.y,.17).from(part.position.y+.68)
	else:
		tween.kill()
