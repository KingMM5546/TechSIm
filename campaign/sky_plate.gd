extends Control
## Two optical exposures. Crosses and rings distinguish the images
## independent of hue. The print only traces the field after development.
const Survey=preload("res://campaign/survey.gd")
const Shapes=preload("res://campaign/constellations.gd")
const Dual=preload("res://campaign/registration.gdshader")
const ANCHOR=Color("91eff5")
const SECOND=Color("ffbf65")
const INK=Color("fdf4da")
const GLOW=Color("a0dcff")
const GOLD=Color("ffd786")
signal adjusted(value:Vector3i)
signal settled
var which:int
var stars:Array
var scale_by:=1.
var texture:TextureRect
var glass:ShaderMaterial
var marks:Control
var glow:GradientTexture2D
var edit:=false
var developed:=false
var traced:=true
var gold:=false
var start:=Vector3i.ZERO
var change:=Vector3i.ZERO
var held:=false
var grip:Vector2
var before:Vector3i
var flush:=0.

func stage(index:int,done:=false,is_gold:=false):
	name="PhotographicPlate"
	which=index
	stars=Shapes.points(which)
	developed=done
	gold=is_gold
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture=TextureRect.new()
	texture.texture=load(Shapes.path(index))
	texture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(texture)
	texture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	marks=Control.new()
	marks.mouse_filter=Control.MOUSE_FILTER_IGNORE
	marks.draw.connect(_inks)
	add_child(marks)
	marks.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	glow=GradientTexture2D.new()
	glow.width=128
	glow.height=128
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1.,.5)
	glow.gradient=Gradient.new()
	glow.gradient.offsets=PackedFloat32Array([0.,.065,.136,.26,.55,1.])
	glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.9),Color(1,1,1,.47),Color(1,1,1,.19),Color(1,1,1,.056),Color(1,1,1,0.)])
	scale_by=size.y/428.
	set_process(false)
	set_process_input(false)

func registration(d:Dictionary):
	edit=true
	start=Survey.offset(d)
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_MOVE
	glass=ShaderMaterial.new()
	glass.shader=Dual
	glass.set_shader_parameter("extent",size/scale_by)
	texture.material=glass
	set_process_input(true)
	change=d.career.survey.job.shift
	_update()

func trace(on:bool):
	traced=on
	marks.queue_redraw()

func _update():
	var error:=start+change
	var angle:=deg_to_rad(error.z)
	glass.set_shader_parameter("shift",Vector2(error.x,error.y))
	glass.set_shader_parameter("cosine",cos(angle))
	glass.set_shader_parameter("sine",sin(angle))
	marks.queue_redraw()
	adjusted.emit(change)

func _change(v:Vector3i):
	var next:=Survey.bounded(v)
	if next==change:return
	change=next
	_update()
	flush=.4
	set_process(true)

func _finish():
	if flush<=0.:return
	flush=0.
	set_process(false)
	settled.emit()

func _process(delta:float):
	if held:return
	if flush<=delta:_finish()
	else:flush-=delta

func _exit_tree():
	if edit:_finish()

func _notification(what:int):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and held:
		held=false
		_change(before)
		_finish()

func step(dx:int,dy:int,dz:int):
	if held:return
	_change(change+Vector3i(dx,dy,dz))

func clear():
	if held:return
	_change(Vector3i.ZERO)

func _input(event:InputEvent):
	if not edit or not event is InputEventKey or not event.pressed:return
	if not get_window().has_focus() and not OS.get_cmdline_user_args().has("--fixture"):return
	if event.ctrl_pressed or event.meta_pressed or event.alt_pressed:return
	var m:=10 if event.shift_pressed else 1
	match event.keycode:
		KEY_LEFT:step(-m,0,0)
		KEY_RIGHT:step(m,0,0)
		KEY_UP:step(0,-m,0)
		KEY_DOWN:step(0,m,0)
		KEY_BRACKETLEFT:step(0,0,-1)
		KEY_BRACKETRIGHT:step(0,0,1)
		KEY_ESCAPE:
			if not held:return
			held=false
			_change(before)
			_finish()
		_:return
	get_viewport().set_input_as_handled()

func _gui_input(event:InputEvent):
	if not edit:return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				grip=event.position
				before=change
				held=true
			elif held:
				held=false
				_finish()
		elif event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:step(0,0,1)
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:step(0,0,-1)
		accept_event()
	elif event is InputEventMouseMotion and held:
		var v:Vector2=(event.position-grip)/scale_by
		_change(before+Vector3i(roundi(v.x),roundi(v.y),0))
		accept_event()

func _star(at:Vector2,tint:Color,r:float):
	var span:=r*7.
	marks.draw_texture_rect(glow,Rect2(at-Vector2.ONE*span,Vector2.ONE*span*2.),false,tint)
	marks.draw_circle(at,r,Color("fffae9"),true,-1.,true)
	if r>2.6:
		for axis in [Vector2.RIGHT,Vector2.UP]:
			marks.draw_line(at-axis*r*3.8,at+axis*r*3.8,Color(tint,.69),1.,true)

func _frame(center:Vector2):
	var ink:=Color("c3e9d988")
	for i in range(1,4):
		marks.draw_arc(center,i*49.*scale_by,.0,TAU,110,Color("c1dcd03d"),.75,true)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var anchor:=center+(center-Vector2(16,16))*Vector2(s,t)
			marks.draw_line(anchor,anchor-Vector2(s*25.,0),ink,2.)
			marks.draw_line(anchor,anchor-Vector2(0,t*25.),ink,2.)
	for axis in [Vector2.RIGHT,Vector2.UP]:
		for i in range(-6,7):
			if i==0:continue
			var stop:Vector2=center+axis*24.5*float(i)*scale_by
			var cross:Vector2=axis.orthogonal()*(5. if i%2==0 else 2.5)
			marks.draw_line(stop-cross,stop+cross,ink,1.,true)
		marks.draw_line(center-axis*7.,center+axis*7.,ink,1.,true)

func _inks():
	var center:=size*.5
	if edit:
		_frame(center)
		var error:=start+change
		var shifted:=center+Vector2(error.x,error.y)*scale_by
		for i in stars.size():
			if i%2!=0 or i>=21:continue
			var pos:Vector2=stars[i]
			var fixed:Vector2=pos*scale_by+center
			var target:Vector2=pos.rotated(deg_to_rad(error.z))*scale_by+shifted
			marks.draw_circle(fixed,8.,Color("061a20af"),true,-1.,true)
			marks.draw_arc(fixed,7.,0,TAU,32,ANCHOR,2.,true)
			marks.draw_circle(fixed,1.,Color.WHITE)
			marks.draw_texture_rect(glow,Rect2(target-Vector2(14,14),Vector2(28,28)),false,SECOND)
			for axis in [Vector2.RIGHT,Vector2.UP]:
				marks.draw_line(target-axis*5.,target+axis*5.,SECOND,2.4,true)
		return
	if not developed:return
	var tint:=GOLD if gold else GLOW
	if traced:
		for part in Shapes.FIELDS[which]:
			var line:=PackedVector2Array()
			for pt in part:line.append(center+pt*scale_by)
			marks.draw_polyline(line,Color("03122584"),3.3*scale_by,true)
			marks.draw_polyline(line,Color(INK if gold else GLOW,.84),1.45*scale_by,true)
	for i in stars.size():
		var strength:=1.67+1.36*(.5+.5*sin(i*46.8+which))
		_star(center+stars[i]*scale_by,tint if i%3!=1 else INK,strength*scale_by)
