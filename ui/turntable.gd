extends Control
## A live preview of the exact saved bill of materials for each customer.
const Model=preload("res://ui/design/model.gd")
const C=preload("res://lab/commission.gd")
const HOME_AZIMUTH:=.78
const HOME_ELEVATION:=.31
const OPENING:=.16
const GRID:=Color("b1eed115")
var ui
var g
var rig:=Model.new()
var stage:SubViewport
var camera:Camera3D
var item:Node3D
var form
var angle:=HOME_AZIMUTH
var height:=HOME_ELEVATION
var drag_button:=MOUSE_BUTTON_NONE
var pinned:=false
var timer:=0.
var preview:TextureRect
var index:=-1
var exposure:=0.
var copy:=""
var footer:=""
var backdrop:=GradientTexture2D.new()
var still:=false

func setup(game,i:int):
	g=game
	ui=g.ui
	ui.modal.add_child(self)
	ui.rect(self,600,69,618,582)
	focus_mode=FOCUS_ALL
	accessibility_name="Rotate the custom PC"
	accessibility_description="Use arrow keys to turn, Home to reset and Tab to return to the menu."
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	backdrop.width=384
	backdrop.height=256
	backdrop.fill=GradientTexture2D.FILL_RADIAL
	backdrop.fill_from=Vector2(.49,.48)
	backdrop.fill_to=Vector2(1.,1.)
	backdrop.gradient=Gradient.new()
	backdrop.gradient.colors=PackedColorArray([Color("335d4f"),Color("112e2c"),Color("0b2121")])
	backdrop.gradient.offsets=PackedFloat32Array([0.,.75,1.])
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=CURSOR_DRAG
	# Use the exact same veneers, lighting and physical turntable as the
	# studio, including its transparent render target and headless fallback.
	still=g.reduced
	rig.attach(self,still)
	stage=rig.screen
	stage.size=Vector2i(912,640)
	camera=rig.camera
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	preview=TextureRect.new()
	add_child(preview)
	ui.rect(preview,5,65,608,427)
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.mouse_filter=MOUSE_FILTER_IGNORE
	preview.texture=rig.texture()
	for_item(i)

func for_item(i:int):
	if not is_inside_tree() or i==index:return
	index=i
	var design:Dictionary=g.d.designs.projects[i]
	var b:Dictionary=C.BRIEFS[i]
	copy=b.model+"    /    "+b.title
	footer=C.Parts.PAINT[design.draft.finish]+"    ·    "+str(design.measured.size())+" of 3 tests"
	footer+="    ·    Approved" if design.submitted else "    ·    "+g.cash(b.budget)+" parts budget"
	rig.rebuild(design.draft,b.model)
	form=rig.tower
	item=form.body
	timer=0.
	exposure=OPENING if g.reduced else .01
	form.expose(exposure)
	view()
	stage.render_target_update_mode=SubViewport.UPDATE_ONCE if g.reduced else SubViewport.UPDATE_WHEN_VISIBLE
	queue_redraw()

func view():
	var anchor:=Vector3(2,16,0)
	var direction:=Vector3(sin(angle)*cos(height),sin(height),cos(angle)*cos(height))
	# At high elevations the projection includes the near rim of the base.
	camera.size=maxf(53.,2.08*(17.9*cos(height)+26.7*sin(height)))
	camera.look_at_from_position(anchor+direction*115.,anchor)
	if g.reduced:stage.render_target_update_mode=SubViewport.UPDATE_ONCE

func reset_view():
	angle=HOME_AZIMUTH
	height=HOME_ELEVATION
	timer=0.
	pinned=false
	drag_button=MOUSE_BUTTON_NONE
	view()

func _notification(what):
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_FOCUS_EXIT]:
		drag_button=MOUSE_BUTTON_NONE

func _turn(horizontal:float,vertical:float):
	pinned=true
	angle=wrapf(angle+horizontal,-PI,PI)
	height=clampf(height+vertical,-.04,1.1)
	view()

func _gui_input(e):
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_HOME:reset_view()
			KEY_LEFT:_turn(.16,0.)
			KEY_RIGHT:_turn(-.16,0.)
			KEY_UP:_turn(0.,.08)
			KEY_DOWN:_turn(0.,-.08)
			_:return
		accept_event()
	elif e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if e.pressed:
			grab_focus()
			if e.double_click:
				reset_view()
			else:
				drag_button=e.button_index
				pinned=true
		elif e.button_index==drag_button:
			drag_button=MOUSE_BUTTON_NONE
		accept_event()
	elif e is InputEventMouseMotion and drag_button:
		var mask:=MOUSE_BUTTON_MASK_LEFT if drag_button==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
		if e.button_mask & mask:
			_turn(-e.relative.x*.009,e.relative.y*.008)
			accept_event()
		else:
			drag_button=MOUSE_BUTTON_NONE

func _process(dt):
	if not is_instance_valid(item):return
	if still!=g.reduced:
		still=g.reduced
		if still:
			exposure=OPENING
			form.expose(exposure)
		stage.render_target_update_mode=SubViewport.UPDATE_ONCE if still else SubViewport.UPDATE_WHEN_VISIBLE
	if still:return
	timer+=dt
	if not pinned:
		angle=lerp_angle(angle,HOME_AZIMUTH+sin(timer*.5)*.31,1.-exp(-dt*8.))
		view()
	if exposure!=OPENING:
		exposure=move_toward(exposure,OPENING,dt*.22)
		form.expose(exposure)
	form.spin(dt*4.7)

func _draw():
	var base=ui.style(ui.SURFACE,14)
	base.set_border_width_all(2 if has_focus() else 1)
	base.border_color=ui.GREEN if has_focus() else ui.EDGE
	base.shadow_size=15
	base.shadow_color=Color("020f0e40")
	draw_style_box(base,Rect2(Vector2.ZERO,size))
	draw_texture_rect(backdrop,Rect2(3.,59.,612.,445.),false)
	for j in 21:draw_line(Vector2(19+29*j,59),Vector2(19+29*j,504),GRID,1.)
	for j in 15:draw_line(Vector2(3,78+29*j),Vector2(615,78+29*j),GRID,1.)
	for j in 13:
		var y:=float(102+30*j)
		var extent:=10. if j%3==0 else 5.
		draw_line(Vector2(22.,y),Vector2(22.+extent,y),ui.EDGE,1.)
		draw_line(Vector2(596.-extent,y),Vector2(596.,y),ui.EDGE,1.)
	draw_string(ui.medium,Vector2(25,37),copy,HORIZONTAL_ALIGNMENT_LEFT,455,21,ui.CREAM)
	draw_string(ui.mono,Vector2(477,36),"%02d / %02d"%[index+1,C.BRIEFS.size()],HORIZONTAL_ALIGNMENT_RIGHT,115,16,ui.GREEN)
	for i in 15:
		draw_set_transform(Vector2(301,466),0.,Vector2(1.,.155))
		draw_circle(Vector2.ZERO,177.-i*6,Color("030f1118"),true,-1,true)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	draw_string(ui.medium,Vector2(25,535),footer,HORIZONTAL_ALIGNMENT_LEFT,570,17,ui.CREAM)
	var hint:="Arrow keys to turn    /    Home to reset    /    Tab to leave" if has_focus() else "Drag or use the arrow keys to turn    /    Double-click to reset"
	draw_string(ui.normal,Vector2(25,560),hint,HORIZONTAL_ALIGNMENT_LEFT,570,16,ui.SUB)
