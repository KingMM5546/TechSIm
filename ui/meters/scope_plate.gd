extends Control
## Common faceplate primitives for the dual-channel service instrument.
## The jacks and patch cords also define the live pointer targets.
const BRASS=Color("ffc766")
const JADE=Color("62e1c4")
const TEAL=Color("135d50")
const DARK=Color("103431")
const PALE=Color("fff4d9")
const TEXT=Color("d5ebd6")
const GLASS=Color("051819")
const BLACK=Color("071d1c")
const FOG=Color("94bcb2")
const SMOKE=Color("355e56")
const BTN=Color("e8ecdb")
const CHANNELS=[BRASS,JADE]
const LEADS=[Color("da722c"),Color("149683")]
const TRIG=Color("fea281")
const CENTERS=[Vector2(936,265),Vector2(1059,265),Vector2(1181,265)]
const ORIGIN=[Vector2(96,584),Vector2(96,648)]
const GRID=Rect2(80,128,736,296)
const PLUG=Vector2(218,595)
const SPACING=110.
var g
var ui
const Acquisition=preload("res://bench/sweep.gd")
var electrical:Acquisition
var entry:Dictionary={}
var hot:=""
var down:=""
var focus_control:=""
var grip:=-1
var draw_pos:=Vector2.ZERO
var dragging_lead:=-1
var theme_cache:={}
var metric_errors:=[]

func box(r:Rect2,paint:Color,corner:=9):
	var code:=paint.to_rgba32()*32+corner
	if not theme_cache.has(code):
		if theme_cache.size()>128:theme_cache.clear()
		theme_cache[code]=ui.style(paint,corner)
	draw_style_box(theme_cache[code],r)

func bar(x:float,y:float,w:float,h:float,paint:Color,corner:=8):
	box(Rect2(x,y,w,h),paint,corner)

func led(p:Vector2,col:Color,glow:=true):
	draw_circle(p,7.5,Color("0000005f"),true,-1,true)
	if glow:draw_circle(p,9.,Color(col,.13),true,-1,true)
	draw_circle(p,5.5,col,true,-1,true)
	draw_circle(p+Vector2(-1.8,-1.6),1.6,Color("ffffff90"),true,-1,true)

func mark(text:String,x:float,y:float,width:float,px:int,face:Font,col:Color,align:=HORIZONTAL_ALIGNMENT_LEFT):
	var size_px:=px
	while size_px>13 and face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>width:
		size_px-=1
	if face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>width+1. and not text in metric_errors:
		metric_errors.append(text)
	draw_string(face,Vector2(x,y),text,align,width,size_px,col)

func mono(text:String,x:float,y:float,width:float,col:Color,px:=16,align:=HORIZONTAL_ALIGNMENT_LEFT):
	mark(text,x,y,width,px,ui.mono,col,align)

func center(text:String,point:Vector2,width:float,col:Color,px:=16):
	mono(text,point.x-width*.5,point.y,width,col,px,HORIZONTAL_ALIGNMENT_CENTER)

func button(id:String,caption:String,r:Rect2,selected:=false,dark:=false,px:=17):
	entry[id]=r
	var hot_now:=id==hot or id==focus_control
	var high:=TEAL if selected else BTN
	var ink:Color=PALE if selected else DARK
	if dark:
		high=BRASS if selected else Color("224a44")
		ink=DARK if selected else PALE
	if hot_now: high=high.lerp(Color("54aa8b") if not dark else Color("ffcf70"),.27)
	var lower:=r
	lower.position.y+=2.
	box(lower,Color("06161688"),7)
	var pressed:=id==down and hot_now
	if pressed:r.position.y+=2.
	box(r,high,7)
	if not pressed:draw_line(r.position+Vector2(7,1),r.position+Vector2(r.size.x-7,1),Color("ffffff39"),1.)
	mark(caption,r.position.x+6.,r.get_center().y+6.,r.size.x-12.,px,ui.heavy,ink,HORIZONTAL_ALIGNMENT_CENTER)

func retaining_screw(point:Vector2):
	draw_circle(point,7.5,Color("01141497"),true,-1,true)
	draw_circle(point+Vector2(0,-.7),5.6,Color("8f9989"),true,-1,true)
	draw_arc(point,5.2,3.9,5.29,10,Color("dedeca"),1.3,true)
	for i in 2:
		var v:=Vector2(3.6,0.).rotated(.2+float(i)*PI*.5+point.x*.0134)
		draw_line(point-v,point+v,Color("344239"),1.75,true)

func dial(index:int,caption:String,value:String):
	var p:Vector2=CENTERS[index]
	var id:="dial"+str(index)
	var lit:=id==hot or focus_control==id or grip==index
	entry[id]=Rect2(p-Vector2(57,60),Vector2(114,145))
	var notch:float=float(electrical.position(index))/electrical.last(index)
	var accent:=TRIG if index==2 else BRASS if index==0 else JADE
	center(caption,p+Vector2(0.,-54.),108,DARK,15)
	draw_circle(p+Vector2(2,4),35.,Color("152d2930"),true,-1,true)
	draw_circle(p+Vector2(0,1),34.,Color("122e2c"),true,-1,true)
	for n in 21:
		var unit:=Vector2.UP.rotated((float(n)/20.-.5)*4.6)
		draw_line(p+unit*(36.5 if n%5 else 35.5),p+unit*(40 if n%5 else 43),TEAL if lit else SMOKE,1.2 if n%5 else 2.3,true)
	draw_arc(p,32.1,3.28,6.03,40,Color("67978d"),2.9,true)
	for i in 42:
		var unit:=Vector2.UP.rotated(float(i)/42.*TAU)
		draw_line(p+unit*26.,p+unit*31.,Color("97bba870"),1.4,true)
	draw_circle(p,26.3,Color("44635a"),true,-1,true)
	draw_circle(p,24.8,Color("253d3a"),true,-1,true)
	draw_arc(p,21,3.43,5.94,28,Color("78968794"),1.4,true)
	var d:=Vector2.UP.rotated((notch-.5)*4.6)
	draw_line(p+d*11,p+d*29,accent,4.,true)
	draw_circle(p+d*14.5,2.,accent,true,-1,true)
	draw_arc(p,8,0.,TAU,24,Color("000d0f80"),1.,true)
	if lit:draw_arc(p,46,2.42,7.,60,TEAL,2,true)
	bar(p.x-49,p.y+42,98,31,GLASS,5)
	center(value,p+Vector2(0,63),92,accent,17)

func jack_point(i:int)->Vector2:
	return PLUG+Vector2(i*SPACING,0)

func metal(p:Vector2,fill:Color,lit:bool):
	if lit:draw_circle(p,24.5,Color(fill,.24),true,-1,true)
	draw_circle(p+Vector2(1,2),18.,Color("000d0d88"),true,-1,true)
	draw_circle(p,17.,fill if lit else Color("678f7d"),true,-1,true)
	draw_circle(p,14.5,Color("1d3331"),true,-1,true)
	draw_arc(p,12.9,0.,TAU,50,Color("b7a578"),2.5,true)
	draw_arc(p,13,3.14,5.9,28,Color("ffe8ba"),1.5,true)
	draw_circle(p,9.4,Color("061717"),true,-1,true)
	draw_arc(p,7.5,.26,2.9,29,Color("8d7b5e"),1.35,true)

func center_pin(channel:int)->Vector2:
	var j:int=electrical.jack[channel]
	return jack_point(j)+Vector2((-9. if not channel else 9.) if j==electrical.jack[1-channel] else 0.,0.)

func cable(channel:int,a:Vector2,b:Vector2):
	var width:=maxf(60.,absf(a.x-b.x))
	var kappa:=.3*width
	var y0:=minf(693.,a.y+115.)
	var y1:=minf(698.,b.y+111.)
	if dragging_lead==channel:
		y1=b.y+54.
	if channel==1:y1-=20.
	var trace:=PackedVector2Array()
	for i in 49:
		trace.push_back(a.bezier_interpolate(Vector2(a.x+kappa*.42,y0),Vector2(b.x-25.,y1),b,float(i)/48.))
	var top:=trace*Transform2D(0.,Vector2(0.,1.45))
	var shade:=trace*Transform2D(0.,Vector2(-2.5,-3.3))
	draw_polyline(shade,Color("000d0e59"),11.,true)
	draw_polyline(trace,Color("091b19"),10.,true)
	draw_polyline(trace,LEADS[channel],7.5,true)
	draw_polyline(top,CHANNELS[channel],1.25,true)
	for end_point in [a,b]:
		draw_circle(end_point,10.5,GLASS,true,-1,true)
		draw_circle(end_point,9.,CHANNELS[channel],true,-1,true)
		draw_circle(end_point,6.,LEADS[channel],true,-1,true)
		draw_arc(end_point,6.,3.43,5.71,16,Color("fffbcb88"),1.75,true)

func strip():
	bar(26,505,825,191,Color("051614"),16)
	bar(26,503,825,190,Color("21483f"),16)
	bar(29,506,819,184,Color("103631"),14)
	mono("PATCH PANEL",54,535,152,PALE,17)
	mark("Choose A or B, then click a jack. You can also drag a lead.",213,534,585,16,ui.normal,TEXT)
	draw_line(Vector2(48,546),Vector2(826,546),Color("41675d"),1.)
	for i in 6:
		var p:=jack_point(i)
		var id:="jack"+str(i)
		entry[id]=Rect2(p.x-52,551,104,85)
		var pin:int=electrical.jack.find(i)
		var col:Color=CHANNELS[pin] if pin>=0 else BRASS if hot==id else FOG
		var selected:=pin>=0 or hot==id
		if hot==id:bar(p.x-49,p.y-44,98,76,Color("38745f"),10)
		center(electrical.NAMES[i],p+Vector2(0,-27),100,col,16)
		for k in 3:
			var v:=Vector2(0,22+4.1*k)
			var wire:=PackedVector2Array([p+v+Vector2(-28,0),p+v+Vector2(-14,0),p+v+Vector2(-9,5),p+v+Vector2(33,5)])
			draw_polyline(wire,Color("96ae7f66"),1.1,true)
			draw_circle(wire[-1],1.6,Color("cca2619f"),true,-1,true)
		metal(p,col,selected)
	for i in 2:
		var p:Vector2=ORIGIN[i]
		entry["port"+str(i)]=Rect2(p-Vector2(37,26),Vector2(85,52))
		var lit:bool=electrical.active==i
		if lit:bar(p.x-37,p.y-25,85,50,Color(CHANNELS[i],.15))
		metal(p,CHANNELS[i],lit)
		mono("AB"[i],p.x-31,p.y+6,30,CHANNELS[i],20)
	for i in [1-electrical.active,electrical.active]:
		cable(i,ORIGIN[i],draw_pos if dragging_lead==i else center_pin(i))
	for i in [Vector2(42,520),Vector2(835,520),Vector2(42,675),Vector2(835,675)]:retaining_screw(i)

