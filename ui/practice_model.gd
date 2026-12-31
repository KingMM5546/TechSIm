extends Control
## View the service model from both sides. Isolate it from the actual tray.
const Body=preload("res://bench/hardware.gd")
const Controller=preload("res://bench/controller.gd")
const Repair=preload("res://bench/repair.gd")
const Service=preload("res://bench/service.gd")
const Catalog=preload("res://shop/catalog.gd")
const GRID=Color("74ae902a")
const LIGHT=Color("c8e0d5")
var g
var ui
var stage:SubViewport
var camera:Camera3D
var mount:Node3D
var builder
var mesh:Node3D
var which:=""
var pitch:=-.44
var yaw:=.29
var applied:=Vector2.ZERO
var roll:=0.
var upside:=false
var scale_factor:=1.
var held:=false
var pointer:=false
var rest:=0.
var extent:=0.
var bounds3:=AABB()
var front:=0.
var label_name:Label
var product:Label
var tag:Label
var status:Label
var legend:Label
var beam:DirectionalLight3D
var offset2:=Vector2.ZERO
var _press:=Vector2.ZERO
var _origin:=Vector2.ZERO
var _panning:=false
var _displaced:=false
var _manual:=false
const PICTURE:=Vector2(600,413)
const CENTER:=Vector2(314,286.5)
static var studio:Sky
var resting_yaw:=0.


func setup(game):
	g=game
	ui=g.ui
	ui.modal.add_child(self)
	ui.rect(self,608,73,628,574)
	if g.get("mode")=="practice":
		ui.rect(self,598,66,628,574)
		focus_mode=FOCUS_ALL
		accessibility_name="Turntable"
		accessibility_description="Arrows to rotate, Enter to flip, plus and minus to zoom, Home to fit."
		focus_entered.connect(_details)
		focus_exited.connect(_details)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_default_cursor_shape=CURSOR_DRAG
	stage=SubViewport.new()
	stage.transparent_bg=true
	stage.size=Vector2i(1080,744)
	stage.own_world_3d=true
	stage.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	stage.msaa_3d=Viewport.MSAA_2X
	add_child(stage)
	camera=Camera3D.new()
	stage.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.near=.05
	camera.far=260.
	camera.position=Vector3(0,0,104.)
	# Match the bench panorama. A lower diffuse key keeps the engraved
	# marks in cream plastic while the sky supplies the metal highlights.
	if not studio:
		studio=Sky.new()
		var room:=PanoramaSkyMaterial.new()
		room.panorama=preload("res://assets/maps/studio_small_08_1k.hdr")
		studio.sky_material=room
	var env:=Environment.new()
	env.sky=studio
	env.sky_rotation.y=.67
	env.background_energy_multiplier=.54
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("f5f6f3")
	env.ambient_light_energy=.44
	camera.environment=env
	_light(Vector3(-33,38,0),"ffeccb",.32,true)
	_light(Vector3(-11,-58,0),"d1edff",.17)
	_light(Vector3(-64,159,0),"ffcc80",.64)
	var picture:=TextureRect.new()
	add_child(picture)
	picture.texture=stage.get_texture()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter=MOUSE_FILTER_IGNORE
	ui.rect(picture,14,80,600,413)
	label_name=_label(22,10,375,26,14,ui.GREEN,ui.tracked)
	product=_label(21,33,586,40,27,ui.CREAM,ui.display_font)
	tag=_label(416,12,190,22,15,LIGHT,ui.mono)
	tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	status=_label(22,499,595,24,17,ui.CREAM,ui.medium)
	legend=_label(22,531,587,25,15,LIGHT,ui.normal)
	_details()
	mouse_exited.connect(func():pointer=false; _refresh_legend())
	mouse_entered.connect(func():pointer=true; _refresh_legend())
	get_window().focus_exited.connect(_release)

func _release():
	held=false
	_panning=false
	if "right" in self:set("right",false)

func _refresh_legend():
	if focus_mode==FOCUS_ALL:_details()

func _details():
	legend.text="Arrows to turn    ·    Enter to flip    ·    + / − to zoom    ·    Home to fit" if has_focus() and not pointer else "Drag to turn    ·    Scroll to zoom    ·    Right-click to flip    ·    Double-click to fit"
	queue_redraw()

func _label(x:int,y:int,w:int,h:int,px:int,c:Color,font:Font)->Label:
	var txt:Label=ui.label(self,"",px,c,font,HORIZONTAL_ALIGNMENT_LEFT)
	txt.mouse_filter=MOUSE_FILTER_IGNORE
	ui.rect(txt,x,y,w,h)
	return txt

func _light(dir:Vector3,hex:String,intensity:float,casts:=false):
	var l:=DirectionalLight3D.new()
	stage.add_child(l)
	l.rotation_degrees=dir
	l.light_color=Color(hex)
	l.light_energy=intensity
	if casts:beam=l
	l.shadow_enabled=casts
	l.directional_shadow_max_distance=200.

func _draw():
	var edge=ui.style(Color("0a2423f4"),13)
	if has_focus():
		edge.border_color=ui.GREEN
		edge.set_border_width_all(2)
	edge.shadow_size=12
	edge.shadow_color=Color("020f0e43")
	draw_style_box(edge,Rect2(Vector2.ZERO,size))
	var area_rect:=Rect2(Vector2(14,80),PICTURE)
	draw_style_box(ui.style(Color("133a36"),8),area_rect)
	for i in range(39,614,25):draw_line(Vector2(i,80),Vector2(i,493),GRID)
	for i in range(86,493,25):draw_line(Vector2(14,i),Vector2(614,i),GRID)
	var center:=Vector2(314,286)
	for i in [1.,-1.]:
		for s in [1.,-1.]:
			var pt:=center+Vector2(i*288,s*195)
			draw_polyline(PackedVector2Array([pt-Vector2(17*i,0),pt,pt-Vector2(0,17*s)]),Color("8cb3a3"),1.35,true)
	if focus_mode==FOCUS_ALL and absf(scale_factor-1.)>.005:
		draw_string(ui.mono,Vector2(505,517),"%d%%"%roundi(scale_factor*100.),HORIZONTAL_ALIGNMENT_RIGHT,99,16,ui.GREEN)

func _reset():
	held=false
	_panning=false
	_manual=false
	offset2=Vector2.ZERO
	yaw=.23
	pitch=-.44
	if which=="pc":
		pitch=-1.16
		yaw=-1.22
	front=0. if which in ["pad","pc","console","phone"] else PI
	# Most boards are modeled from the service side. After turning them
	# over, align the key legends and display text with the top edge.
	yaw+=front
	resting_yaw=yaw
	applied=Vector2(pitch,yaw)
	roll=front
	upside=false
	rest=0.
	scale_factor=1.

func display(kind:String,idx:int):
	if which==kind:return
	if is_instance_valid(mount):mount.free()
	mount=Node3D.new()
	stage.add_child(mount)
	which=kind
	var pad:=kind=="pad"
	var r:Dictionary=Repair.fresh() if pad else Service.fresh(kind)
	builder=Controller.new() if pad else Body.new(kind)
	builder.build(mount,r,false,true,-1)
	mesh=builder.pad
	for child in mount.get_children():
		if child!=mesh:child.free()
	mesh.position=Vector3.ZERO
	var box:=AABB()
	var first:=true
	for child in mesh.find_children("*","MeshInstance3D",true,false):
		if not child.mesh or not child.is_visible_in_tree(): continue
		var bounds:AABB=child.global_transform*child.get_aabb()
		box=bounds if first else box.merge(bounds)
		first=false
	mesh.position=-box.get_center()
	var dim:=box.size
	bounds3=AABB(-dim*.5,dim)
	extent=maxf(maxf(dim.x*.77,dim.z*1.1),dim.y*1.3)
	_reset()
	label_name.text=Catalog.MODEL[kind].to_upper()+"    ·    PREVIEW"
	product.text=Catalog.DEVICE[kind]
	tag.text="%02d  /  20"%(idx+1)
	status.text="Tester    ·    "+Catalog.TESTER_NAME[Catalog.TESTER[kind]]
	accessibility_name=product.text+" turntable"
	queue_redraw()
	_pose()

func _pose():
	var rot:Basis=Basis(Vector3.RIGHT,PI*.5+applied.x)*Basis(Vector3.UP,applied.y)*Basis(Vector3.FORWARD,roll)
	mount.basis=rot
	# Keep long keyboards and tall towers on the card as it turns.
	var projected:Vector3=(Transform3D(rot,Vector3.ZERO)*bounds3).size
	camera.size=maxf(maxf(projected.y*1.105,projected.x*.753),extent*.973)/scale_factor

func _process(delta:float):
	if not is_instance_valid(mount):return
	if not held and not _manual and not pointer and not has_focus() and not g.reduced:
		rest+=delta
		if rest>1.6:yaw=resting_yaw+.247*sin((rest-1.6)*.3)
	var a:=1. if g.reduced else 1.-exp(-delta*16.)
	applied=applied.lerp(Vector2(pitch,yaw),a)
	roll=lerpf(roll,front+PI if upside else front,a)
	_pose()

	camera.position=Vector3(-offset2.x*camera.size/PICTURE.y,offset2.y*camera.size/PICTURE.y,104.)

func _zoom(by:float,point:=CENTER):
	var ratio:=clampf(scale_factor*by,.62,2.65)
	var p:Vector2=point-CENTER
	offset2=(p-(p-offset2)*ratio/scale_factor).clamp(-PICTURE*.43*ratio,PICTURE*.43*ratio)
	scale_factor=ratio
	_manual=true
	queue_redraw()

func _flip_preview():
	upside=not upside
	offset2=Vector2.ZERO
	if g.get("cues"):g.cues.play("rear_view")

func _gui_input(e):
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_LEFT:yaw-=.22
			KEY_RIGHT:yaw+=.22
			KEY_UP:pitch=maxf(-2.86,pitch-.22)
			KEY_DOWN:pitch=minf(1.21,pitch+.22)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if not e.echo:_flip_preview()
			KEY_HOME:_reset()
			KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:_zoom(1.15)
			KEY_MINUS,KEY_KP_SUBTRACT:_zoom(1./1.15)
			_:return
		_manual=e.keycode!=KEY_HOME
		queue_redraw()
		accept_event()
	elif e is InputEventMouseButton:
		rest=0.
		if e.button_index==MOUSE_BUTTON_LEFT:
			held=e.pressed
			if e.double_click and e.pressed:_reset()
		elif e.button_index==MOUSE_BUTTON_RIGHT:
			if e.pressed:
				_origin=offset2
				_press=e.position
				_displaced=false
			elif _panning and not _displaced:
				_flip_preview()
			_panning=e.pressed
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom(1.125 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.125,e.position)
		_manual=not e.double_click
		queue_redraw()
		accept_event()
	elif e is InputEventMouseMotion:
		if _panning:
			_displaced=_displaced or e.position.distance_squared_to(_press)>13.
			if _displaced:offset2=(_origin+e.position-_press).clamp(-PICTURE*.43*scale_factor,PICTURE*.43*scale_factor)
		elif held:
			yaw+=e.relative.x*.009
			pitch=clampf(pitch+e.relative.y*.011,-2.86,1.21)
		else:return
		rest=0.
		accept_event()
