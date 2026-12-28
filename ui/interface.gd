extends CanvasLayer

const INK := Color("153636")
const DEEP := Color("0e2c2cf5")
const SUB := Color("48625d")
const CREAM := Color("fff9eb")
const MINT := Color("badbd0")
const HONEY := Color("ffca70")
const GREEN := Color("116453")
const PALE := Color("e4ecdf")
const RUST := Color("964321")

var normal := SystemFont.new()
var heavy := SystemFont.new()
var mono := SystemFont.new()
var hud:Control
var modal:Control
var body:VBoxContainer
var title:Label
var middle:Label
var right:Label
var destination:Label
var prompt:Label
var cross:Label
var bench_bar:Control
var task:Label
var legend:Label
var hover:Label
var note:Panel
var result:Label
var remaining := 0.0
var first:Button
var board:PanelContainer

func _ready():
	normal.font_names = ["Segoe UI","Arial"]
	heavy.font_names = normal.font_names
	heavy.font_weight = 700
	mono.font_names = ["Consolas","Courier New"]
	mono.font_weight = 700
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	title = tag(18,16,391,50,18,CREAM)
	middle = tag(421,16,438,50,17,HONEY)
	right = tag(871,16,391,50,18,CREAM)
	cross = label(hud,"+",28,CREAM,heavy)
	cross.add_theme_color_override("font_outline_color",INK)
	cross.add_theme_constant_override("outline_size",5)
	rect(cross,615,335,50,50)
	destination = tag(18,626,670,76,18,CREAM)
	prompt = tag(704,626,558,76,18,HONEY)
	bench_bar = plate(hud,0,606,1280,114,INK,0)
	task = label(bench_bar,"",19,CREAM,heavy)
	rect(task,18,5,1244,39)
	legend = label(bench_bar,"",16,MINT,normal)
	rect(legend,18,42,1244,30)
	hover = label(bench_bar,"",16,HONEY,mono)
	rect(hover,18,73,1244,36)
	note = plate(self,180,83,920,47,GREEN)
	result = label(note,"",17,CREAM,heavy)
	rect(result,8,0,904,47)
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

func tag(x,y,w,h,px,color)->Label:
	var p := plate(hud,x,y,w,h,DEEP)
	var l := label(p,"",px,color,heavy)
	rect(l,10,0,w-20,h)
	return l

func fit(l:Label,copy:String,px:=18):
	if l.text == copy:
		return
	l.text = copy
	var font := l.get_theme_font("font")
	var available:float = l.get_parent().size.x - 24.0
	while px > 13 and font.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > available:
		px -= 1
	l.add_theme_font_size_override("font_size",px)

func show_hud(work:bool):
	clear()
	hud.show()
	bench_bar.visible = work
	cross.visible = not work
	destination.get_parent().visible = not work
	prompt.get_parent().visible = not work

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
	modal = Control.new()
	add_child(modal)
	rect(modal,0,0,1280,720)
	plate(modal,0,0,1280,720,Color("071f2045") if side else Color("071f208a"),0)
	var center := CenterContainer.new()
	modal.add_child(center)
	var x := 42 if side < 0 else (1238-wide if side > 0 else (1280-wide)/2)
	rect(center,x,0,wide,720)
	board = PanelContainer.new()
	var paper := style(CREAM,16,26)
	paper.border_width_top = 6
	paper.border_color = HONEY
	paper.shadow_size = 16
	paper.shadow_color = Color("00000040")
	board.add_theme_stylebox_override("panel",paper)
	board.custom_minimum_size.x = wide
	center.add_child(board)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	board.add_child(body)
	line(kicker.to_upper(),15,RUST,mono)
	line(heading,32,INK,heavy)
	move_child(note,-1)

func line(copy:String,px:=17,color:=SUB,font:Font=null)->Label:
	var l := label(body,copy,px,color,font if font else normal,HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func rule():
	var bar := ColorRect.new()
	bar.color = Color("cdd7c9")
	bar.custom_minimum_size.y = 2
	body.add_child(bar)

func pair(left:String,value:String,emphasis:=false):
	var row := HBoxContainer.new()
	body.add_child(row)
	var l := label(row,left,20 if emphasis else 16,INK if emphasis else SUB,heavy if emphasis else normal,HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label(row,value,20 if emphasis else 16,GREEN,heavy if emphasis else mono)

func action(copy:String,fn:Callable,primary:=true,enabled:=true)->Button:
	var b := Button.new()
	body.add_child(b)
	b.text = copy
	b.custom_minimum_size.y = 44
	b.disabled = not enabled
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	b.add_theme_font_override("font",heavy)
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_color_override("font_color",CREAM if primary else INK)
	b.add_theme_color_override("font_focus_color",CREAM if primary else INK)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_color_override("font_disabled_color",SUB)
	b.add_theme_stylebox_override("normal",style(GREEN if primary else PALE,7,4))
	b.add_theme_stylebox_override("hover",style(HONEY,7,4))
	b.add_theme_stylebox_override("pressed",style(Color("eaae50"),7,4))
	b.add_theme_stylebox_override("disabled",style(Color("eee9dc"),7,4))
	var outline := style(Color.TRANSPARENT,9)
	outline.set_border_width_all(2)
	outline.border_color = Color("cb7824")
	outline.set_expand_margin_all(3)
	b.add_theme_stylebox_override("focus",outline)
	b.pressed.connect(fn)
	if not first and enabled:
		first = b
		first.grab_focus()
	return b

func toast(copy:String,ok:=true):
	note.add_theme_stylebox_override("panel",style(GREEN if ok else RUST))
	fit(result,copy,17)
	remaining = 3.3
	note.show()

func _process(delta):
	if note.visible:
		remaining -= delta
		if remaining <= 0:
			note.hide()
