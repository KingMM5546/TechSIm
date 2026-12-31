extends Node3D
## The lamp indicates the door's current state. All dimensions are metres.
## Rounded, through-colored switch plate with a separate moving rocker.
const CENTER := Vector3(5.458,1.49,2.80)
var lens:=StandardMaterial3D.new()
var paddle:=Node3D.new()
var elapsed:=1.
var last:Variant=null

func _finish(hex:String,rough:=.55,metal:=.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.roughness=rough
	m.metallic=metal
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

func _shape(parent:Node3D,id:String,at:Vector3,w:float,h:float,depth:float,r:float,m:Material):
	# Smooth front bevel with a flat face. Origin lies on the back surface.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bevel:=minf(.0046,minf(r*.67,depth*.72))
	for ring in 5:
		var f:=float(maxi(0,ring-1))*PI/6.
		var shrink:=bevel*(1.-cos(f))
		var z:=0. if not ring else depth+bevel*(sin(f)-1.)
		for i in 24:
			var q:=floori(i/6.)
			var axis:=Vector2.from_angle(q*PI*.5+PI*.25)*sqrt(2.)
			var normal:=Vector2.from_angle((q+float(i%6)/5.)*PI*.5)
			var pos:=Vector2(w*.5-r,h*.5-r)*axis+(r-shrink)*normal
			surface.set_normal(Vector3(normal.x*cos(f),normal.y*cos(f),sin(f)))
			surface.add_vertex(Vector3(pos.x,pos.y,z))
			if ring:
				var a:=ring*24+i
				var b:=ring*24+(i+1)%24
				for index in [a-24,a,b,b,b-24,a-24]: surface.add_index(index)
	for i in range(1,23):
		for index in [96,97+i,96+i]: surface.add_index(index)
	surface.set_material(m)
	var model:=MeshInstance3D.new()
	model.mesh=surface.commit()
	model.name=id
	parent.add_child(model)
	model.position=at

func _line(a:Vector2,b:Vector2,width:float,tone:Material):
	var bar:=MeshInstance3D.new()
	var shape:=BoxMesh.new()
	shape.size=Vector3(a.distance_to(b)+width*.35,width,.0005)
	shape.material=tone
	bar.mesh=shape
	bar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paddle.add_child(bar)
	bar.rotation.z=(b-a).angle()
	bar.position=Vector3((a.x+b.x)*.5,(a.y+b.y)*.5,.0124)

func _ready():
	position=CENTER
	rotation.y=-PI*.5
	var shadow:=preload("res://garage/contacts.gd").new()
	shadow.rotation.x=PI*.5
	shadow.position=Vector3(.004,-.009,-.026)
	add_child(shadow)
	shadow.contact(0,0,0,.234,.319,.55,4.)
	shadow.contact(0,.001,0,.293,.406,.22,3.)
	shadow.seal()
	var cream:=_finish("ecddbd",.41)
	var button:=_finish("fff5d9",.29)
	var brass:=_finish("997149",.38,.55)
	var inset:=_finish("584738",.71)
	var ink:=_finish("35534c",.66)
	_shape(self,"Gasket",Vector3(0,0,-.045),.161,.247,.036,.024,inset)
	_shape(self,"Almond",Vector3(0,0,-.017),.168,.255,.019,.026,cream)
	_shape(self,"Bezel",Vector3(0,0,.002),.126,.166,.008,.018,brass)
	_shape(self,"Recess",Vector3(0,0,.010),.115,.155,.003,.015,inset)
	add_child(paddle)
	paddle.position.z=.013
	_shape(paddle,"Press",Vector3.ZERO,.105,.145,.012,.012,button)
	# The line drawing is small enough to read as an embossed door symbol.
	var outline:=[Vector2(-.032,.016),Vector2(0,.037),Vector2(.032,.016)]
	for i in 2: _line(outline[i],outline[i+1],.0055,ink)
	for sign_x in [-1.,1.]: _line(Vector2(sign_x*.025,.018),Vector2(sign_x*.025,-.020),.0046,ink)
	for y in [.009,-.002,-.013]: _line(Vector2(-.017,y),Vector2(.017,y),.0044,ink)
	for y in [-.040,-.049]: _line(Vector2(-.026,y),Vector2(.026,y),.0027,cream)
	for sign_y in [-1.,1.]:
		var y:float=.103*sign_y
		_shape(self,"Screw",Vector3(0,y,.0021),.014,.014,.002,.0069,brass)
		_shape(self,"Slot",Vector3(0,y,.0041),.010,.002,.0005,.00095,inset)
	_shape(self,"LampRing",Vector3(.047,.102,.002),.020,.020,.003,.0099,inset)
	lens.emission_enabled=true
	lens.emission_energy_multiplier=1.55
	_shape(self,"Lamp",Vector3(.047,.102,.005),.013,.013,.004,.0064,lens)
	state(true,false)

func state(closed:bool,motion:bool):
	if last!=null and last!=closed and motion: elapsed=0.
	if not motion: elapsed=1.
	last=closed
	lens.albedo_color=Color("ffa641") if closed else Color("65dbaf")
	lens.emission=Color("ffb14d") if closed else Color("5affac")
	tick(0.)

func tick(dt:float):
	elapsed=minf(1.,elapsed+dt*4.4)
	paddle.rotation.x=-.049+.11*sin(elapsed*PI)
	paddle.position.z=.013-.004*sin(elapsed*PI)
