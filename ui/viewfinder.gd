extends Control
## Camera chrome stays in the main viewport. The second viewport exports the
## full image without guides, controls, alerts or the album border.
const Interface=preload("res://ui/interface.gd")
const NIGHT:=Color("081e1efa")
const KEYLINE:=Color("a4cfb955")
const WINDOW:=Rect2(0,0,1280,720)
const PRINT:=Rect2(144,68,992,558)
var manager
var ui:Interface
var areas:Dictionary={}
var hover:=""
var pressed:=""
var grip:=0
var grid:=false
var clean:=false
var pulse:=0.
var focus:=""

func setup(owner_ref):
	manager=owner_ref
	ui=manager.ui
	name="Viewfinder"
	ui.rect(self,0,0,1280,720)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_default_cursor_shape=CURSOR_DRAG
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_exited.connect(func():hover="";queue_redraw())

func _process(dt:float):
	if pulse>0.:
		pulse=maxf(0.,pulse-dt)
		queue_redraw()

func txt(copy:String,at:Vector2,width:float,px:int,font:Font,color:Color,align:=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(font,at,copy,align,width,px,color)

func box(rect:Rect2,color:Color,r:=10,border:=Color.TRANSPARENT,thickness:=1):
	var style:=ui.style(color,r)
	if border.a>0.:
		style.set_border_width_all(thickness)
		style.border_color=border
	draw_style_box(style,rect)

func action(id:String,word:String,area:Rect2,primary:=false,shortcut:="",enabled:=true):
	var lit:=hover==id and enabled
	var active:=id=="grid" and grid
	if enabled:areas[id]=area
	var bg:=Color.TRANSPARENT
	var ink:=ui.INK if enabled else ui.DIM
	if primary and enabled:
		ink=ui.ON_ACCENT
		bg=ui.CUE if pressed==id else Color("d7f6de") if lit else ui.GREEN
	elif pressed==id or lit or active:
		bg=ui.ACTIVE if pressed==id or active else ui.PALE
		ink=ui.GREEN
	box(area,bg,8,(ui.CREAM if primary else ui.GREEN) if focus==id else Color.TRANSPARENT,2)
	var start:=area.position
	var span:=area.size.x
	if shortcut:
		var w:=ui.mono.get_string_size(shortcut,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+16.
		var inset:=(span-w-ui.medium.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x-9.)*.5
		var corner:=start+Vector2(inset,(area.size.y-26.)*.5)
		box(Rect2(corner,Vector2(w,26)),Color.TRANSPARENT,5,Color("0c28267f") if primary else Color("c5d9cd80"))
		txt(shortcut,corner+Vector2(0,18),w,15,ui.mono,ink,HORIZONTAL_ALIGNMENT_CENTER)
		txt(word,Vector2(corner.x+w+9.,area.get_center().y+6.),span-w-inset-9.,17,ui.medium,ink)
	else:
		txt(word,start+Vector2(0,area.size.y*.5+6.),span,17,ui.medium,ink,HORIZONTAL_ALIGNMENT_CENTER)

func _draw():
	areas.clear()
	if manager.shot:
		_album()
		return
	if pulse>0.:draw_rect(WINDOW.grow(-3.),Color(ui.GREEN,pulse*2.),false,6.)
	if clean:return
	if grid:
		for n in [1.,2.]:
			var top:=Vector2(1280.*n/3.,0.)
			var left:=Vector2(0.,240.*n)
			_grid_line(top,top+Vector2(0,720))
			_grid_line(left,left+Vector2(1280,0))
	box(Rect2(25,24,229,42),NIGHT,9,KEYLINE)
	txt("2560 × 1440   ·   PNG",Vector2(25,51),229,17,ui.mono,ui.INK,HORIZONTAL_ALIGNMENT_CENTER)
	box(Rect2(1151,24,104,42),NIGHT,9,KEYLINE)
	txt("%.1f×"%manager._magnify,Vector2(1151,51),104,17,ui.mono,ui.GREEN,HORIZONTAL_ALIGNMENT_CENTER)
	box(Rect2(25,622,1230,74),NIGHT,13,KEYLINE)
	var copy:="Drag to turn   ·   Right-drag to pan" if manager.bench else "Drag to look   ·   Left / right for light"
	txt(copy,Vector2(46,654),297,16,ui.medium,ui.INK)
	txt("Wheel to zoom" if manager.bench else "Wheel to zoom    ·    R resets view",Vector2(46,678),297,16,ui.normal,ui.SUB)
	draw_line(Vector2(340,638),Vector2(340,680),KEYLINE,1.)
	if manager.bench:action("reset","Reset view",Rect2(356,635,171,48),false,"R")
	else:action("time",manager.ZONES[manager.tint]+"    ›",Rect2(356,635,171,48))
	action("grid","Grid on" if grid else "Grid off",Rect2(533,635,132,48),false,"G")
	action("take","Saving…" if manager.saving else "Take photo",Rect2(683,635,193,48),true,"Space")
	action("roll","Album   %02d"%manager.images.size(),Rect2(893,635,119,48))
	action("hide","Hide",Rect2(1020,635,104,48),false,"H")
	action("exit","Close",Rect2(1129,635,116,48),false,"F8")

func _grid_line(a:Vector2,b:Vector2):
	draw_line(a,b,Color("00141466"),2.5,true)
	draw_line(a,b,Color("fff9eb8f"),1.5,true)

func _album():
	draw_rect(WINDOW,Color("061b1afc"))
	if manager.archive:
		if clean:
			draw_texture_rect(manager.archive,WINDOW,false)
			return
		box(PRINT.grow(4.),ui.INK,3)
		draw_texture_rect(manager.archive,PRINT,false)
	else:
		txt("This photo is missing or unreadable.",Vector2(0,336),1280,23,ui.medium,ui.INK,HORIZONTAL_ALIGNMENT_CENTER)
		if clean:return
	var count:int=manager.images.size()
	var number:int=manager.images.find(manager.shot)+1
	var kind:="Workbench" if manager.shot.contains("Bench") else "Garage"
	var pinned:bool=manager.shot==manager.pinned
	txt("%s    ·    %02d of %02d"%[kind,number,count],Vector2(141,41),246,18,ui.medium,ui.INK)
	if pinned:txt("ON THE WALL",Vector2(934,41),206,14,ui.tracked,ui.GREEN,HORIZONTAL_ALIGNMENT_RIGHT)
	if count>1:
		action("prev","‹   Previous",Rect2(13,309,112,52))
		action("next","Next   ›",Rect2(1155,309,112,52))
	var caption:="Restore original print" if pinned else "Hang by the house keys"
	action("frame",caption,Rect2(141,645,242,48),true,"",manager.archive!=null)
	action("folder","Open folder",Rect2(402,645,183,48))
	action("hide","Full photo",Rect2(605,645,167,48),false,"H")
	action("back","Back to camera",Rect2(912,645,227,48),false,"Esc")

func at(pos:Vector2)->String:
	if clean:return ""
	for id in areas:
		if areas[id].has_point(pos):return id
	return ""

func invalidate(keep_paging:=false):
	# A camera click must not reach identically placed album controls or
	# apply to a different print when the mouse is released.
	areas.clear()
	hover=""
	if not keep_paging or focus not in ["prev","next"]:focus=""
	mouse_default_cursor_shape=CURSOR_ARROW if manager.shot else CURSOR_DRAG
	cancel()

func do_action(id:String):
	if manager.saving:return
	match id:
		"take":manager.capture()
		"roll":manager.browse()
		"prev":manager.step(-1)
		"next":manager.step(1)
		"frame":manager.hang()
		"folder":manager.reveal_folder()
		"hide":
			clean=not clean
			ui.note.hide()
			invalidate()
		"back":manager.back()
		"exit":manager.leave()
		"reset":manager.reset()
		"time":manager.lighting(1)
		"grid":
			grid=not grid
			manager.g.cues.play("toggle")
			queue_redraw()

func key(k:int):
	if manager.saving:return
	cancel()
	if k==KEY_TAB and areas:
		var order:=areas.keys()
		var i:=order.find(focus)
		if Input.is_key_pressed(KEY_SHIFT):i=i-1 if i>=0 else order.size()-1
		else:i+=1
		focus=order[posmod(i,order.size())]
		return
	if k in [KEY_ENTER,KEY_KP_ENTER] and areas.has(focus):
		do_action(focus)
		return
	focus=""
	if k==KEY_ESCAPE:
		if clean:do_action("hide")
		else:manager.back()
	elif k==KEY_H:do_action("hide")
	elif k==KEY_F8:do_action("exit")
	elif manager.shot:
		if k==KEY_LEFT:manager.step(-1)
		elif k==KEY_RIGHT:manager.step(1)
		elif k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:do_action("hide")
	else:
		if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:manager.capture()
		elif k==KEY_R:manager.reset()
		elif k==KEY_G:do_action("grid")
		elif k in [KEY_RIGHT,KEY_LEFT]:manager.lighting(-1 if k==KEY_LEFT else 1)

func cancel():
	grip=0
	pressed=""
	queue_redraw()

func _gui_input(e):
	if manager.saving or not manager.g.active_window or manager.g.mode!="photo":return
	if e is InputEventMouseMotion:
		hover=at(e.position)
		if grip:
			var mask:int=MOUSE_BUTTON_MASK_RIGHT if grip==MOUSE_BUTTON_RIGHT else MOUSE_BUTTON_MASK_LEFT
			if e.button_mask&mask:manager.drag(e.relative,grip==MOUSE_BUTTON_RIGHT)
			else:cancel()
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if hover else CURSOR_DRAG if not manager.shot else CURSOR_ARROW
		queue_redraw()
	elif e is InputEventMouseButton:
		var id:=at(e.position)
		var index:int=e.button_index
		if index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed and not pressed:manager.zoom(1 if index==MOUSE_BUTTON_WHEEL_UP else -1)
		elif index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if e.pressed:
				if pressed or grip:return
				focus=""
				if clean and manager.shot:do_action("hide")
				elif id and index==MOUSE_BUTTON_LEFT:pressed=id
				elif not id and not manager.shot:grip=index
			elif grip==index:grip=0
			elif index==MOUSE_BUTTON_LEFT and pressed:
				var selected:=pressed
				pressed=""
				if selected==id:do_action(id)
		if is_inside_tree():queue_redraw()
