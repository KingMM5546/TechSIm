extends Control
## Render to the actual LCD surface on a device or jig. Logical test inputs
## are resolved in centimetres by the deck, never in these display pixels.
const INK=Color("0a1b22")
const WELL=Color("142c34")
const LINE=Color("315057")
const LIT=Color("f6f1d8")
const MUTED=Color("a8c4bd")
const GOOD=Color("7aedc8")
const WARN=Color("ffac67")
const TRACE=Color("7bd9ff")
var paint:Callable
var type:Font
var bold:Font
var dimmed:=false

func attach(d,id:String,center:Vector3,extent:Vector2,pixels:Vector2i,callback:Callable,parent:Node3D=null):
	var surface:SubViewport=d.screen(id,center,extent,pixels,parent)
	size=Vector2(pixels)
	mouse_filter=MOUSE_FILTER_IGNORE
	type=d.m.h.mono
	bold=d.m.h.bold
	paint=callback
	surface.add_child(self)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	if not dimmed and paint.is_valid():paint.call(self)

func stripe(at:Vector2,extent:Vector2,col:=WELL):
	draw_rect(Rect2(at,extent),col)

func text(value:String,x:float,baseline:float,px:int,color:=LIT,width:=-1.,center:=false,title:=false):
	var font:=bold if title else type
	var align:=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(font,Vector2(x,baseline),value,align,width,px,color)

func bar(pos:Vector2,extent:Vector2,amount:float,col:=GOOD):
	stripe(pos,extent,LINE)
	if amount>0.:stripe(pos,Vector2(extent.x*minf(amount,1.),extent.y),col)

func ring(center:Vector2,r:float,col:=LINE,w:=3.):
	draw_arc(center,r,0,TAU,56,col,w,true)

func line(a:Vector2,b:Vector2,col:=LINE,w:=3.):
	draw_line(a,b,col,w,true)
