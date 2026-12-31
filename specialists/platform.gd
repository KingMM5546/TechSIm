extends Node3D
## Optical, lighting and world-space transition adapter. All distances in cm.
const Cradle=preload("res://specialists/cradle.gd")
const Back=preload("res://specialists/bay.gd")
const Front=preload("res://specialists/front.gd")
const Freight=preload("res://specialists/freight.gd")
const Field=preload("res://specialists/field.gd")
const Orbit=preload("res://specialists/orbital.gd")
const Visitor=preload("res://specialists/visitor.gd")
const Reader=preload("res://specialists/reader.gd")
const Rules=preload("res://specialists/catalog.gd")
const Kit=Rules.Kit
const Table=preload("res://bench/furniture.gd")
const Exposure=preload("res://bench/work_light.gd")
const ANGLE:=74.
const SCREEN:=Vector2(1280.,720.)
const FOCUS:=Vector3(3.36,5.926,.293)
const BACK:=Vector3(3.29,7.371,.486)
const MACRO:=Vector3(.863,1.535,11.139)
const SCALE:=23.7
const CLOSE:=7.117
const RACK:=20.41
var s:Dictionary
var camera:=Camera3D.new()
var base:=Cradle.new()
var bay:=Back.new()
var scanner:=Reader.new()
var face:Front
var pivot:Node3D
var table:=Table.new()
var reduced:=false
var snap:=false
var pane:=-1
var focus:=0.
var glass:=""
var origin:=FOCUS
var size:=SCALE
var pitch:=ANGLE
var zoom:=1.
var pan:=Vector2.ZERO
var key:DirectionalLight3D
var fill:DirectionalLight3D
var sky:Sky
var last_east:=0.
var anim:=""
var elapsed:=0.
var duration:=0.
var before:Dictionary
var distance:=1.
var preview:={}
var started:=false
var special:=false
var fresh:=false
var frozen:=false
var micro_look:=false
var most_recent:=-1
# A player can refit and compare an intermediate repair. These live samples
# belong to this connection only. They never overwrite the arrival record.
var intermediate:=0
var alignment:=0.
var azimuth:=.0

func prepare(data:Dictionary,ui,less_motion:=false):
	s=data
	before=s.duplicate(true)
	reduced=less_motion
	_environment()
	table.build(self)
	table.set_wide(true)
	table.set_lamp(true)
	pivot=Node3D.new()
	pivot.name="Receiver"
	add_child(pivot)
	match Kit.tier(s.id):
		1:face=Freight.new()
		2:face=Field.new()
		3:face=Orbit.new()
		4:face=Visitor.new()
		_:return
	face.reduced=reduced
	face.build(pivot,s.id,ui.mono,ui.heavy)
	base.build(self,s.id,face.shape.x*.5,ui.mono,ui.heavy)
	bay.build(pivot,s,self,face.original_color,ui.mono,ui.heavy)
	scanner.build(bay.rear,s.id,ui.mono,ui.heavy)
	for i in 3:scanner.centers.append(bay.anchor(i))
	if not s.isolated:
		var inspected:int=s.proof if s.signed else s.survey
		for i in 3:
			if inspected&(1<<i):trial(i)
	started=true
	# Place the device on both spindle bearings before the first frame,
	# including a re-opened case or a part left in the detached service well.
	refresh()
	if s.id=="beacon" and s.proof==7:
		face.answered=true
		face.dawn=1.
	step(0.,true)

func _environment():
	add_child(camera)
	camera.name="ServiceCamera"
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.cull_mask=1
	camera.current=true
	camera.far=245.
	camera.near=.05
	if DisplayServer.get_name()!="headless":Exposure.fit(camera)
	var env:=Environment.new()
	sky=Sky.new()
	var scene:=PanoramaSkyMaterial.new()
	scene.panorama=preload("res://assets/maps/studio_small_08_1k.hdr")
	sky.sky_material=scene
	env.sky=sky
	env.sky_rotation=Vector3(.104,1.11,-.061)
	env.background_energy_multiplier=.741
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("392818")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color=Color("fff5ec")
	env.ambient_light_energy=.582
	camera.environment=env
	key=DirectionalLight3D.new()
	key.light_color=Color("ffe6c9")
	key.light_energy=.583
	key.light_cull_mask=1
	key.shadow_enabled=true
	key.shadow_opacity=.848
	key.directional_shadow_max_distance=126.
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	key.shadow_bias=.443
	key.shadow_normal_bias=1.112
	key.rotation_degrees=Vector3(-62.,-27.,0.)
	add_child(key)
	fill=DirectionalLight3D.new()
	fill.light_color=Color("c9e6f9")
	fill.light_energy=.306
	fill.light_cull_mask=1
	fill.rotation_degrees=Vector3(-47.,141.,0.)
	add_child(fill)

func _answer():
	# Vary a material already present on the receiver. Introducing another
	# kind of 3D light here can compile a new pipeline on the final press.
	var k:=smoothstep(.0,.946,face.dawn)
	var source:Vector3=face.firefly.global_position+Vector3(.0,.986,.0)
	face.silk.set_shader_parameter("return_light",Vector4(source.x,source.y,source.z,k))
	key.light_energy=lerpf(.583,.047,k)
	fill.light_energy=lerpf(.306,.097,k)
	camera.environment.ambient_light_energy=lerpf(.582,.076,k)
	camera.environment.background_energy_multiplier=lerpf(.741,.101,k)
	azimuth=-11.838*k

func trial(i:int):
	most_recent=i
	if s.signed and s.fixed!=s.marked:intermediate|=1<<i
	face.show_trial(i,Kit.response(s.id,s.roll,i,Kit.faults(s.id,s.roll)&~s.fixed))

func commit(previous:Dictionary,op:String,at:=-1):
	before=previous
	preview.clear()
	match op:
		"run":
			trial(at)
			if s.id=="beacon" and s.proof==7:
				face.answered=true
				home()
		"plug":
			face.neutral()
			most_recent=-1
			intermediate=0
			_move("flip",.582)
		"turn":
			bay.keeper(at,1. if s.locks&(1<<at) else 0.)
		"case":_move("door",.386)
		"lift","seat":_move("card",.63)
		"scan":lock_reader(at)
		"adjust","bond":
			bay.cards[at].sync()
	if op in ["case","select","sign","turn"]:refresh()
	if reduced:step(0.,true)

func lock_reader(at:int):
	var n:=Kit.reading(s.id,s.roll,at,Kit.faults(s.id,s.roll)&~s.fixed)
	focus=Kit.pole(s.id,s.roll,at)
	glass=str(n)+" "+Kit.OBS_UNITS[Kit.tier(s.id)]
	scanner.pose(at,focus,glass)

func view(at:int):
	pane=at
	glass=""
	focus=.0
	if pane!=-1:
		# A prior sample can be reviewed. After diagnosis, a new reading
		# must be taken by hand even if this module has already been tested.
		if not s.signed and s.scans&(1<<pane):lock_reader(pane)
		else:scanner.pose(pane,focus,glass)
		scanner.approach(.0)
	_move("look",.314)

func attempt(at:int,value:float):
	if pane!=at or busy():return
	focus=value
	glass=""
	scanner.pose(pane,focus,glass)

func _move(action:String,seconds:float):
	anim=action
	elapsed=0.
	duration=seconds
	pan=Vector2.ZERO
	zoom=1.
	if reduced:step(0.,true)

func busy()->bool:
	return anim!=""

func refresh():
	base.pose(1. if s.isolated else .0)
	pivot.position.y=Cradle.AXIS
	pivot.rotation.x=PI if s.isolated else .0
	bay.pose(1. if s.open else .0,s.locks,.0,-1,.0)
	scanner.pose(pane,focus,glass)

func _moving(t:float):
	var blend:=smoothstep(.0,1.,t)
	var face_up:float=1. if s.isolated else .0
	if anim=="flip":face_up=blend if s.isolated else 1.-blend
	base.pose(face_up)
	pivot.position.y=base.holder.position.y
	pivot.rotation.x=PI*face_up
	var latch:float=1. if s.open else .0
	if anim=="door":latch=blend if s.open else 1.-blend
	var card:float=.0
	var loose:=-1
	if anim=="card":
		loose=s.tray if s.tray!=-1 else before.tray
		card=blend if s.tray!=-1 else 1.-blend
	bay.pose(latch,s.locks,.0,loose,card)
	if anim=="look" and t<1.:scanner.approach(blend if pane>=0 else 1.-blend)
	else:scanner.pose(pane,focus,glass)

func target()->Vector3:
	if pane!=-1:
		return Vector3(bay.anchor(pane).x+2.048,Cradle.AXIS+Reader.REST.y,bay.anchor(pane).z+.096)
	if s.tray!=-1:return MACRO
	if s.id=="beacon" and s.proof==7:
		return FOCUS.lerp(Vector3(2.762,7.834,.376),smoothstep(.0,.962,face.dawn))
	return BACK if s.isolated else FOCUS

func lens_size()->float:
	if pane!=-1:return 7.916
	if s.tray!=-1:return CLOSE
	return RACK if s.isolated else SCALE

func lens_pitch()->float:
	if s.id=="beacon" and s.proof==7:return lerpf(ANGLE,44.8,smoothstep(.0,.951,face.dawn))
	if pane!=-1:return 88.721
	if s.tray!=-1:return 84.1
	if s.isolated:return 79.41
	return ANGLE

func step(dt:float,instant:=false):
	if not started or frozen:return
	if anim!="":
		elapsed+=dt
		var t:=1. if instant or reduced else minf(1.,elapsed/duration)
		_moving(t)
		if t>=1.:anim=""
	var ease:=1. if instant or reduced or not anim else 1.-exp(-dt*(14. if anim!="card" else 11.))
	face.pose(dt,instant)
	if s.id=="beacon" and s.proof==7:_answer()
	var aim:=target()
	var span:=lens_size()
	if anim=="flip":aim.y+=sin(elapsed/duration*PI)*5.375
	if anim=="card":
		var travel:=elapsed/duration if s.tray!=-1 else 1.-elapsed/duration
		var v:=smoothstep(.185,.93,travel)
		var subject:int=s.tray if s.tray!=-1 else before.tray
		aim=BACK.lerp(MACRO,v)
		aim.x+=2.27*(subject-1)*sin(travel*PI)
		aim.y+=2.826*sin(travel*PI)
		span=lerpf(RACK,CLOSE,smoothstep(.37,.978,travel))
	origin=origin.lerp(aim,ease)
	size=lerpf(size,span,ease)
	pitch=lerpf(pitch,lens_pitch(),ease)
	_camera()

func _camera():
	camera.rotation_degrees=Vector3(-pitch,azimuth,0)
	camera.size=size/zoom
	camera.position=origin+camera.basis.z*68.+camera.basis.x*pan.x-camera.basis.y*pan.y

func frame(point:Vector3)->Vector2:
	return camera.unproject_position(point)

func map_on(y:float,point:Vector2)->Vector3:
	var ray:=camera.project_ray_origin(point)
	var delta:=camera.project_ray_normal(point)
	return ray+delta*((y-ray.y)/delta.y)

func zoom_at(value:float,point:Vector2):
	if busy():return
	var old:=camera.size
	zoom=clampf(value,1.,3.6)
	if zoom<=1.:pan=Vector2.ZERO
	else:pan+=(point-SCREEN*.5)*(old-size/zoom)/SCREEN.y
	_clamp()

func translate_by(delta:Vector2):
	if busy():return
	pan+=delta*camera.size/SCREEN.y
	_clamp()

func _clamp():
	var limits:=Vector2(.54,.47)*size
	pan=pan.clamp(-limits,limits)
	_camera()

func home():
	zoom=1.
	pan=Vector2.ZERO
	_camera()

func cancel():
	preview.clear()
	face.cancel()
	for card:Back.Card in bay.cards:card.sync()
	if not busy():refresh()

func pan_to(at:Vector2):
	if busy():return
	pan+=(at-Vector2(514.,357.))*camera.size/SCREEN.y
	_clamp()

