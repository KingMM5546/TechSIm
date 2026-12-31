extends Control
## Two aligned garage renders share one comparison handle. The handle never
## commits an upgrade. Arrow keys and Home / End cover the full photo.
const Home=preload("res://garage/home.gd")
const PHOTO=Rect2(25,66,560,315)
const NAMES=["Starter tools","Automatic sorting","Precision carriage","Twin arms"]
var g
var ui
var left:Texture2D
var right:Texture2D
var slider:=.38
var first:=0
var last:=1
var dragging:=false
var hot:=false

func setup(game,target:int):
	g=game
	ui=g.ui
	first=0 if target>3 else target-1
	last=mini(target,3)
	left=ui.Art.artwork("garage/"+str(first))
	right=ui.Art.artwork("garage/"+str(last))
	if not left or not right:
		queue_free()
		return
	ui.modal.add_child(self)
	ui.rect(self,624,111,610,498)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=FOCUS_ALL
	mouse_exited.connect(func():hot=false;queue_redraw())
	focus_exited.connect(cancel_drag)
	focus_entered.connect(queue_redraw)
	queue_redraw()

func cancel_drag():
	dragging=false
	hot=false
	# Changing the native cursor during focus transfer can retarget the
	# same press to this control. Mouse motion owns the cursor shape.
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:cancel_drag()

func slide(x:float):
	slider=clampf((x-PHOTO.position.x)/PHOTO.size.x,0.,1.)
	queue_redraw()

func _gui_input(e):
	if e is InputEventMouseMotion:
		hot=dragging or PHOTO.has_point(e.position)
		mouse_default_cursor_shape=CURSOR_HSIZE if hot else CURSOR_ARROW
		if dragging:
			if not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):cancel_drag()
			else:slide(e.position.x)
		queue_redraw()
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed and PHOTO.has_point(e.position):
			dragging=true
			grab_focus()
			g.cues.play("slot")
			slide(e.position.x)
		elif dragging:
			dragging=false
			slide(e.position.x)
		accept_event()
	if e is InputEventKey and e.pressed and e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_HOME,KEY_END]:
		var n:=slider+(.04 if e.keycode==KEY_RIGHT else -.04)
		if e.keycode==KEY_HOME:n=0.
		elif e.keycode==KEY_END:n=1.
		slide(PHOTO.position.x+n*PHOTO.size.x)
		accept_event()

func _draw():
	if not right or not left:return
	var panel:StyleBoxFlat=ui.style(ui.SURFACE,16)
	panel.shadow_size=16
	panel.shadow_color=Color("02111154")
	panel.set_border_width_all(1)
	panel.border_color=Color("94c9ab4c")
	draw_style_box(panel,Rect2(Vector2.ZERO,size))
	draw_string(ui.tracked,Vector2(25,40),"RENOVATION PREVIEW",HORIZONTAL_ALIGNMENT_LEFT,409,14,ui.GREEN)
	draw_string(ui.medium,Vector2(445,40),"Stage %d of 3"%last,HORIZONTAL_ALIGNMENT_RIGHT,140,16,ui.SUB)
	draw_texture_rect(right,PHOTO,false)
	if slider>0.:
		var region:=Rect2(PHOTO.position,Vector2(PHOTO.size.x*slider,PHOTO.size.y))
		draw_texture_rect_region(left,region,Rect2(Vector2.ZERO,Vector2(left.get_width()*slider,left.get_height())))
	draw_rect(PHOTO.grow(3. if has_focus() else 1.),ui.GREEN if has_focus() else ui.EDGE,false,2. if has_focus() else 1.)
	var grip:=Vector2(grip_x(),PHOTO.get_center().y)
	draw_line(Vector2(grip.x,PHOTO.position.y),Vector2(grip.x,PHOTO.end.y),ui.DEEP,5.,true)
	draw_line(Vector2(grip.x,PHOTO.position.y),Vector2(grip.x,PHOTO.end.y),ui.GREEN if hot else ui.INK,2.1,true)
	draw_circle(grip,20.,ui.DEEP,true,-1.,true)
	draw_circle(grip,17.,ui.GREEN if hot or has_focus() else ui.INK,true,-1.,true)
	for dir in [-1.,1.]:
		draw_polyline(PackedVector2Array([grip+Vector2(4*dir,-5),grip+Vector2(9*dir,0),grip+Vector2(4*dir,5)]),ui.DEEP,2.,true)
	draw_string(ui.medium,Vector2(25,418),"Before   ·   "+Home.TIER[first],HORIZONTAL_ALIGNMENT_LEFT,275,18,ui.SUB)
	draw_string(ui.medium,Vector2(311,418),"After   ·   "+Home.TIER[last],HORIZONTAL_ALIGNMENT_RIGHT,274,18,ui.GREEN)
	draw_line(Vector2(25,436),Vector2(585,436),ui.EDGE,1.)
	draw_string(ui.normal,Vector2(25,471),"Drag across the photo or use the left and right arrow keys.",HORIZONTAL_ALIGNMENT_LEFT,560,16,ui.SUB)

func grip_x()->float:
	return PHOTO.position.x+slider*PHOTO.size.x
