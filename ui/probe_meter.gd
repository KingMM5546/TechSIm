extends RefCounted
## A sample-and-hold meter. The pointer can move to other parts while the
## readout stays anchored to the last contact. Hide it on moving the camera.
const Spot=preload("res://bench/spot.gd")
const MINT=Color("87e4bc")
const CREAM=Color("fff4d8")
const AMBER=Color("ffb069")
const DARK=Color("0b2626")
const SHADOW=Color("051a1c66")
const EDGE=Color("55726d")
const SIZE=Vector2(246,119)
var b
var ui
var id:=""
var raw:=""
var name:=""
var stage:=""
var pin:=Vector2.ZERO
var view:Transform3D
var zoom:=0.
var where:=Vector2.ZERO
var start:=0.
var normal:=""
var history:=""
var peak:=0.
var band:=Vector2.ZERO
var value:=""
var last:=false
var body:StyleBoxFlat

func open(bench,interface,component:String,sample:String):
	b=bench
	ui=interface
	raw=sample
	id=Spot.name_id(component)
	name=Spot.title(b.r,id)
	var all:Dictionary=b.r.casefile.get("spots",{})
	var origin:String=all[id][0] if id in all else raw
	history="First   "+Spot.value(id,origin) if origin!=raw else "Ref   "+Spot.normal(id)
	stage=Spot.code(id,raw)
	value=Spot.value(id,raw)
	normal=Spot.normal(id)
	peak=1. if raw=="OL" else clampf(raw.to_float()/(.9 if Spot.unit(id)=="V" else 5.),0.,1.)
	band=Vector2(.5/.9,.8/.9) if Spot.unit(id)=="V" else Vector2(0.,.1)
	pin=b.cursor
	view=b.camera.global_transform
	zoom=b.camera.size
	start=b.marker_time
	var px:float=pin.x+43. if pin.x<664. else pin.x-SIZE.x-43.
	where=Vector2(px,clampf(pin.y-146.,93.,479.))
	body=ui.style(DARK,11)
	body.border_color=EDGE
	body.set_border_width_all(1)
	body.shadow_offset=Vector2(0,5)
	body.shadow_size=6
	body.shadow_color=SHADOW
	b.pointer.queue_redraw()
	last=true

func visible()->bool:
	return last and is_instance_valid(b) and b.tool=="meter" and b.parts and not b.dock_open and b.reading_time>2.5 and b.r.stage=="inside" and not b.drag and b.camera.global_transform.is_equal_approx(view) and is_equal_approx(zoom,b.camera.size)

func draw():
	if not visible():return
	var c:Control=b.pointer
	var elapsed:float=b.marker_time-start
	var pct:float=1. if b.reduced else clampf(elapsed/.31,0.,1.)
	var t:float=1.-pow(1.-pct,4.)
	var ink:=MINT if stage=="IN RANGE" else AMBER
	var anchor:=where
	if Rect2(where,SIZE).grow(18.).has_point(b.cursor) and b.cursor.distance_to(pin)>24.:return
	var edge:=pin.clamp(anchor+Vector2(8,9),anchor+SIZE-Vector2(8,9))
	c.draw_line(edge,pin,DARK,4.,true)
	c.draw_line(edge,pin,ink,1.45,true)
	c.draw_arc(pin,9.+(1.-t)*8.,0,TAU,28,ink,1.5,true)
	c.draw_style_box(body,Rect2(anchor,SIZE))
	c.draw_circle(anchor+Vector2(17,18),4.,ink,true,-1,true)
	c.draw_string(ui.heavy,anchor+Vector2(31,23),name,HORIZONTAL_ALIGNMENT_LEFT,204,16,CREAM)
	c.draw_string(ui.mono,anchor+Vector2(12,57),value,HORIZONTAL_ALIGNMENT_LEFT,109,26,ink)
	c.draw_string(ui.mono,anchor+Vector2(123,54),stage,HORIZONTAL_ALIGNMENT_RIGHT,109,15,ink)
	var a:=anchor+Vector2(14,77)
	c.draw_line(a,a+Vector2(218,0),EDGE,4.,true)
	c.draw_line(a+Vector2(218*band.x,0),a+Vector2(218*band.y,0),MINT,4.,true)
	for i in 21:
		var p:=a+Vector2(218.*i/20.,0)
		c.draw_line(p-Vector2.UP*2,p-Vector2.UP*(8 if i%5==0 else 5),EDGE,1.)
	var caret:=a+Vector2(218.*peak*t,0)
	c.draw_colored_polygon(PackedVector2Array([caret,caret+Vector2(5,-10),caret+Vector2(-5,-10)]),CREAM)
	var shortcut:String=b.Lesson.key(b,KEY_J)+" Ticket"
	var span:float=ceilf(ui.medium.get_string_size(shortcut,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+3.
	c.draw_string(ui.mono,anchor+Vector2(13,107),history,HORIZONTAL_ALIGNMENT_LEFT,213.-span,14,ui.MINT)
	c.draw_string(ui.medium,anchor+Vector2(232.-span,107),shortcut,HORIZONTAL_ALIGNMENT_RIGHT,span,14,ui.HONEY)
