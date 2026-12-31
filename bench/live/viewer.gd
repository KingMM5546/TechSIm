extends RefCounted
## A simulated service cutaway. The carriage travels across three stops
## on a fixture rail. It never lifts a real lid or changes a repair step.
const Section=preload("res://bench/live/section.gd")
const Catalog=preload("res://shop/catalog.gd")
var d
var h
var g
var m
var screen:SubViewport
var camera:Camera3D
var rail:Node3D
var head:Node3D
var frame:Node3D
var sign_board:Label3D
var span:=0.
var aperture:=0.
var here:=0.
var wanted:=0.
var box:Node3D
var swatch:Section

func setup(deck,hub):
	d=deck
	h=hub
	m=d.m
	g=d.geo
	d.pitch=76.
	var e:Vector2=d.ext
	var factor:=clampf(e.x/17.,.771,1.385)
	var origin:Node3D=g.group(d.root,Vector3(e.x+4.41+10.156*factor,.054,0.))
	origin.scale=Vector3.ONE*factor
	box=h.body(origin,Vector3.ZERO,Vector2(20.314,16.045),h.PLASTIC)
	h.legend(box,Vector3(-1.059,.044,-7.153),"SERVICE CUTAWAY",.579,h.PRINT,true)
	h.lamp(box,"ready",Vector3(8.596,.051,-7.141))
	h.glow("ready",true)
	var at:=Vector3(0.,.271,-.847)
	var size:=Vector2(18.574,10.487)
	h.bezel(box,at,size)
	screen=d.screen("Section",at,size,Vector2i(800,452),box)
	sign_board=h.legend(box,Vector3(0.,.027,5.493),"",.728,h.PRINT)
	h.legend(box,Vector3(0.,.027,6.896),Catalog.MODEL[d.kind].to_upper()+"    /    SIM",.435,h.PAINT,true)
	_carriage()
	_stage()
	update(0.)

func _carriage():
	var ext:Vector2=d.ext
	var width:=clampf(ext.x*1.62,7.343,21.856)
	span=width/3.
	var height:=clampf(width*.235,2.413,3.931)
	var y:float=d.top()+.079
	var z:=ext.y-height*.53 if d.kind in ["tv","tablet","reader","phone"] else ext.y*.526
	rail=h.body(d.root,Vector3(0.,y,z),Vector2(width,height),h.PAINT,.67)
	g.box(rail,Vector3(.0,.077,height*.133),Vector3(width-.664,.137,height*.332),h.RUBBER,.133)
	for i in 3:
		var key:="zone"+str(i)
		var label:String=["P1","J1·L1","LOCAL"][i]
		var x:float=span*(i-1)
		g.box(rail,Vector3(x,.196,height*.133),Vector3(.082,.036,height*.248),h.AMBER,.017)
		h.legend(rail,Vector3(x,.037,-height*.213),label,minf(.641,span*.118),h.JACKET)
		d.area(key,Vector3(x,.213,0.),Vector2(span,height+.38),1,rail)
		d.tip(key,["P1   ·   edge contacts","J1 and L1   ·   plug and link","Device assembly and module"][i])
		h.lamp(rail,key,Vector3(x,.018,height*.387),minf(.154,height*.046))
	head=g.group(rail,Vector3(0.,.26,height*.133))
	var length:=minf(span*.685,2.166)
	g.box(head,Vector3.ZERO,Vector3(length,.553,height*.38),h.AMBER,.183)
	for i in 5:g.box(head,Vector3((i-2)*.16,.288,0.),Vector3(.046,.062,height*.234),h.JACKET,.021)
	var x:float=width*.5-.119
	h.link(rail,Vector3(x,-.337,.0),box,Vector3(-10.131,-.534,2.48),"c39348")
	for sign_x in [-1.,1.]:
		var post:=Vector3((width*.5-.378)*sign_x,-.893,0.)
		g.box(rail,post,Vector3(.663,.646,height*.648),h.JACKET,.13)

func _stage():
	screen.disable_3d=false
	screen.own_world_3d=true
	screen.msaa_3d=Viewport.MSAA_2X
	frame=Node3D.new()
	screen.add_child(frame)
	camera=Camera3D.new()
	frame.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=6.49
	camera.near=.1
	camera.far=80.
	camera.rotation_degrees.x=-70.
	camera.position=camera.basis.z*27.+Vector3.UP*.54
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color("071f1c")
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("e6f2ed")
	camera.environment.ambient_light_energy=.57
	for i in 2:
		var sun:=DirectionalLight3D.new()
		frame.add_child(sun)
		sun.rotation_degrees=Vector3(-49.,-44.,0.) if i==0 else Vector3(-33.,141.,0.)
		sun.light_color=Color("fff2d3") if i==0 else Color("c7e5ff")
		sun.light_energy=.641 if i==0 else .314
		sun.shadow_enabled=i==0
		sun.directional_shadow_max_distance=42.
	swatch=Section.new()
	swatch.build(frame,d,h,m._visible_defect())
	aperture=swatch.INTERVAL

func update(dt:float):
	var id:String=m._sensor if m._sensor else "zone0"
	var index:=int(id.right(1))
	wanted=clampf((m.lens.x-104.)/146.,0.,2.) if m.pressed else float(index)
	here=wanted if d.b.reduced or m.pressed else lerpf(here,wanted,1.-exp(-dt*28.))
	head.position.x=(here-1.)*span
	camera.position.x=here*aperture
	for i in 3:h.glow("zone"+str(i),m.caught(i))
	sign_board.text=["P1    /    EDGE","J1    /    L1","LOCAL    /    MODULE"][roundi(here)]

func cleanup():
	if swatch:swatch.cleanup()
	swatch=null
	h=null
	d=null
	m=null
	g=null
