extends "res://bench/geometry.gd"
const Fasteners=preload("res://bench/fasteners.gd")
const FastenerMesh=preload("res://bench/fastener_mesh.gd")

const HOLES=[Vector2(-5.7,-2.96),Vector2(5.7,-2.96),Vector2(-6.6,3.25),Vector2(6.6,3.25)]
const MODULES=["battery","motor_l","motor_r","board"]
const CONTROLS=["left","right","buttons","dpad","led"]
const SOCKET=Vector3(2.524,.991,-1.151)
const PLUG=Vector3(2.641,1.011,.023)
const GUIDE=Vector3(2.57,1.081,.847)
const BATTERY=Vector3(-.582,1.252,-.283)
const STRIP=Vector3(0,.82,-9.4)
const FRAME=preload("res://assets/device/body.glb")
const MODULE=preload("res://assets/device/power.glb")
var pad:Node3D
var back:bool
var r:Dictionary
var cozy:bool
var leads:Node3D

func _init():
	register_parts(FRAME)
	register_parts(MODULE)

func build(parent:Node,state:Dictionary,rear:bool,tech:bool,selected:int):
	targets=[]
	models={}
	r=state
	back=rear
	cozy=not tech
	pad=group(parent,Vector3(0,2,.6))
	pad.name="ARC_R1"
	front()
	# The physical controls face the mat. The tester owns all input checks.
	targets.clear()
	if r.stage=="inside":
		var tray=group(parent,Vector3(-18.5,2.47,.8))
		models.rear=tray
		part(tray,"Rear").rotation.z=PI
		hit(tray,"cover",Vector3(0,-.75,0),Vector3(16.4,1.86,9.27))
		inside(parent)
	else:
		models.cover=part(pad,"Rear")
		hit(pad,"rear",Vector3(0,.924,0),Vector3(15.6,1.867,7.55))
	for i in 4:
		var point=STRIP+Vector3((i-1.5)*3.45,0,0)
		if Fasteners.loose(r,i):
			if i!=selected:
				var parked=group(parent,point+Vector3(.07,0,-.34))
				FastenerMesh.part(self,parked,i).rotation=Vector3(-1.433,0,.31)
				parked.rotation.y=(i-1.5)*.135
				models["screw"+str(i)]=parked
			hit(parent,"slot"+str(i),point,Vector3(3,.94,3))
		if selected==i: ring(parent,point,.89)
		if r.stage=="tighten":
			var stamp:=label(parent,point+Vector3(-.63,.091,.947),Fasteners.code(r,i),.467,"133633")
			stamp.shaded=false
			stamp.outline_size=4
			stamp.outline_modulate=Color("fff7e6")
		if r.stage!="inside":
			var hole=Vector3(HOLES[i].x,1.892,HOLES[i].y)
			if r.turns[i]:
				var fastener=FastenerMesh.part(self,pad,i,hole+Vector3.UP*(-.087 if r.turns[i]==2 else .367))
				fastener.rotation.y=.34*(i+1) if r.turns[i]==2 else 1.09+i
				models["screw"+str(i)]=fastener
			hit(pad,"screw"+str(i),hole+Vector3.UP*.16,Vector3(1.39,.801,1.39))
			if r.stage=="tighten" or (r.stage=="loosen" and r.turns.count(0)<4):
				var code:=label(pad,hole+Vector3(-signf(hole.x)*1.32,.106,0),Fasteners.code(r,i),.374,BLACK)
				code.shaded=false
				code.outline_size=3
				code.outline_modulate=Color("fff7e6")
			if (cozy and ((r.stage=="loosen" and r.turns[i]) or (r.stage=="tighten" and r.turns[i]<2))) or (Fasteners.matches(r,selected,i) and not r.turns[i]):
				ring(pad,hole+Vector3.UP*.032,.498)
	if not rear: pad.rotation.z=PI

func front():
	var f=group(pad)
	f.rotation.z=PI
	part(f,"Front")
	hit(f,"front",Vector3(0,.81,0),Vector3(15.6,1.58,7.55))
	for side in [-1,1]:
		var stick=part(f,"Stick",Vector3(2.72*side,1.62,.84))
		var key="left" if side<0 else "right"
		models[key]=stick
		hit(stick,key,Vector3.UP*.679,Vector3(2.4,1.313,2.4))
		mark(stick,key,1.302,.287)
	var cross=part(f,"DPad",Vector3(-5.38,1.62,-1.17))
	models.dpad=cross
	hit(cross,"dpad",Vector3.UP*.263,Vector3(2.93,.568,2.93))
	mark(cross,"dpad",1.573,.16)
	var keys=part(f,"Keys",Vector3(5.36,1.62,-1.23))
	models.buttons=keys
	hit(keys,"buttons",Vector3.UP*.28,Vector3(3.27,.639,3.27))
	mark(keys,"buttons",1.727,.22)
	var power=part(f,"Power",Vector3(0,1.62,.426))
	models.power=power
	hit(power,"power",Vector3.UP*.2,Vector3(1.711,.558,1.35))

	var light=group(f,Vector3(0,1.694,1.54))
	if r.tested: box(light,Vector3.ZERO,Vector3(1.036,.062,.158),MINT,.065)
	hit(light,"led",Vector3.UP*.05,Vector3(1.96,.443,.837))
	mark(light,"led",.706,.121)

func mark(parent:Node3D,key:String,radius:float,h:float):
	if not back and r.tested and cozy and key not in r.checks: ring(parent,Vector3.UP*h,radius)

func inside(parent:Node3D):
	var stowed:bool="board" in r.removed
	var board=part(parent if stowed else pad,"PCB",Vector3(-23,.192,-8.695) if stowed else Vector3.ZERO)
	models.board=board
	hit(board,"board",Vector3(-3.904,.63,-1.46),Vector3(2.56,.495,3.17))
	hit(board,"board",Vector3(0,.55,-.957),Vector3(10.85,.455,4.421))
	if not stowed:
		if not r.connected:
			hit(board,"socket",SOCKET+Vector3(0,-.021,.008),Vector3(1.16,.756,.947))
		if cozy and not r.connected and r.removed.is_empty(): ring(board,SOCKET+Vector3.UP*.403,.617)
	var out:bool="battery" in r.removed
	var pack=part(parent if out else pad,"Pack",Vector3(-12,.965,-9.839) if out else BATTERY)
	models.battery=pack
	hit(pack,"battery",Vector3.ZERO,Vector3(4.85,.834,2.881))
	if not out: wiring()
	else:
		var free_plug=part(pack,"Plug",Vector3(2.21,.021,1.914))
		free_plug.rotation.y=-1.81
		for s in [-1,1]:
			flex(pack,[Vector3(2.42,0,.981+s*.095),Vector3(2.763+s*.109,.047,1.214),Vector3(2.69+s*.126,.017,1.748),free_plug.transform*Vector3(.168*s,-.038,.345)],.059,RED if s<0 else BLACK)
	for side in [-1,1]:
		var id="motor_l" if side<0 else "motor_r"
		var removed:bool=id in r.removed
		var motor=part(parent if removed else pad,"Motor",Vector3(11+2.4*side,1.37,-9.421) if removed else Vector3(5.995*side,.599,1.133))
		motor.rotation.y=side*.303 if not removed else 0.
		hit(motor,id,Vector3(0,0,-.231),Vector3(1.568,1.58,3.29))
		models[id]=motor
		for n in 2:
			var lead=Vector3(side*(4.14+n*.254),.526,.96)
			var pin=Vector3(side*(5.93+n*.796),.473,2.444-n*.235)
			flex(pad,[lead,Vector3(side*(4.374+n*.2),.432,1.231),Vector3(side*(4.768+n*.17),.396,2.097),Vector3(side*5.517,.409,2.804-n*.139),pin],.055,RED if n==0 else "232328")
			disk(pad,pin,.138,.223,BRASS)
			disk(pad,lead,.079,.101,BRASS)
		for t in [-1,1]:
			var seat=Vector3(5.995*side,.08,1.133)+Vector3(.761*t,0,.02).rotated(Vector3.UP,side*.303)
			box(pad,seat,Vector3(.177,.941,1.503),"cbbda3",.072).rotation.y=side*.303
	hit(pad,"frame",Vector3(0,-.08,0),Vector3(15,.31,7))

func wiring():
	var plug=part(pad,"Plug",SOCKET+Vector3(0,.02,.214) if r.connected else PLUG)
	models.plug=plug
	if not r.connected: plug.rotation.y=-.141
	hit(plug,"plug",Vector3.ZERO,Vector3(.912,.617,.72))
	for i in [-1,1]:
		box(pad,GUIDE+Vector3(.303*i,-.216,0),Vector3(.095,.563,.159),WHITE,.026)
		box(pad,GUIDE+Vector3(.216*i,.082,0),Vector3(.264,.092,.159),WHITE,.026)
	hit(pad,"lead",GUIDE,Vector3(.96,.807,.747))
	draw_leads()
	if cozy:
		if r.removed.is_empty() and not r.connected: ring(plug,Vector3.UP*.394,.486)
		elif r.connected and not r.routed: ring(pad,GUIDE+Vector3.UP*.239,.445)

func draw_leads():
	if is_instance_valid(leads): leads.free()
	leads=group(pad)
	var plug:Node3D=models.plug
	for side in [-1,1]:
		var a=plug.transform*Vector3(.168*side,-.038,.346)
		var c=RED if side<0 else "202124"
		var path=[a,a+Vector3(-.042,0,.169),Vector3(2.581+side*.128,.964,.775),
			Vector3(2.508+side*.114,.969,1.112+side*.091),
			Vector3(2.216+side*.076,1.091,1.204+side*.106),BATTERY+Vector3(2.443,.01,.987+side*.093)]
		if not r.connected:
			path[1]=a+Vector3(.117, .109, .114)
			path[2]=Vector3(2.961+side*.16,1.331,.732)
			path[3]=Vector3(2.899+side*.139,1.281,1.187+side*.086)
		elif not r.routed:
			path[2]=Vector3(3.159+side*.122,1.437,.258)
			path[3]=Vector3(3.014+side*.134,1.606,1.097+side*.084)
		elif a.z<.036:
			path[1]+=Vector3(.083,.049,.097)
		flex(leads,path,.069,c,6)

func move_plug(point:Vector3):
	var plug:Node3D=models.plug
	var target=PLUG+(point-PLUG).limit_length(1.57)
	target.z=minf(.25,target.z)
	target.y=1.016+clampf((target.z+.975)*2.,0,.139)
	plug.position=target
	plug.rotation.y=-.141*clampf((target.z+.944)*1.66,0,1)
	draw_leads()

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
