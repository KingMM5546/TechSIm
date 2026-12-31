extends "res://specialists/front.gd"
## First contact. Mother of pearl, ceramic shells, sculpted moving petals
## and three equipment-specific, non-verbal signals from the recovered set.
const AURA=preload("res://specialists/light.gdshader")
const BONE:="e1d9c9"
const AMETHYST:="6d5176"
const OLIVE:="998058"
const AUBURN:="684634"
const JEWEL:="305163"
const CELESTE:="8dfaff"
const PINK:="ffafcd"
const NAVY:="172536"
const DUST:="2a394b"
const IVY:="547d70"
const CRUST:="716861"
const WAX:="e5ca91"
const EDGE:="a57c53"
const MIDNIGHT:="0b1924"
const BRIGHT:="ffdb84"
const REEF_CENTRES:=[Vector3(-4.778,2.55,-.53),Vector3(.0,3.011,-3.338),Vector3(4.778,2.877,-.53)]
const SKY_MAP:=[Vector2(-3.843,-.284),Vector2(-2.925,-2.622),Vector2(-.983,-1.187),
	Vector2(.24,-3.184),Vector2(2.63,-2.182),Vector2(3.297,.017),
	Vector2(1.684,1.24),Vector2(.227,3.011),Vector2(-2.671,1.852)]
const ATLAS_GOALS:=[Vector3(-5.67,1.13,.0),Vector3(.0,1.13,-5.719),Vector3(5.67,1.13,.0)]
const CONTACT_TARGETS:=[Vector3(-3.187,1.531,3.274),Vector3(.0,1.566,4.366),Vector3(3.187,1.531,3.274)]
var sectors:Array[Node3D]=[]
var crystal:Array[Node3D]=[]
var spires:Array[Node3D]=[]
var beams:Array[Node3D]=[]
var blinks:Array[Node3D]=[]
var moving:Array[Node3D]=[]
var return_stars:Array[Node3D]=[]
var hush:Node3D
var firefly:Node3D
var grip:Node3D
var slider:Node3D
var sky:Node3D
var dawn:=.0
var answered:=false
var showing:=false
var destination:=Vector3.ZERO
var fade:=0.
var t_last:=.0
var carrier:Node3D
var final_glow:ShaderMaterial

func _fabricate():
	match id:
		"whorl":_whorl()
		"reef":_reef()
		"atlas":_atlas()
		"beacon":_beacon()

func _glow(parent:Node3D,point:Vector3,width:float,c:String,gain:=.9,spike:=.0)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*width
	var m:=ShaderMaterial.new()
	m.shader=AURA
	m.set_shader_parameter("color",Color(c))
	m.set_shader_parameter("intensity",gain)
	m.set_shader_parameter("spike",spike)
	node.mesh=quad
	node.material_override=m
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin=1.2
	parent.add_child(node)
	node.position=point
	return node

func _glyph(x:float,z:float,y:float,r:float,index_id:int,pigment:=BRIGHT):
	disk(x,z,r+.077,MIDNIGHT,y,.191,METAL,36)
	band(x,z,r+.047,.079,WAX,y+.189,.056,METAL,36)
	for i in index_id+1:
		var px:=x+(i-index_id*.5)*r*.482
		slab(px,z,r*.196,r*.743,pigment,y+.207,.039,r*.091,LAMP)

func _bead(r:float,skin:String,hot:String,lamp:=true):
	pill(.0,.0,r,r,skin,.0,r*.711,GLASS,28)
	band(.0,.0,r*.817,r*.163,OLIVE,r*.391,r*.161,METAL,24)
	pill(.0,.0,r*.579,r*.579,hot,r*.591,r*.274,LAMP if lamp else GLASS,24)
	pill(-r*.126,-r*.127,r*.143,r*.133,WHITE,r*.819,r*.067,LAMP,16)

func _orb(x:float,z:float,y:float,r:float,tone:String,hot:String):
	pill(x,z,r,r,tone,y,r,GLASS,36)
	band(x,z,r*.994,.054,EDGE,y-.054,.113,METAL,44)
	pill(x,z,r*.69,r*.69,hot,y+r*.714,r*.407,GLASS,28)
	pill(x,z,r*.314,r*.314,CELESTE,y+r*1.089,r*.176,LAMP,28)

func _concentric(parent:Node3D,key:String,r:float,w:float,h:float,edge:String,depth:=.342)->MeshInstance3D:
	band(.0,.0,r,w,BONE,.0,depth,GLASS,96)
	band(.0,.0,r+.014,.048,edge,.034,depth*.794,METAL,80)
	band(.0,.0,r-w+.056,.084,edge,.047,depth*.723,METAL,84)
	band(.0,.0,r-.112,.035,edge,depth-.014,.036,METAL,84)
	for j in 36:
		var t:=TAU*(j+.5)/36.
		var pos:=ray(t,r-w*.497)
		if j%6==0:
			disk(pos.x,pos.y,.107,OLIVE,depth-.017,.062,METAL,18)
			disk(pos.x,pos.y,.051,CELESTE,depth+.034,.026,LAMP,14)
		else:
			radial(.0,.0,depth-.003,r-w*.719,r-w*.525,t,.027,edge,METAL,.021)
	return keep(key,Vector3.UP*h,parent)

func _terrace(r:float,color:String):
	# The steel holder belongs to the bench. The hollow luminous margins and
	# unfixed seams on this side are part of the artifact.
	round_case(r,color,MIDNIGHT,CRUST,GLASS)
	band(0.,0.,r-.731,.287,OLIVE,.0,.144,METAL,84)
	band(0.,0.,r-.867,.031,WAX,.131,.049,LAMP,84)
	for i in 9:
		var t:=i*TAU/9.
		var pos:=ray(t,r-.885)
		push(pos.x,pos.y,.143,-t)
		slab(.0,.0,.423,.507,EDGE,.0,.168,.139,METAL)
		slab(.0,.0,.177,.37,BONE,.167,.076,.079,GLASS)
		pop()
	bake(deck,"WitnessFrame")

func _whorl():
	_terrace(8.571,"d6c9b4")
	disk(.0,.0,6.677,"14333a",.0,.147,GLASS,88)
	band(.0,.0,6.582,.162,OLIVE,.127,.184,METAL,84)
	band(.0,.0,6.121,.436,"304346",.178,.136,METAL,76)
	disk(.0,.0,5.683,MIDNIGHT,.143,.063,GLASS,76)
	for i in 144:
		var v:=ray(i*2.3997,5.362*sqrt(float(i)/144.))
		disk(v.x,v.y,.033+.013*sin(i*.483),"5e889a",.206,.026,LAMP,8)
	for i in 3:
		var p:=ray((i-1)*1.107,6.959)
		_glyph(p.x,p.y,.188,.532,i)
	bake(deck,"ShadowField")
	_concentric(deck,"Wheel",5.971,.932,.472,WAX,.671)
	pill(0.,-5.413,.344,.393,CELESTE,.026,.115,LAMP)
	var notch:=bake(rig.Wheel,"Pearl",Vector3.UP*.658)
	_glow(notch,Vector3(.0,.161,-5.412),1.969,ICE,.82,.8)
	register_wheel(Vector3(.0,1.38,0.),5.61,1.107)
	var orbit:=branch("Orbit",Vector3.UP*1.31)
	crystal.append(_concentric(orbit,"Hoop",4.566,.826,.0,OLIVE,.488))
	crystal.append(_concentric(orbit,"Meridian",3.248,.733,.168,WAX,.441))
	crystal.append(_concentric(orbit,"Eye",2.166,.497,.43,OLIVE,.388))
	_orb(.0,.0,.0,.718,"2e6a73",JEWEL)
	firefly=keep("Mote",Vector3.UP*1.787)
	_glow(firefly,Vector3.UP*.934,3.412,CELESTE,.98,.753)
	for i in 7:
		var angle_i:=PI+(i-3)*.292
		var a:=ray(angle_i,6.967)
		arc(.0,0.,.248,6.982,angle_i-.091,angle_i+.091,.312,NAVY,METAL,.03,.111)
		band(a.x,a.y,.344,.027,OLIVE,.336,.077,METAL,24)
		bake(deck,"Station"+str(i))
		arc(.0,0.,.414,6.99,angle_i-.091,angle_i+.091,.179,CELESTE,LAMP,.03,.066)
		var star:=keep("Echo"+str(i))
		_glow(star,Vector3(a.x,.461,a.y),2.274,CELESTE,.56)
		beams.append(star)

# The curved nacre shells are swept from a single parametric surface. Inner
# and outer skins share their boundary. A narrow reveal catches the rim light.
func _leaf(u:float,v:float,w:float,d:float,curl:float)->Vector3:
	var span:=w*(.648+.352*sin(v*PI*.82))
	var x:=span*u
	var y:=curl*(.081*v+.92*v*v+.158*u*u)+.117*sin(v*PI)
	var z:float=-v*d+u*u*(.14+v*.391)
	return Vector3(x,y,z)

func _tri(b:Batch,index_a:int,index_b:int,index_c:int,rev:bool):
	if rev:b.tri(index_a,index_c,index_b)
	else:b.tri(index_a,index_b,index_c)

func _petal(w:float,d:float,curl:float,skin:String,inside:String):
	var nu:=16
	var nv:=18
	var b:=_bucket(GLASS)
	var start:=b.points.size()
	var sample_count:=(nu+1)*(nv+1)
	for outer in [false,true]:
		var base:=b.points.size()
		for j in nv+1:
			var v:=float(j)/nv
			for i in nu+1:
				var u:=float(i)*2./nu-1.
				var pos:=_leaf(u,v,w,d,curl)
				var dx:=_leaf(u+.002,v,w,d,curl)-_leaf(u-.002,v,w,d,curl)
				var dy:=_leaf(u,v+.002,w,d,curl)-_leaf(u,v-.002,w,d,curl)
				var n:=dx.cross(dy).normalized()
				if outer:
					pos-=n*.171
					n=-n
				b.vert(frame*pos,normal_frame*n,Color(inside if outer else skin))
				if i!=0 and j!=0:
					var p:=base+j*(nu+1)+i
					_tri(b,p-nu-2,p-1,p,bool(outer))
					_tri(b,p-nu-2,p,p-nu-1,bool(outer))
	var border:=PackedInt32Array()
	for i in range(nu):border.append(start+i)
	for j in range(nv):border.append(start+j*(nu+1)+nu)
	for i in range(nu,0,-1):border.append(start+nv*(nu+1)+i)
	for j in range(nv,0,-1):border.append(start+j*(nu+1))
	for q in border.size():
		var k:=border[q]
		var h:=border[(q+1)%border.size()]
		b.tri(k,h,h+sample_count)
		b.tri(k,h+sample_count,k+sample_count)
	for side:int in [-1,1]:
		var rail:=[]
		var seam:=[]
		for q in 10:
			rail.append(_leaf(.968*side,q/9.,w,d,curl))
			seam.append(_leaf(.793*side,.061+.883*q/9.,w,d,curl)+Vector3.UP*.022)
		wire(rail,.042,OLIVE,METAL,2,8)
		wire(seam,.014,EDGE,METAL,2,7)
	var edge:=[]
	for q in 11:edge.append(_leaf(q*.2-1.,.987,w,d,curl))
	wire(edge,.039,OLIVE,METAL,2,8)

func _reef():
	_terrace(8.67,CRUST)
	disk(.0,.0,6.898,"1a3342",.0,.183,GLASS,76)
	for i in 61:
		var a:=2.398*i
		var u:=ray(a,6.65*sqrt(float(i)/61.))
		var r:=.084+.16*absf(sin(i*.371))
		pill(u.x,u.y,r,r,"48707a",.186,r*.45,GLASS,16)
	for j in 8:
		var angle_j:=PI+(j-3.5)*.25
		var v:=ray(angle_j,6.78)
		disk(v.x,v.y,.571,OLIVE,.284,.118,METAL,28)
		disk(v.x,v.y,.486,DEEP,.392,.107,GLASS,28)
	bake(deck,"Pool")
	for i in 3:
		var loc:Vector3=REEF_CENTRES[i]
		var root:=branch("Spire"+str(i),Vector3(loc.x,.195,loc.z))
		var palette:String=[IVY,"47768c",AMETHYST][i]
		var accent:String=[CELESTE,PINK,BRIGHT][i]
		var height:float=loc.y-.195
		for j in 9:
			var angle_j:float=TAU*j/9.+i*.332
			var u:=ray(angle_j,.782)
			push(u.x,u.y,.0,-angle_j,.12,.0)
			_petal(.579,1.274+.23*sin(j*1.301),1.166+.334*cos(j*1.673),palette,CRUST)
			pop()
		for j in 5:
			var a:=j*TAU/5.
			wire([polar(a,1.671,.619),polar(a+.222,1.185,1.101),
				polar(a+.442,.723,1.411),polar(a+.518,.289,height-.156)],.097,"af9772",METAL,5)
			var pt:=ray(a+.038,1.633)
			pill(pt.x,pt.y,.146,.146,accent,.836,.142,GLASS,16)
		disk(.0,.0,.694,"172635",.0,height-.417,GLASS,42,.539)
		band(.0,.0,.936,.169,WAX,height-.538,.179,METAL,38)
		bake(root,"Anemone")
		_bead(.869,palette,accent)
		var stone:=keep("Node"+str(i),Vector3.UP*height,root)
		_glow(stone,Vector3.UP*.771,2.144,accent,.379,.16)
		spires.append(stone)
		_glyph(.0,1.611,1.276,.398,i)
		bake(root,"Language")
	var targets:Array[Vector3]=[]
	for at:Vector3 in REEF_CENTRES:targets.append(at+Vector3.UP*.712)
	register_keys(targets,1.074)
	for j in 8:
		var pos:=ray(PI+(j-3.5)*.25,6.78)
		_bead(.423,JEWEL,CELESTE)
		var beam:=keep("Light"+str(j),Vector3(pos.x,.532,pos.y))
		_glow(beam,Vector3.UP*.328,2.663,CELESTE,.681,.34)
		beams.append(beam)



func _chart(t:float,density:int,tone:String):
	for i in density:
		var at:=ray(t*i,sqrt(float(i+2)/(density+4))*6.87)
		var rq:=.021+.036*absf(cos(i*18.413))
		disk(at.x,at.y,rq,tone,.269,.03,LAMP,8)

func _arc_gate(v:Vector3,n:int,rad:float):
	push(v.x,v.z,v.y-.327)
	disk(0.,.0,rad+.13,MIDNIGHT,.0,.171,SOFT,42)
	band(.0,.0,rad+.089,.107,WAX,.162,.102,METAL,42)
	arc(.0,.0,.246,rad-.1,-2.31,2.31,.083,ICE,LAMP,.087,.031)
	for j in n+1:
		var t:=PI+(j-n*.5)*.431
		var point:=ray(t,rad-.19)
		disk(point.x,point.y,.079,BRIGHT,.226,.053,LAMP,16)
	pop()

func _atlas():
	_terrace(8.838,BONE)
	disk(.0,.0,7.558,DUST,.0,.128,METAL,84)
	disk(.0,.0,7.441,MIDNIGHT,.112,.142,GLASS,84)
	_chart(2.385,197,"738597")
	for j in 5:band(.0,.0,1.131+j*1.172,.019,"66776f",.262,.029,METAL,72)
	for j in 12:
		var t:=j*TAU/12.
		radial(.0,.0,.257,.223,7.529,t,.021,"665646",METAL,.022)
		var r:=ray(t,7.253)
		disk(r.x,r.y,.112,"88755a",.28,.041,METAL,14)
	for i in 3:
		var v:Vector3=ATLAS_GOALS[i]
		_arc_gate(v,i,.96)
		for j in 3:
			var to:=Vector3(v.x,.527+j*.077,v.z)
			to.x+=.213*(j-1)
			var from:=Vector3((i-1)*.477,.404,5.274)
			var middle:=from.lerp(to,.471)+Vector3((i-1)*1.533,-.049,.0)
			wire([from,middle,to],.021,"604e43",METAL,13,7)
	bake(deck,"Ephemeris")
	for i in 6:
		var ang:=TAU*(i+.5)/6.
		var edge:=ray(ang,7.036)
		push(edge.x,edge.y,.211,-ang+PI,.0,.0)
		_petal(1.687,1.788,.573,"b5c6b6","738676")
		var end:=_leaf(.0,.914,1.687,1.788,.573)
		pill(end.x,end.z,.162,.162,OLIVE,end.y,.093,METAL,18)
		pop()
	bake(deck,"ChartLeaves")
	var constellation:=SKY_MAP
	for i in constellation.size():
		var point:Vector2=constellation[i]
		disk(point.x,point.y,.163,INDIGO,.346,.073,METAL,18)
		bake(deck,"Faint"+str(i))
		if i!=0:
			var a:Vector2=constellation[i-1]
			line(a.x,a.y,point.x,point.y,.041,"75b9c5",.511,.048,LAMP)
		pill(point.x,point.y,.164,.164,CELESTE,.582,.137,LAMP,18)
		var star:=keep("Star"+str(i))
		_glow(star,Vector3(point.x,.754,point.y),1.639,CELESTE,.521,.815)
		beams.append(star)
	var origin:=Vector3(0.,1.13,5.438)
	_arc_gate(origin,0,.981)
	bake(deck,"HomeGate")
	_bead(.634,WAX,BRIGHT)
	grip=keep("Wanderer",origin)
	_glow(grip,Vector3.UP*.531,2.945,BRIGHT,.976,.967)
	_register("gate",ATLAS_GOALS,origin,.873)

func _register(type:String,points:Array,origin:Vector3,r:float):
	motion=type
	for v:Vector3 in points:gates.append(v)
	pivot=origin
	radius=r
	destination=origin

func knob()->Vector3:
	return grip.position if grip else super()

func _beacon():
	# The recovery stand supports only the central frame. Six overlapping
	# leaves open on their own fittings when all three returns agree.
	_terrace(8.234,BONE)
	disk(.0,.0,7.231,INDIGO,.0,.163,GLASS,72)
	disk(.0,.0,6.943,MIDNIGHT,.152,.103,METAL,72)
	_chart(2.491,131,"506b8b")
	band(.0,.0,5.412,.535,AUBURN,.248,.254,METAL,72)
	for i in 6:
		var theta:=TAU*(i+.5)/6.
		var joint:=ray(theta,5.212)
		push(joint.x,joint.y,.464,-theta)
		slab(.0,.0,2.174,.792,OLIVE,.0,.274,.232,METAL)
		for sx:int in [-1,1]:
			disk(.766*sx,.0,.194,MIDNIGHT,.274,.169,SOFT)
			pin(.766*sx,.0,.457,.116,.716,BRASS)
		pop()
	bake(deck,"GroundRing")
	for i in 6:
		var theta:=TAU*(i+.5)/6.
		var armature:=branch("Leaf"+str(i),polar(theta,5.069,.972))
		armature.rotation.y=-theta
		var length:float=[3.669,3.193,3.852][i%3]
		var w:=2.774
		var shell:=arm(armature,"Shell")
		_petal(w,length,1.443,BONE,"988575")
		for edge:int in [-1,1]:
			var p:=_leaf(edge*.638,.801,w,length,1.443)
			pill(p.x,p.z,.129,.137,OLIVE,p.y+.025,.139,METAL,18)
			var q:=_leaf(edge*.426,.183,w,length,1.443)
			disk(q.x,q.z,.096,OLIVE,q.y+.036,.061,METAL,18)
		for j in 3:
			var pt:=_leaf(.0,.322+.193*j,w,length,1.443)
			pill(pt.x,pt.z,.084,.153,BRIGHT,pt.y+.029,.086,LAMP,18)
		for j in 7:
			push((j-3)*.423,.0,.0,.0,.0,-PI*.5)
			disk(0.,0.,.183,EDGE if j%2 else WAX,-.199,.396,METAL,16)
			pop()
		bake(shell,"MountedLeaf")
		sectors.append(shell)
	# The outer lip is the carrier. The archive uses three marked horizons
	# that the glint must be dragged to. A return is projected into the void.
	for i in 3:_arc_gate(CONTACT_TARGETS[i],i,.728)
	bake(deck,"Horizons")
	carrier=branch("Receiver",Vector3.UP*.526)
	crystal.append(_concentric(carrier,"Silent",4.118,.661,.0,OLIVE,.338))
	crystal.append(_concentric(carrier,"Return",3.233,.604,.278,OLIVE,.336))
	crystal.append(_concentric(carrier,"Source",2.38,.462,.438,WAX,.312))
	_concentric(carrier,"Relay",1.732,.259,.729,OLIVE,.266)
	_orb(.0,.0,.0,.729,JEWEL,"315459")
	firefly=keep("Heart",Vector3.UP*2.13)
	var glow:=_glow(firefly,Vector3.UP*.913,4.822,CELESTE,.866,.79)
	final_glow=glow.material_override
	_bead(.468,OLIVE,BRIGHT)
	grip=keep("Glint",Vector3(.0,1.62,-4.254))
	_glow(grip,Vector3.UP*.428,2.216,BRIGHT,.935,.54)
	_register("horizon",CONTACT_TARGETS,grip.position,.739)
	for j in 9:
		var at:=ray((j-4)*.31,4.482)
		disk(at.x,at.y,.182,"38474c",.876,.241,METAL,22)
		disk(at.x,at.y,.113,BLACK,1.092,.031,SOFT,18)
		bake(deck,"Bearing"+str(j))
		disk(at.x,at.y,.163,CELESTE,1.114,.121,LAMP,22)
		var glimmer:=keep("Reply"+str(j))
		_glow(glimmer,Vector3(at.x,1.275,at.y),1.745,CELESTE,.595,.95)
		beams.append(glimmer)
	_reply()

func _reply():
	# A tilted chart hangs above the receiver. The bright path follows
	# the same nine positions that the player brought back on the atlas.
	sky=branch("Signal",Vector3.UP*2.174)
	for k in 73:
		var phi:=k*2.399974
		var r:=sqrt((k+.5)/73.)*5.171
		var pt:=polar(phi,r,.49*sin(k*.829))
		pill(pt.x,pt.z,.061,.053,BRIGHT if k%9==0 else CELESTE,pt.y,.039,LAMP,9)
	bake(sky,"MilkyWay")
	for k in 3:
		var radius_k:float=4.834+k*.427
		arc(.0,.0,.058*k,radius_k,-2.417+k*.34,2.306-k*.47,.03,["547e8b","a99462",BRIGHT][k],LAMP,.062,.034)
		for j in 18:
			if k==0 and j%3:continue
			var t:=lerpf(-2.417+k*.34,2.306-k*.47,(j+.5)/18.)
			var v:=ray(t,radius_k)
			disk(v.x,v.y,.035 if j%3 else .072,BRIGHT if k==2 else CELESTE,.058*k+.036,.087,LAMP,14)
	bake(sky,"Horizon")
	for i in SKY_MAP.size():
		var at:Vector2=SKY_MAP[i]
		var pos:=Vector3(at.x,.345,at.y-.443)
		if i!=0:
			var a:Vector2=SKY_MAP[i-1]
			line(a.x,a.y-.443,at.x,at.y-.443,.038,"79b7d5",.304,.041,LAMP)
			bake(sky,"Trail"+str(i))
		var tone:=BRIGHT if i in [0,8] else CELESTE
		pill(.0,.0,.116,.116,tone,.0,.114,LAMP,16)
		var star:=keep("ReplyStar"+str(i),pos,sky)
		_glow(star,Vector3.UP*.128,3.644,tone,1.255,.99)
		return_stars.append(star)
	# Light scatters through three edges of the optic. No opaque stalk
	# between the moving source and the projected star chart.
	hush=branch("Uplink")
	for i in 3:
		var t:=TAU*i/3.
		var path:Array=[]
		for j in 16:
			var p:=float(j)/15.
			path.append(polar(t+p*2.13,p*(.24+.31*p),p))
		wire(path,.0135,CELESTE,LAMP,2,7)
	bake(hush,"Refraction")

func _response(dt:float):
	var variance:=.0 if reduced else sin(time*1.179)
	if id=="beacon":
		if answered:dawn=1. if reduced else minf(1.,dawn+dt*.445)
		else:dawn=.0
	if grip:
		var aim:Vector3=pivot
		if active and tracking:aim=pointer_position
		elif index!=-1:aim=gates[index]
		var weight:=1. if active or reduced or dt<=.0 else 1.-exp(-dt*16.)
		destination=destination.lerp(aim,weight)
		grip.position=destination+Vector3.UP*(.05*variance)
	for i in beams.size():
		beams[i].visible=selected!=-1 and i<roundi(watched)
	match id:
		"whorl":
			var shift:float=dial-1.
			crystal[0].rotation=Vector3(.149+.044*shift+.014*variance,.561*shift,.062)
			crystal[1].rotation=Vector3(-.229,-.837*shift,.199+.047*variance)
			crystal[2].rotation=Vector3(.134,.347*shift,-.279)
			firefly.position.y=1.977+.076*variance+.024*watched
		"reef":
			for i in spires.size():
				var key:Node3D=spires[i]
				var pressed:=.0 if reduced else (.24 if active and index==i else (.154*(1.-impulse) if pulse and selected==i else .0))
				key.position.y=REEF_CENTRES[i].y-.195-pressed
				key.scale=Vector3.ONE*(1.+(.059 if selected==i else .0)+variance*.012)
		"atlas":
			pass
		"beacon":
			var blooming:=smoothstep(.0,1.,dawn)
			var theta:float=.0 if not answered else (PI*.639*blooming)
			for k in sectors.size():
				var slope:=.272+.083*sin(k*1.942+variance*.214)
				var settle:=(-.171 if k%2 else .299)
				sectors[k].rotation.x=lerpf(slope,settle,blooming)
			for j in 3:
				var dir:float=-1. if j%2 else 1.
				crystal[j].rotation=Vector3(.118*dir+.034*variance,.414*dir*(dial-1.)+theta*dir,.091*j*dir)
			# Outer bearing remains captive under the three test contacts.
			# The other rings float clear at different, nested heights.
			crystal[1].position.y=.278+.792*blooming
			crystal[2].position.y=.438+1.322*blooming
			rig.Relay.position.y=.729+1.763*blooming
			firefly.position.y=2.139+.052*variance+blooming*2.381
			final_glow.set_shader_parameter("intensity",.873+.833*blooming)
			var chart:=smoothstep(.284,1.,dawn)
			sky.visible=chart>.0
			hush.visible=sky.visible
			if sky.visible:
				sky.position.y=3.062+5.588*chart
				sky.scale=Vector3.ONE*maxf(.01,chart)
				sky.rotation=Vector3(.208*chart,.017+theta*.107,.021*variance)
				for k in return_stars.size():
					var spread:=smoothstep(k*.077,.255+k*.077,chart)
					return_stars[k].scale=Vector3.ONE*maxf(.01,spread*(1.+.085*variance))
				hush.position.y=firefly.position.y+.921
				hush.scale.y=maxf(.01,sky.position.y+.346-hush.position.y)
				hush.rotation.y=theta*.825

