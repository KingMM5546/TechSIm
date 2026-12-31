extends Control
## Keep a view of the room while the clock, requests and player stop.
const Route=preload("res://shop/route.gd")
const Interface=preload("res://ui/interface.gd")
var ui:Interface
var g
var rows:=[]
var rail:GradientTexture2D
var active:=0
var pos:=0.
var ready_to_draw:=false

func setup(game):
	g=game
	ui=g.ui
	mouse_filter=MOUSE_FILTER_IGNORE
	ui.modal.add_child(self)
	size=Vector2(1280.,720.)
	rail=GradientTexture2D.new()
	rail.gradient=Gradient.new()
	rail.gradient.offsets=PackedFloat32Array([0.,.27,.42,.71,1.])
	rail.gradient.colors=PackedColorArray([Color("071c1cfe"),Color("071c1cf9"),Color("071c1cd6"),Color("0715164c"),Color("02121355")])
	rail.width=512
	rail.height=1
	rail.fill_to=Vector2.RIGHT
	var d:Dictionary=g.d
	var day:=Route.weekday(d.day).to_upper()+"    ·    WEEK "+str(Route.week(d.day))
	var stamp:=ui.label(self,day,14,ui.GREEN,ui.tracked,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(stamp,78.,47.,580.,28.)
	var title:=ui.label(self,"Paused",44,ui.CREAM,ui.display_font,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(title,75.,72.,510.,67.)
	var saved:String="Saved on this computer" if not g.save_error else g.save_error
	var hint:=ui.label(self,saved,16,ui.SUB if not g.save_error else ui.RUST,ui.normal,HORIZONTAL_ALIGNMENT_LEFT)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.rect(hint,78.,136.,502.,49.)
	_item(g.back_label(),"Esc",g.navigate(g.walk,"resume"))
	_item("Planner and map","Tab",g.desk.board)
	if d.has("career"):_item("Career and travel","F4",g.career.open)
	_item("Photo mode and album","F8",g.photos.enter)
	if d.last:_item("Last Shop Slip","",g.navigate(g.counter.slip.bind(d.last,true,g.pause_page),"slip"))
	_item("Achievements",str(g.shop.achievements.count())+" / 50",g.navigate(g.front.awards,"notes"))
	_item("Controls and tips","F1",g.desk.controls)
	_item("Options","",g.navigate(g.desk.sound_page,"settings"))
	_item("Save and return to title","",g.navigate(g.return_home,"back"))
	_item("Save and quit","",g.quit_game)
	for i in rows.size():
		var b:Button=rows[i]
		b.position.y=192.+47.*i+(15. if i>=rows.size()-2 else 0.)
		b.focus_neighbor_top=b.get_path_to(rows[posmod(i-1,rows.size())])
		b.focus_neighbor_bottom=b.get_path_to(rows[(i+1)%rows.size()])
	var goal:String=g.goal()[1]
	var w:=412.
	var h:=ceilf(ui.medium.get_multiline_string_size(goal,HORIZONTAL_ALIGNMENT_LEFT,w-43.,18).y)+71.
	var note:=ui.plate(self,1214.-w,655.-h,w,h,Color("071e1de8"),11)
	var balance:String=g.shop.clock_text()+"    ·    "+g.cash(d.cents)
	if g.shop.rent_due():balance+="    ·    Rent due"
	var money:=ui.label(note,balance,16,ui.GREEN,ui.medium,HORIZONTAL_ALIGNMENT_LEFT)
	ui.rect(money,21.,13.,w-41.,27.)
	var text:=ui.label(note,"",18,ui.INK,ui.medium,HORIZONTAL_ALIGNMENT_LEFT)
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.rect(text,21.,43.,w-43.,h-59.)
	text.text=goal
	ui.first=rows[0]
	ui.first.grab_focus()
	pos=rows[0].position.y
	ready_to_draw=true
	queue_redraw()

func _item(copy:String,shortcut:String,fn:Callable):
	var b:=Button.new()
	var i:=rows.size()
	rows.append(b)
	b.text=copy
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(fn)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	add_child(b)
	ui.rect(b,76.,0.,424.,46.)
	b.add_theme_font_override("font",ui.medium)
	b.add_theme_font_size_override("font_size",21)
	for key in ["normal","focus","hover","pressed"]:
		var style:=ui.style(Color.TRANSPARENT,7)
		style.content_margin_left=16.
		b.add_theme_stylebox_override(key,style)
	for key in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		b.add_theme_color_override(key,ui.GREEN if key!="font_color" else ui.CREAM)
	var keycap:=ui.label(b,shortcut,16,ui.SUB,ui.medium,HORIZONTAL_ALIGNMENT_RIGHT)
	ui.rect(keycap,311.,0.,94.,46.)
	b.focus_entered.connect(_select.bind(i))
	b.mouse_entered.connect(b.grab_focus)

func _select(i:int):
	active=i
	set_process(true)
	queue_redraw()

func _process(dt:float):
	if not ready_to_draw:return
	var target:float=rows[active].position.y
	pos=lerpf(pos,target,1.-exp(-dt*30.))
	if g.reduced or absf(target-pos)<.6:
		pos=target
		set_process(false)
	queue_redraw()

func _draw():
	if not ready_to_draw:return
	draw_texture_rect(rail,Rect2(0.,0.,1280.,720.),false)
	draw_style_box(ui.style(Color("295149bd"),8),Rect2(76.,pos,424.,46.))
	draw_style_box(ui.style(ui.GREEN,2),Rect2(76.,pos+10.,3.,26.))
	var cut:float=rows[rows.size()-2].position.y-11.
	draw_line(Vector2(78.,cut),Vector2(487.,cut),Color("bddaca46"),1.,true)

