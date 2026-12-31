extends Control
## Pan and inspect the original teaching plate. The texture stays at its native
## resolution even when the player's window is smaller than the artwork.
const FRAME=Vector2(1280,720)
const MID=Vector2(640,360)
var sheet
var ui
var full:TextureRect
var scale_label:Label
var level:=1.
var offset:=Vector2.ZERO
var buttons:Array[Button]=[]
var hold:=0

func open(study,title:String):
	sheet=study
	ui=sheet.ui
	ui.modal.add_child(self)
	ui.rect(self,0,0,1280,720)
	mouse_filter=MOUSE_FILTER_STOP
	clip_contents=true
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	full=TextureRect.new()
	full.texture=sheet.texture
	full.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	full.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(full)
	var title_width:=minf(ui.tracked.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+38.,994.)
	ui.plate(self,28,25,title_width,42,Color("0a2322ef"),8)
	var heading=ui.label(self,title,14,ui.GREEN,ui.tracked,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(heading,47,25,title_width-38.,42)
	ui.plate(self,28,631,1224,66,Color("082524f7"),11)
	var info=ui.label(self,"Scroll to zoom    ·    Drag or use arrows to pan    ·    0 to fit",16,ui.CREAM,ui.medium,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(info,48,631,486,66)
	_control("−",547,59,_scale.bind(.8))
	scale_label=ui.label(self,"100%",18,ui.MINT,ui.mono)
	ui.rect(scale_label,606,631,105,66)
	_control("+",711,59,_scale.bind(1.25))
	_control("Fit image",789,173,_fit)
	_control("Close image    ·    Esc",978,255,sheet.collapse)
	for i in buttons.size():
		var a=buttons[i]
		a.focus_next=a.get_path_to(buttons[(i+1)%buttons.size()])
		a.focus_neighbor_right=a.focus_next
		a.focus_previous=a.get_path_to(buttons[(i+buttons.size()-1)%buttons.size()])
		a.focus_neighbor_left=a.focus_previous
		a.focus_neighbor_top=a.get_path_to(a)
		a.focus_neighbor_bottom=a.get_path_to(a)
	buttons.back().grab_focus()
	_fit()

func _control(copy:String,x:int,w:int,fn:Callable):
	var b:=Button.new()
	b.text=copy
	b.accessibility_name="Zoom in" if copy=="+" else "Zoom out" if copy=="−" else copy
	b.pressed.connect(fn)
	add_child(b)
	ui.decorate(b,copy.begins_with("Close"),20 if w<100 else 16)
	ui.rect(b,x,643,w,42)
	buttons.append(b)

func _fit():
	hold=0
	level=1.
	offset=Vector2.ZERO
	_refresh()

func _scale(ratio:float,point:Vector2=MID):
	var prev:=level
	level=clampf(prev*ratio,1.,4.)
	offset=point-(point-offset)*(level/prev)
	_refresh()

func _refresh():
	full.size=FRAME*level
	offset=offset.clamp(FRAME-full.size,Vector2.ZERO)
	full.position=offset
	scale_label.text=str(roundi(level*100.))+"%"
	mouse_default_cursor_shape=CURSOR_DRAG if level>1. else CURSOR_POINTING_HAND

func _input(e:InputEvent):
	if not is_visible_in_tree() or not is_inside_tree() or not e is InputEventKey or not e.pressed:return
	match e.keycode:
		KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:_scale(1.25)
		KEY_MINUS,KEY_KP_SUBTRACT:_scale(.8)
		KEY_0,KEY_R,KEY_HOME:_fit()
		KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT:
			if level<=1.:return
			var direction:Vector2={KEY_UP:Vector2.DOWN,KEY_DOWN:Vector2.UP,KEY_LEFT:Vector2.RIGHT,KEY_RIGHT:Vector2.LEFT}[e.keycode]
			offset+=direction*(126. if e.shift_pressed else 48.)
			_refresh()
		_:return
	get_viewport().set_input_as_handled()

func _gui_input(e):
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			_scale(1.25 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .8,e.position)
		elif e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if e.pressed and e.double_click:
				hold=0
				if level>1.:_fit()
				else:_scale(2.,e.position)
			else:hold=e.button_index if e.pressed else 0
		accept_event()
	if e is InputEventMouseMotion and hold:
		if not (e.button_mask & (MOUSE_BUTTON_MASK_LEFT if hold==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT)):hold=0
		else:
			offset+=e.relative
			_refresh()
			accept_event()
