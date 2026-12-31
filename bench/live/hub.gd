extends RefCounted
## Insulated, purpose-built service equipment. Dimensions are centimetres,
## matching the approved bench models. The retaining clips and lead exits
## share one physical origin with the actual clickable part.
const JACKET:="283033"
const RUBBER:="151c21"
const TRIM:="747e7a"
const PAINT:="d3ceb6"
const PLASTIC:="364249"
const PRINT:="f7edd4"
const AMBER:="e9aa4c"
const MINT:="72f4c9"
const ORANGE:="cf5839"
var d
var g
var keys:={}
var pins:={}
var lit:={}
var glyphs:=[]
var trim:=preload('res://bench/live/trim.gd').new()

func _init(deck):
	d=deck
	g=d.geo

func body(parent:Node3D,point:Vector3,extent:Vector2,skin:=PAINT,depth:=1.22)->Node3D:
	var case:Node3D=g.group(parent,point)
	var lid:Node3D=g.group(case,Vector3(0.,depth,0.))
	trim.shell(lid,extent,skin,depth)
	d.include(Vector3.ZERO,extent,lid)
	return lid

func legend(parent:Node3D,at:Vector3,value:String,scale:=.44,col:=PRINT,mono:=false)->Label3D:
	var text:Label3D=g.label(parent,at,value,scale,col)
	text.font=d.m.h.mono if mono else d.m.h.bold
	text.shaded=false
	text.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glyphs.append(text)
	return text

func key(parent:Node3D,id:String,point:Vector3,size:Vector2,value:String,tip:String,col:=PLASTIC,ink:=PRINT,scale:=.548):
	g.box(parent,point+Vector3.UP*.067,Vector3(size.x+.13,.134,size.y+.13),RUBBER,.173)
	var cap:Node3D=g.group(parent,point)
	trim.switch_key(cap,size,col)
	legend(cap,Vector3.UP*.351,value,scale,ink)
	keys[id]=cap
	pins[id]=point
	d.area(id,point+Vector3.UP*.334,size+Vector2(.097,.097),1,parent)
	d.tip(id,tip)

func press(id:String,active:bool):
	if id in keys:keys[id].position=pins[id]-Vector3.UP*(.138 if active else 0.)

func update():
	for id in keys:press(id,d.m.pressed==id or d.m.selected==id and d.m.since<.127 and not d.b.reduced)

func lamp(parent:Node3D,id:String,point:Vector3,r:=.17):
	g.disk(parent,point,r*1.3,.096,RUBBER)
	lit[id]=g.disk(parent,point+Vector3.UP*.064,r,.098,"42534c")

func glow(id:String,on:bool,ink:=MINT):
	if id in lit:lit[id].material_override=g.mat(ink if on else "42534c")

func bezel(parent:Node3D,point:Vector3,size:Vector2):
	trim.optics(g.group(parent,point),size)

func jack(parent:Node3D,at:Vector3,dir:Vector3,ink:=JACKET)->Vector3:
	var port:Node3D=g.group(parent,at)
	port.quaternion=Quaternion(Vector3.RIGHT,dir.normalized())
	g.box(port,Vector3(.042,0.,0.),Vector3(.65,.455,1.174),"9eaba7",.059)
	g.box(port,Vector3(.731,0.,0.),Vector3(1.331,.706,1.461),ink,.161)
	g.box(port,Vector3(.642,.358,0.),Vector3(.368,.032,.696),AMBER,.066)
	for i in 5:g.box(port,Vector3(1.403+i*.099,0.,0.),Vector3(.086,.484-.021*i,.651-.06*i),RUBBER,.064)
	return d.root.to_local(port.to_global(Vector3(1.774,0.,0.)))

func link(from:Node3D,a:Vector3,to:Node3D,b:Vector3,wire:=RUBBER):
	var first:=jack(from,a,Vector3.RIGHT)
	var end:=jack(to,b,Vector3.LEFT)
	var rise:=clampf((first.y-end.y)*.051+.357,.381,1.24)
	var hook:=first+Vector3(.671,rise,-.716)
	var low:=end+Vector3(-.741,.51,-.933)
	if first.x<d.ext.x and first.y>=d.top():
		# A wide screen can extend well beyond the cutaway rail. Keep the
		# insulated lead above the glass until it clears the bezel.
		var edge:=Vector3(d.ext.x+.16,maxf(d.top()+.428,first.y+.134),first.z-1.011)
		var drop:=Vector3(edge.x+.978,edge.y-.252,edge.z-.124)
		g.flex(d.root,[first,hook,edge,drop,low,end],.168,wire,7)
	else:g.flex(d.root,[first,hook,hook.lerp(low,.45)+Vector3(0.,.52,-.741),low,end],.176,wire,7)
