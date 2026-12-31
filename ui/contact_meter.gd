extends Control
## The removable fixture exposes two contacts for a single spot check.
## Selecting a range and attempting a sweep never alters the component.
const A=Vector2(309,60)
const B=Vector2(422,60)
const INK=Color("081e1d")
const TEAL=Color("315952")
const MINT=Color("a3efca")
const MUTED=Color("a0c4b4")
const WHITE=Color("fff5d7")
const AMBER=Color("ffca7a")
const RED=Color("fa9179")
const GOLD=Color("d69a4b")
var g
var ui
var meter:="− − −"
var advice:="Choose a range, then drag from A to B."
var mode:=""
var origin:=-1
var pos:=Vector2.ZERO
var hover:=-1
var done:=false
var caution:=false
var signal_left:=0.
var plate:StyleBoxFlat
var screen:StyleBoxFlat
signal measured(which:String,forward:bool)

func setup(game):
	g=game
	ui=g.ui
	mouse_filter=MOUSE_FILTER_STOP
	custom_minimum_size=Vector2(0,132)
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	plate=ui.style(Color("153c35"),11)
	screen=ui.style(INK,6)
	mouse_exited.connect(func():hover=-1;queue_redraw())

func _type(x:float,y:float,text:String,px:int,col:Color,font:Font=null,w:=420.):
	draw_string(font if font else ui.mono,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,w,px,col)

func _terminal(p:Vector2,label:String,hot:bool):
	draw_circle(p+Vector2(1,3),24.,Color("081c1a99"),true,-1,true)
	if hot:draw_arc(p,25.,0.,TAU,80,AMBER if origin!=-1 else MINT,2.,true)
	draw_circle(p,21.,INK,true,-1,true)
	draw_circle(p,18.,GOLD,true,-1,true)
	draw_circle(p,15.,Color("945c37"),true,-1,true)
	draw_arc(p,16.,-2.76,-.06,22,WHITE,2.4,true)
	draw_circle(p,12.,Color("ffd783"),true,-1,true)
	draw_circle(p,6.,INK,true,-1,true)
	draw_circle(p+Vector2(1,1),3.,Color("504a35"),true,-1,true)
	if done:
		draw_circle(p,5.,MINT,true,-1,true)
		draw_arc(p,24.+(1.-signal_left)*9.,0.,TAU,70,Color(MINT,signal_left*.8),2.,true)
	_type(p.x-5,p.y-29,label,16,MINT if done else WHITE)

func _draw():
	draw_style_box(plate,Rect2(Vector2.ZERO,size))
	draw_style_box(screen,Rect2(12,11,242,78))
	_type(24,32,"CONTACTS   /   "+(mode if mode else "RANGE"),14,MUTED)
	_type(23,66,meter,29,MINT if done and not caution else AMBER if caution else WHITE)
	for i in 6:draw_line(Vector2(269,18+i*12),Vector2(274,18+i*12),TEAL,2)
	for dy in [-7,0,7]:
		draw_line(A+Vector2(18,dy),B+Vector2(-18,dy),TEAL,2.)
	draw_line(A,B,MINT if done else Color("946f42"),3.,true)
	if origin>=0:
		var start:=A if origin==0 else B
		var target:=pos.clamp(Vector2(278,15),size-Vector2(20,32))
		draw_line(start,target,AMBER,4.,true)
		draw_circle(target,6.,WHITE,true,-1.,true)
	_terminal(A,"A",hover==0 or origin==0)
	_terminal(B,"B",hover==1 or origin==1)
	draw_line(Vector2(13,96),Vector2(size.x-13,96),TEAL,1.)
	_type(16,119,advice,16,RED if caution else WHITE,ui.heavy,size.x-29)

func _process(delta):
	if signal_left>0.:
		signal_left=maxf(0.,signal_left-delta*2.6)
		queue_redraw()

func set_mode(next:String):
	mode=next
	origin=-1
	done=false
	caution=false
	advice="Drag from contact A to B."
	meter="− − −"
	queue_redraw()

func read(text:String,comment:String,warn:=false,ok:=true):
	meter=text
	advice=comment
	done=ok
	caution=warn
	signal_left=0. if g.reduced or not ok else 1.
	queue_redraw()

func _hit(p:Vector2)->int:
	return 0 if p.distance_to(A)<32. else 1 if p.distance_to(B)<32. else -1

func _gui_input(e):
	if e is InputEventMouseMotion:
		pos=e.position
		hover=_hit(pos)
		queue_redraw()
		return
	if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT:return
	accept_event()
	pos=e.position
	var end:=_hit(pos)
	if e.pressed:
		origin=end
		if origin<0:return
		if not mode:
			read("− − −","Choose Ω or diode first.",true,false)
			origin=-1
			return
		done=false
		caution=false
		meter="· · ·"
		advice="Release on the other contact."
		g.cues.play("toggle")
	elif origin!=-1:
		var start:=origin
		origin=-1
		if end<0 or start==end:read("− − −","Keep both ends of the fixture in the path.",true,false)
		else:measured.emit(mode,start==0)
	queue_redraw()
