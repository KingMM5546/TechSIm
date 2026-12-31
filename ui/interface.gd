extends CanvasLayer

const Art=preload("res://ui/artwork.gd")
# After Hours. Shared functional roles for panels, menus and the bench.
const INK:=Color("fff9eb")
const DEEP:=Color("081f1f")
const SUB:=Color("bed2c9")
const CREAM:=INK
const MINT:=Color("c8e6d4")
const HONEY:=Color("ccf4d2")
const GREEN:=Color("b9edce")
const PALE:=Color("193936")
const RUST:=Color("ffb291")
const SURFACE:=Color("0c2524f9")
const EDGE:=Color("365551")
const ACTIVE:=Color("29554b")
const ON_ACCENT:=Color("0b241f")
const DIM:=Color("86a29a")
const CUE:=Color("9cd9ba")

var normal := SystemFont.new()
var medium:=SystemFont.new()
var tracked:=FontVariation.new()
var heavy := SystemFont.new()
var mono := SystemFont.new()
var hud:Control
var modal:Control
var body:VBoxContainer
var paper:=preload("res://ui/paper_hud.gd").new()
var scroll:ScrollContainer
var side_view:=0
var note:Panel
var result:Label
var remaining := 0.0
var first:Button
var board:PanelContainer
var display_font:=SystemFont.new()
var marker:=Control.new()
var compass:=Control.new()
var edge:=0
var goal_bearing:=0.
var target_here:=false
var destination_name:=""
var at_counter:=false
var pointing:=Vector2.ZERO
var target_range:=0.
var tray_icon:=false
var working:=false
var prompt_open:=false
var reduced:=false
var pinned:=""
var portrait_mask:=ShaderMaterial.new()

func _ready():
	portrait_mask.shader=preload("res://ui/portrait.gdshader")
	display_font.font_names = ["Rockwell","Georgia","Cambria"]
	display_font.font_weight=700
	normal.font_names = ["Segoe UI","Arial"]
	heavy.font_names = normal.font_names
	heavy.font_weight = 700
	medium.font_names=normal.font_names
	medium.font_weight=600
	tracked.base_font=medium
	tracked.spacing_glyph=2
	mono.font_names = ["Consolas","Courier New"]
	mono.font_weight = 700
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	hud.add_child(paper)
	paper.setup(self)
	for a in [marker,compass]:
		hud.add_child(a)
		a.mouse_filter=Control.MOUSE_FILTER_IGNORE
		rect(a,0,0,1280,720)
	marker.draw.connect(_reticle)
	compass.draw.connect(_compass)
	note = plate(self,244,74,792,40,DEEP)
	result = label(note,"",16,CREAM,heavy)
	rect(result,16,0,760,40)
	result.clip_text=true
	result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.hide()
	hud.hide()

func rect(node:Control,x,y,w,h):
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)

func style(color:Color,radius:=10,pad:=0)->StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s

func plate(parent:Node,x,y,w,h,color:Color,radius:=10)->Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",style(color,radius))
	parent.add_child(p)
	rect(p,x,y,w,h)
	return p

func label(parent:Node,copy:String,px:int,color:Color,font:Font,align:=HORIZONTAL_ALIGNMENT_CENTER)->Label:
	var l := Label.new()
	l.text = copy
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func show_hud(work:bool):
	clear()
	hud.show()
	working=work
	compass.visible=not work
	marker.visible=not work
	paper.hover=""
	paper.queue_redraw()
	move_child(note,-1)

func clear():
	if is_instance_valid(modal):
		remove_child(modal)
		modal.queue_free()
		modal = null
	first = null
	note.hide()
	hud.hide()

func page(kicker:String,heading:String,side:=1,wide:=440):
	clear()
	side_view=side
	modal = Control.new()
	add_child(modal)
	rect(modal,0,0,1280,720)
	plate(modal,0,0,1280,720,Color("04131348") if side else Color("0413139b"),0)
	var center := CenterContainer.new()
	modal.add_child(center)
	var x := 42 if side < 0 else (1238-wide if side > 0 else (1280-wide)/2)
	rect(center,x,0,wide,720)
	board = PanelContainer.new()
	var sheet:=style(SURFACE,16,24)
	sheet.set_border_width_all(1)
	sheet.border_color=Color("94c9ab4c")
	sheet.shadow_size=16
	sheet.shadow_color=Color("02111154")
	board.add_theme_stylebox_override("panel",sheet)
	board.custom_minimum_size.x = wide
	center.add_child(board)
	scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus=true
	board.add_child(scroll)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	body.minimum_size_changed.connect(_resize_sheet)
	var section:=line(kicker.to_upper().replace("    /    ","   ·   "),14,GREEN,medium)
	section.name="Section"
	var text:=line(heading,30,INK,display_font)
	text.name="Title"
	for key in ["scroll","scroll_focus"]:
		scroll.get_v_scroll_bar().add_theme_stylebox_override(key,style(DEEP,3,4))
	for key in ["grabber","grabber_highlight","grabber_pressed"]:
		scroll.get_v_scroll_bar().add_theme_stylebox_override(key,style(EDGE if key=="grabber" else CUE,4,4))
	move_child(note,-1)

func _resize_sheet():
	if not is_instance_valid(scroll) or not is_instance_valid(body) or not scroll.is_inside_tree(): return
	scroll.custom_minimum_size.y=clampf(body.get_combined_minimum_size().y+4.,40.,600.)

func line(copy:String,px:=17,color:=SUB,font:Font=null)->Label:
	var l := label(body,copy,px,color,font if font else normal,HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func rule():
	var bar := ColorRect.new()
	bar.color = EDGE
	bar.custom_minimum_size.y = 1
	body.add_child(bar)

func pair(left:String,value:String,emphasis:=false):
	var row := HBoxContainer.new()
	body.add_child(row)
	var l := label(row,left,20 if emphasis else 16,INK if emphasis else SUB,heavy if emphasis else normal,HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var r:=label(row,value,19 if emphasis else 16,GREEN,heavy if emphasis else mono,HORIZONTAL_ALIGNMENT_RIGHT)
	if r.get_theme_font("font").get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>260.:
		r.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		r.custom_minimum_size.x=243

func decorate(b:Button,primary:=false,px:=17):
	b.mouse_default_cursor_shape=Control.CURSOR_ARROW if b.disabled else Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",medium)
	b.add_theme_font_size_override("font_size",px)
	for k in ["font_color","font_focus_color"]:
		b.add_theme_color_override(k,ON_ACCENT if primary else INK)
	for k in ["font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(k,ON_ACCENT if primary else GREEN)
	b.add_theme_color_override("font_disabled_color",DIM)
	for key in ["normal","hover","pressed","disabled"]:
		var color:Color={
			"normal":GREEN if primary else PALE,
			"hover":Color("d7f6de") if primary else ACTIVE,
			"pressed":CUE if primary else Color("214740"),
			"disabled":Color("152f2e")
		}[key]
		var shape:=style(color,8,5)
		b.add_theme_stylebox_override(key,shape)
	var focus:=style(Color.TRANSPARENT,8)
	focus.set_border_width_all(2)
	focus.border_color=CREAM if primary else GREEN
	focus.set_expand_margin_all(0)
	b.add_theme_stylebox_override("focus",focus)

func action(copy:String,fn:Callable,primary:=true,enabled:=true)->Button:
	var b:=Button.new()
	body.add_child(b)
	b.text=copy
	b.clip_text=true
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	b.expand_icon=true
	b.custom_minimum_size.y=44
	b.disabled=not enabled
	decorate(b,primary)
	if fn.is_valid(): b.pressed.connect(fn)
	if not first and enabled:
		first=b
		first.grab_focus()
	return b

func toast(copy:String,ok:=true):
	# Set text first. A Godot Label can retain its previous intrinsic minimum
	# width if it is resized while it still contains a longer message.
	if copy.is_empty(): return
	var cap:=568. if hud.visible else 704.
	if is_instance_valid(modal) and side_view!=0: cap=519.
	var span:=clampf(heavy.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+46.,150.,cap)
	var h:=maxf(40.,heavy.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_CENTER,span-32.,16).y+19.)
	result.text=copy
	result.position=Vector2(16,0)
	result.size=Vector2(span-32.,h)
	note.size=Vector2(span,h)
	note.position=Vector2((1280.-span)*.5,91. if hud.visible and not working else 21.)
	if is_instance_valid(modal) and modal.name=="Business":note.position.y=714.-h
	if is_instance_valid(modal) and side_view: note.position.x=24. if side_view>0 else 1256.-span
	var box:=style(Color("0a2222f5"),9)
	box.border_color=GREEN if ok else RUST
	box.border_width_left=4
	result.add_theme_color_override("font_color",CREAM if ok else RUST)
	box.shadow_size=5
	box.shadow_color=Color("00000039")
	note.add_theme_stylebox_override("panel",box)
	remaining=clampf(1.55+copy.length()*.034,2.25,5.3) if ok else 4.3
	note.show()
	if is_inside_tree(): move_child(note,-1)

func _process(delta):
	if note.visible:
		remaining -= delta
		if remaining <= 0:
			note.hide()

func slim(copy:String,fn:Callable,primary:=false,enabled:=true)->Button:
	var b:=action(copy,fn,primary,enabled)
	b.custom_minimum_size.y=38
	b.add_theme_font_size_override("font_size",16)
	return b

func _reticle():
	marker.draw_circle(Vector2(640,360),3.3,Color("17312e94"))
	marker.draw_circle(Vector2(640,360),2.15,Color("fff6da"))
	if prompt_open:
		marker.draw_arc(Vector2(640,360),9.,0.,TAU,32,GREEN,1.76,true)

func point_to(room,station:String,here:String,name_id:String):
	var is_open:bool=here!=""
	if prompt_open!=is_open:
		prompt_open=is_open
		marker.queue_redraw()
	compass.visible=station!=""
	if not station: return
	target_here=station==here
	var v:Vector2=room._offset(station)
	goal_bearing=room._bearing(v)
	destination_name=name_id
	at_counter=station in ["pickup","intake","rent","delivery"]
	target_range=v.length()
	var center:Vector2=room.waypoint(station)
	var spot:=Vector3(center.x,{"phone":1.18,"bench":1.446,"sofa":1.33,"shelf":1.958,"door":1.49}.get(station,.83),center.y)
	var pos:Vector2=room.camera.unproject_position(spot)
	var show_point:bool=not room.camera.is_position_behind(spot) and Rect2(65,123,1150,445).has_point(pos)
	edge=0 if show_point else (1 if goal_bearing>0. else -1)
	pointing=pos if show_point else Vector2(1240 if edge>0 else 40,360)
	compass.queue_redraw()

func _compass():
	if target_here or (target_range<1.72 and destination_name): return
	var p:=pointing.round()
	if edge:
		compass.draw_circle(p,17.,Color("102d2ca1"))
		for q in [-1,1]:
			compass.draw_line(p+Vector2(-3*edge,q*6),p+Vector2(4*edge,0),HONEY,3.,true)
	elif not destination_name:
		# The task names the destination. Point just above the physical
		# sign so the player can still read both service lanes.
		var tip:=p-Vector2(0,4)
		var mark:=PackedVector2Array([tip+Vector2(-8,-7),tip,tip+Vector2(8,-7)])
		compass.draw_polyline(mark,DEEP,7.,true)
		compass.draw_polyline(mark,HONEY,3.,true)
	else:
		var tag_width:=heavy.get_string_size(destination_name,HORIZONTAL_ALIGNMENT_CENTER,-1,15).x+28.
		var sign_y:=1 if at_counter and p.y<513. else -1
		var ctr:=Vector2(clampf(p.x,24.+tag_width*.5,1256.-tag_width*.5),p.y+22.*sign_y)
		compass.draw_style_box(style(Color("132d2ce5"),6),Rect2(ctr-Vector2(.5*tag_width,15),Vector2(tag_width,29)))
		compass.draw_string(heavy,ctr+Vector2(-tag_width*.5,5),destination_name,HORIZONTAL_ALIGNMENT_CENTER,tag_width,15,HONEY)
		compass.draw_colored_polygon(PackedVector2Array([p+Vector2(-5,6*sign_y),p+Vector2(5,6*sign_y),p+Vector2(0,-sign_y)]),HONEY)

func backdrop(id:String,side:=0):
	var art:=Art.new()
	art.attach(self,id,side)

func fullscreen()->Control:
	clear()
	side_view=0
	modal=Control.new()
	add_child(modal)
	rect(modal,0,0,1280,720)
	move_child(note,-1)
	return modal

func row() -> HBoxContainer:
	var bar:=HBoxContainer.new()
	body.add_child(bar)
	bar.add_theme_constant_override("separation",9)
	return bar

func small_button(bar:Container,copy:String,fn:Callable,primary:=false,enabled:=true) -> Button:
	var b:=slim(copy,fn,primary,enabled)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.reparent(bar,false)
	if first==b: b.grab_focus()
	return b

func text_block(parent:Node,copy:String,px:int,col:Color,font:Font) -> Label:
	var node:=label(parent,copy,px,col,font,HORIZONTAL_ALIGNMENT_LEFT)
	node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return node

func card(parent:Node,bg:Color,pad:=14) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",style(bg,9,pad))
	parent.add_child(panel)
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",6)
	panel.add_child(stack)
	return stack

func quote(who:String,copy:String,actor:=""):
	var section:=card(body,PALE,12)
	var name_id:String=who.get_slice(" ",0) if actor.is_empty() else actor
	var photo_path:="res://garage/portraits/"+name_id.to_lower()+".png"
	if name_id.is_valid_identifier() and ResourceLoader.exists(photo_path):
		var wrap:=HBoxContainer.new()
		wrap.add_theme_constant_override("separation",12)
		section.add_child(wrap)
		var photo:=TextureRect.new()
		photo.texture=load(photo_path)
		photo.custom_minimum_size=Vector2(65,65)
		photo.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		photo.material=portrait_mask
		photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
		wrap.add_child(photo)
		section=VBoxContainer.new()
		section.alignment=BoxContainer.ALIGNMENT_CENTER
		section.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		wrap.add_child(section)
	text_block(section,who.to_upper(),14,GREEN,mono)
	text_block(section,"“"+copy+"”",17,INK,normal)

func picture(parent:Node,kind:String,w:int,h:int) -> TextureRect:
	var icon:=TextureRect.new()
	icon.custom_minimum_size=Vector2(w,h)
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var path:="res://ui/device_pics/"+kind+".png"
	if ResourceLoader.exists(path): icon.texture=load(path)
	else: icon.texture=preload("res://ui/mark.svg")
	parent.add_child(icon)
	return icon

func device(kind:String,name_id:String,second:String,extra:=""):
	var product:=card(body,PALE)
	var bar:=HBoxContainer.new()
	bar.add_theme_constant_override("separation",15)
	product.add_child(bar)
	picture(bar,kind,134,82)
	var stack:=VBoxContainer.new()
	stack.alignment=BoxContainer.ALIGNMENT_CENTER
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.add_child(stack)
	text_block(stack,name_id,20,CREAM,display_font)
	text_block(stack,second,16,HONEY,heavy)
	if extra: text_block(stack,extra,15,MINT,normal)
