extends "res://bench/neighborhood/mold.gd"
## Shared centimetre stock. +Y above the mat. Angles clockwise from -Z.
## Finish the immutable surfaces of one moving subassembly at a time. Node
## meshes and labels are local to the bench and released with it.
const CERAMIC=preload("res://specialists/ceramic.gdshader")
const BLACK:="161f23"
const GUN:="394345"
const DULL:="898b80"
const PALE:="ede0bc"
const JADE:="194241"
const AQUA:="99ffda"
const AMBER:="ffae4d"
const FIX:="df6935"
const INDIGO:="293454"
const DEEP:="0c1621"
const ICE:="87e9ff"
const ROSE:="d887b3"

var pearl:=false
var silk:ShaderMaterial
var tiny:Font
var printed:Font

static func arm(parent:Node3D,key:String,at:=Vector3.ZERO)->Node3D:
	var n:=Node3D.new()
	n.name=key
	parent.add_child(n)
	n.position=at
	return n

static func ray(theta:float,r:float)->Vector2:
	return Vector2(sin(theta),-cos(theta))*r

static func polar(theta:float,r:float,h:=0.)->Vector3:
	return Vector3(sin(theta)*r,h,-cos(theta)*r)

static func angle(v:Vector2)->float:
	return atan2(v.x,-v.y)

func text3(parent:Node3D,at:Vector3,copy:String,height:float,color:String,lit:=false,angle_y:=0.)->Label3D:
	var node:=Label3D.new()
	node.font_size=54
	node.outline_size=0
	node.text=copy
	node.rotation=Vector3(-PI*.5,angle_y,0.)
	node.pixel_size=height/43.
	node.modulate=Color(color)
	node.double_sided=false
	node.shaded=not lit
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lit and tiny:node.font=tiny
	elif printed:node.font=printed
	node.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(node)
	node.position=at
	return node

func bake(parent:Node3D,key:String,at:=Vector3.ZERO)->MeshInstance3D:
	assert(_stack.is_empty(),"Transform frame left open in "+key)
	assert(not _batches.is_empty(),"No stock in "+key)
	var n:=MeshInstance3D.new()
	n.name=key
	n.mesh=_finish()
	n.position=at
	parent.add_child(n)
	if pearl:
		if not silk:
			silk=ShaderMaterial.new()
			silk.shader=CERAMIC
		for i in n.mesh.get_surface_count():
			if n.mesh.surface_get_material(i)==Stock.surface(GLASS):
				n.set_surface_override_material(i,silk)
	for letter:Array in _marks:
		var label:=text3(n,Vector3.ZERO,letter[1],letter[2],letter[3].to_html(false))
		label.transform=letter[0]
	_batches.clear()
	_marks.clear()
	return n

func arc(x:float,z:float,y:float,r:float,from_angle:float,to_angle:float,thick:float,color:String,finish:=INK,step:=.099,h:=.012):
	var last:=ray(from_angle,r)
	var n:=maxi(1,ceili(absf(to_angle-from_angle)/step))
	for i in range(1,n+1):
		var point:=ray(lerpf(from_angle,to_angle,float(i)/n),r)
		line(x+last.x,z+last.y,x+point.x,z+point.y,thick,color,y,h,finish)
		last=point

func ruler(x:float,z:float,y:float,r:float,left:float,right:float,n:int,major:int,color:String,span:=.20,weight:=.031):
	for i in range(n+1):
		var theta:=lerpf(left,right,float(i)/n)
		var a:=ray(theta,r)
		var b:=ray(theta,r+(span if i%major==0 else span*.46))
		line(x+a.x,z+a.y,x+b.x,z+b.y,weight if i%major==0 else weight*.72,color,y,.011,INK)

func radial(x:float,z:float,y:float,r0:float,r1:float,theta:float,w:float,col:String,finish:=INK,h:=.014):
	var a:=ray(theta,r0)
	var b:=ray(theta,r1)
	line(x+a.x,z+a.y,x+b.x,z+b.y,w,col,y,h,finish)

func pin(x:float,z:float,y:float,r:=.13,theta:=0.,color:=STEEL):
	disk(x,z,r*1.28,VOID,y,.035,SOFT,16)
	disk(x,z,r,color,y+.029,.057,METAL,20)
	radial(x,z,y+.084,-r*.69,r*.69,theta,r*.32,INK_DARK)
	if r>.128:radial(x,z,y+.084,-r*.69,r*.69,theta+PI*.5,r*.24,INK_DARK)

func knurl(x:float,z:float,y:float,r:float,height:float,col:String,face:String,finish:=METAL,n:=36):
	disk(x,z,r,col,y,height,finish,maxi(24,n))
	for i in n:
		var a:=TAU*i/n
		var v:=ray(a,r*.992)
		push(x+v.x,z+v.y,y,-a)
		slab(0,0,r*2.25/n,.042,col,height*.15,height*.76,.008,finish)
		pop()
	disk(x,z,r*.87,face,y+height-.015,.029,finish,n)
	band(x,z,r*.89,.027,col,y+height+.008,.02,METAL,n)

func instrument(x:float,z:float,y:float,r:float,base:=STEEL,face:=CREAM):
	disk(x,z,r,BLACK,y,.145,SOFT,48)
	disk(x,z,r*.98,base,y+.135,.18,METAL,48)
	disk(x,z,r*.895,VOID,y+.305,.05,INK,48)
	disk(x,z,r*.833,face,y+.345,.04,INK,48)
	band(x,z,r*.932,.068,base,y+.34,.09,METAL,48)
	ruler(x,z,y+.385,r*.61,-2.25,2.25,40,5,GUN,r*.165,r*.022)
	arc(x,z,y+.385,r*.78,1.43,2.25,r*.049,"b94629")

func grille(x:float,z:float,y:float,w:float,n:int,gap:=.21,color:=INK_DARK,bright:=DULL):
	for i in n:
		var p:=z+(i-(n-1)*.5)*gap
		slab(x,p,w,gap*.68,bright,y,.032,gap*.32,METAL)
		slab(x,p-.021,w-.04,gap*.54,color,y+.027,.022,gap*.265,SOFT)

func crown(x:float,z:float,y:float,r:float,ink:String,face:=GUN):
	disk(x,z,r,BLACK,y,.1,SOFT,48)
	disk(x,z,r*.88,face,y+.09,.28,METAL,48)
	band(x,z,r*.93,r*.092,ink,y+.286,.096,METAL,48)
	disk(x,z,r*.66,VOID,y+.34,.073,GLASS,48)
	pill(x,z,r*.55,r*.55,ink,y+.413,r*.129,GLASS)
	band(x,z,r*.555,r*.054,ink,y+.433,.048,METAL,36)

func through(x:float,z:float,y:float,r:float,color:=BRASS):
	disk(x,z,r,color,y,.024,METAL,14)
	disk(x,z,r*.58,VOID,y+.02,.02,INK,14)

func chip(x:float,z:float,y:float,w:float,d:float,legs:int,color:=BLACK):
	slab(x,z,w,d,color,y,.13,.05,RESIN)
	disk(x-w*.25,z-d*.31,.046,DULL,y+.13,.008,INK,10)
	for side in [-1,1]:
		for i in legs:
			var u:float=x+w*.55*side
			var v:float=z+((i+.5)/legs-.5)*d*.89
			slab(u,v,w*.17,d*.49/legs,STEEL,y+.013,.066,.012,METAL)
			slab(x+w*.48*side,v,w*.09,d*.48/legs,STEEL,y+.038,.061,.012,METAL)

func resistor(x:float,z:float,y:float,w:=.36,col:="81543a"):
	slab(x,z,w,w*.54,col,y,.081,.019,RESIN)
	for side in [-1,1]:slab(x+w*.38*side,z,w*.26,w*.555,SILVER,y,.087,.014,METAL)

func vias(x:float,z:float,y:float,n:int,step:=.23):
	for i in n:through(x+step*i,z,y,.057)

func contact_edge(x:float,z:float,y:float,n:=12,pitch:=.17):
	for i in n:
		slab(x+(i-(n-1)*.5)*pitch,z,pitch*.7,.37,BRASS,y,.017,pitch*.115,METAL)

