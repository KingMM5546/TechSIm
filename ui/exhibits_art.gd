extends Control
## Read-only instrument markings above an orthographic view. All hotspots
## use the same projected coordinates as the physical contacts and buttons.
const Lab=preload("res://ui/exhibits_sim.gd")
const ThemeUI=preload("res://ui/interface.gd")
const PAPER=ThemeUI.INK
const GOLD=Color("ffc168")
const MINT=ThemeUI.GREEN
const LIGHT=ThemeUI.SUB
const INK=ThemeUI.DEEP
const EDGE=ThemeUI.EDGE
const PINE=Color("1c4842")
const BAD=ThemeUI.RUST
const LCD=Color("32442d")
const GLASS=Color("bfd68b")
const LIT=Color("d4e8ab")
const ASH=Color("726452")
const PICKUP:=[Vector2(-.074,-.066),Vector2(-.049,-.041),Vector2(-.024,-.066),Vector2(-.049,-.091),Vector2(.072,-.052),Vector2(.034,-.071)]
const KNOB:=[Vector2(587,202),Vector2(587,433)]
const MOTOR:=Vector2(582,228)
const TRACK:=Rect2(404,384,268,48)
const CAPTIONS:=["TEST PATTERN","INPUT TRACE","ISOLATED STRIP","THERMAL TEST"]
const HINTS:=[
	"Drag either dial up or down. Use the wheel for a finer adjustment.",
	"D-pad or arrows to move. Returning the courier keeps your filter.",
	"Tap two pads or drag between them. Keys 1 to 5 select A through E.",
	"Sweep the grille with a drag. Drag or scroll on the dial to change speed."
]
var pane
var sim
var ui
var model
var hover:=""
var tip:=Vector2.ZERO
var zones:Dictionary={}
var dust:Array=[]
var styles:Dictionary={}
var lamps:Array[Vector2]=[]

func setup(screen):
	pane=screen
	sim=pane.sim
	model=pane.hardware
	ui=pane.ui
	mouse_filter=MOUSE_FILTER_IGNORE
	size=pane.size
	match sim.id:
		"compact":
			for i in 2:_zone("dial"+str(i),KNOB[i],154,148)
		"pocket":
			for i in 6:
				var p:Vector2=PICKUP[i]
				_zone("key"+str(i),model.project(p.x,p.y,.05),44,44)
			zones.slider=TRACK
		"circuit":
			for i in 5:
				var p:Vector2=model.project(-.217+.1085*i,.168,.045)
				lamps.append(p)
				_zone("pad"+str(i),p+Vector2.UP*6.,72.,85.)
			for i in 4:
				_zone("link"+str(i),lamps[i].lerp(lamps[i+1],.5)+Vector2(0,20),43,39)
		"fan":
			_zone("load",model.project(-.138,.263,.197),54,54)
			_zone("dial0",MOTOR,159,155)
			var rng:=RandomNumberGenerator.new()
			rng.seed=870541
			for i in Lab.VENTS:
				var p:Vector2=model.project(.053,.125+.028*i,.195)
				_zone("vent"+str(i),p,204.,25.5)
				var streaks:=[]
				for j in 42:
					var pos:=p+Vector2(rng.randf_range(-94.,94.),rng.randf_range(-8.5,8.5))
					streaks.append([pos,rng.randf_range(.6,2.6),Vector2(rng.randf_range(2.,11.),rng.randf_range(-3.,3.))])
				dust.append(streaks)
	queue_redraw()

func _zone(name_id:String,center:Vector2,w:float,h:float):
	zones[name_id]=Rect2(center-Vector2(w,h)*.5,Vector2(w,h))

func _link_ready(i:int)->bool:
	if sim.patched or sim.pending>=0 or sim.readings.is_empty():return false
	var pair:Dictionary=sim.readings[0]
	return pair.a==i and pair.b==i+1

func hit(point:Vector2)->String:
	var nearest:=""
	var score:=INF
	for id in zones:
		var region:Rect2=zones[id]
		if not region.has_point(point):continue
		if id.begins_with("link") and not _link_ready(int(id.right(1))):continue
		var d:=point.distance_squared_to(region.get_center())
		if d<score:
			score=d
			nearest=id
	return nearest

func slider_step(p:Vector2)->int:
	return roundi(clampf((p.x-414.)/248.,0.,1.)*Lab.MAX_STEP)

func _box(r:Rect2,col:Color,curve:=9):
	var key:=col.to_html()+str(curve)
	if not styles.has(key):styles[key]=ui.style(col,curve)
	draw_style_box(styles[key],r)

func _txt(copy:String,x:float,y:float,w:float,h:=16,color:=PAPER,font:Font=null,align:=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(font if font else ui.mono,Vector2(x,y),copy,align,w,h,color)

func _mid(copy:String,x:float,y:float,w:float,h:=16,color:=PAPER,font:Font=null):
	_txt(copy,x-w*.5,y,w,h,color,font,HORIZONTAL_ALIGNMENT_CENTER)

func _line(a:Vector2,b:Vector2,col:Color,width:=1.):
	draw_line(a,b,col,width,true)

func _dot(p:Vector2,r:float,c:Color):
	draw_circle(p,r,c,true,-1,true)

func _ring(p:Vector2,r:float,c:Color,w:=1.4):
	draw_arc(p,r,.0,TAU,64,c,w,true)

func _draw():
	_txt(CAPTIONS[sim.index],29,38,410,14,MINT,ui.tracked)
	var tag:String="Complete" if sim.done else ["Settling" if sim.in_sync() else "Sync lost","Live input","Resistance","9 W load" if sim.loaded else "3 W idle"][sim.index]
	_txt(tag,439,39,258,18,MINT if sim.done else PAPER,ui.medium,HORIZONTAL_ALIGNMENT_RIGHT)
	match sim.id:
		"compact":_compact()
		"pocket":_pocket()
		"circuit":_circuit()
		"fan":_fan()
	_line(Vector2(25,571),Vector2(705,571),EDGE)
	var complete:bool=sim.done
	var text:String="Try a fresh setup or return to the cabinet." if complete else HINTS[sim.index]
	if not complete and sim.id=="circuit" and sim.readings and _link_ready(sim.readings[0].a):
		text="Tap the outlined joint to fit a link, or compare another span."
	if not complete and sim.id=="fan" and hover=="load":
		text="Press the load switch for "+("3 W idle power." if sim.loaded else "a 9 W test.")
	_mid(text,365,606,693,17,MINT if complete else LIGHT,ui.medium)
	if sim.id=="fan" or sim.id=="compact":
		var max_wait:=1.25 if sim.id=="compact" else 2.
		var amount:=clampf(sim.dwell/max_wait,.0,1.)
		if amount>.0:draw_line(Vector2(25,571),Vector2(25.+680.*amount,571),MINT,3.5,true)

func _dial(p:Vector2,which:int,target:=-1):
	var active:bool=(hover=="dial"+str(which) or pane.dragging=="dial"+str(which)) and not sim.done
	var theta:float=lerpf(-3.95,.81,sim.dials[which]/16.)
	var amber:=MINT if sim.done or sim.dials[which]==target else GOLD
	_dot(p+Vector2(2,5),70.,Color("021715e0"))
	_dot(p,70.,Color("183c33"))
	_ring(p,69.,LIGHT if active else EDGE,2.)
	draw_arc(p,62.8,-3.95,.81,56,Color("587767"),2.,true)
	if theta> -3.95:draw_arc(p,62.8,-3.95,theta,54,amber,3.,true)
	for i in 17:
		var v:=Vector2.from_angle(lerpf(-3.95,.81,i/16.))
		if i==target:_dot(p+v*75.,4.5,MINT)
		_line(p+v*(51. if not i%4 else 55.),p+v*61.,MINT if i==target else PAPER if not i%4 else LIGHT,2.2 if not i%4 else 1.3)
	_dot(p+Vector2(0,3),48.,INK)
	_dot(p,47.,Color("b4a790"))
	_dot(p,45.,Color("736650"))
	for i in 48:
		var v:=Vector2.from_angle(float(i)*TAU/48.)
		_line(p+v*39.,p+v*45.,Color("c2b49c") if i%2 else Color("a89577"),2.3)
	_dot(p-Vector2(.4,.8),41.,Color("f2e2bd"))
	_ring(p,36.,Color("bda989"),1.1)
	var direction:=Vector2.from_angle(theta)
	_line(p+direction*17.,p+direction*40.,INK,5.)
	_dot(p+direction*17.,2.5,INK)
	_mid("−",p.x-65,p.y+66,22,17,LIGHT)
	_mid("+",p.x+65,p.y+66,22,17,LIGHT)

func _compact():
	_line(Vector2(468,85),Vector2(468,537),EDGE,1.2)
	for i in 2:
		var p:Vector2=KNOB[i]
		var ok:bool=sim.error(i)==0
		_mid("LINE CLOCK" if i==0 else "FRAME CLOCK",p.x,p.y-91.,200,16,PAPER)
		_dial(p,i,Lab.TRIM[sim.profile][i])
		_mid(("LOCK   " if ok else "REF   ")+sim.clock(i,true),p.x,p.y+98,221,16,MINT)
	var at:Vector2=model.project(.156,.121,.214)
	_box(Rect2(at.x-10,at.y-4,20,8),MINT if sim.in_sync() else GOLD,2)
	

func _sprite(p:Vector2,lines:Array,color:Color):
	var x:=0
	var y:=0
	for s in lines:
		x=0
		for c in s:
			if c=="1":draw_rect(Rect2(p+Vector2(x,y),Vector2(2.1,2.1)),color)
			x+=2
		y+=2

func _map():
	var a:Vector2=model.project(-.071,.119,.042)
	var end:Vector2=model.project(.071,.119,.042)
	var bottom:Vector2=model.project(-.071,.003,.042)
	var sheet:=Transform2D((end-a)/216.,(bottom-a)/176.,a)
	draw_set_transform_matrix(sheet)
	draw_rect(Rect2(0,0,216,176),GLASS)
	var tree:=["000010000","000111000","001111100","000111000","001111100","011111110","111111111","000110000","000110000"]
	var parcel:=["111111111","111111111","100010001","100010001","101010101","101111101","100000001","111111111","111111111"]
	var post:=["000001110","000001000","011111110","101111111","100000001","111111111","000110000","000110000","001111000"]
	for i in range(11,174,26):draw_line(Vector2(3,i),Vector2(212,i),Color("6179497f"))
	for i in range(4,214,26):draw_line(Vector2(i,10),Vector2(i,167),Color("6179497f"))
	for y in 6:
		for x in 8:
			var at:=Vector2(5+26*x,12+26*y)
			var square:=Rect2(at,Vector2(24,24))
			var cell:=Vector2i(x,y)
			if not Lab.walkable(cell):
				draw_rect(square,Color("8baa57"))
				_sprite(at+Vector2(3,3),tree,LCD)
			elif cell==sim.courier:
				draw_rect(square,LCD)
				_sprite(at+Vector2(3,3),post if sim.done else parcel,LIT)
			elif cell==sim.destination:
				draw_rect(square,LIT)
				_sprite(at+Vector2(3,3),post,LCD)
			else:draw_rect(Rect2(at+Vector2(11,11),Vector2(2,2)),Color("8ca35c"))
	for i in range(0,175,3):draw_line(Vector2(0,i),Vector2(216,i),Color("11362219"))
	draw_set_transform(Vector2.ZERO)

func _pocket():
	_map()
	for i in 6:
		var key:="key"+str(i)
		var p:Vector2=zones[key].get_center()
		var active:bool=(sim.last_key==i and sim.since_key<.19) or pane.dragging==key
		if active:_dot(p,18.,Color("edb8686e"))
		if hover==key or active:_ring(p,22. if i>3 else 17.,GOLD if hover==key else MINT,2.5)
		if i>3:
			_mid("A" if i==4 else "B",p.x,p.y+6.,32,18,PAPER)
		else:
			var dir:=Vector2(Lab.DIRECTION[i])
			draw_polyline(PackedVector2Array([p-dir*3.+dir.orthogonal()*5.,p+dir*3.,p-dir*3.-dir.orthogonal()*5.]),MINT if active else PAPER,2.,true)
	_box(Rect2(390,86,307,271),INK)
	_txt("CONTACTS",409,117,180,15,GOLD)
	_txt("ACCEPTED",409,222,180,15,MINT)
	_trace(sim.pulses,181,GOLD)
	_trace(sim.received,286,MINT)
	for n in 5:
		_mid(str(n*4),419+n*62,316,38,14,LIGHT)
	_mid("MILLISECONDS",543,340,262,14,LIGHT)
	_mid("FILTER   ·   %d ms"%sim.dials[0],541,380,276,16,PAPER)
	_box(TRACK,PINE if hover=="slider" else INK,8)
	_line(Vector2(414,408),Vector2(662,408),EDGE,4.)
	for i in 17:
		var p:=Vector2(414+i*15.5,408)
		_line(p+Vector2.UP*4,p+Vector2.DOWN*4,LIGHT)
	_dot(Vector2(414+sim.dials[0]*15.5,408),9.,GOLD)
	_mid("D-PAD TAPS   ·   "+str(sim.moves),541,468,277,16,LIGHT)
	_line(Vector2(405,487),Vector2(681,487),EDGE)
	var word:="DELIVERED" if sim.done else "PAIR MATCHED" if sim.clean_pair else "TEST AGAIN" if sim.checked else "A   ·   TEST PAIR"
	if sim.last_key<4 and sim.clean_pair and not sim.done:word="ONE TAP   ·   ONE EDGE"
	_mid(word,541,523,288,18,MINT if sim.clean_pair else GOLD)
	
func _trace(events:Array,y:float,col:Color):
	for n in 9:
		_line(Vector2(419+n*31,y-46),Vector2(419+n*31,y+8),Color("31574c82"))
	var last:=Vector2(413,y)
	for e in events:
		var p:=Vector2(419+e*15.5,y)
		if y>200 and sim.dials[0]>0:
			draw_rect(Rect2(p.x,y-47,minf(673.-p.x,sim.dials[0]*15.5),52.),Color("8bebb32a"))
		draw_polyline(PackedVector2Array([last,p,p+Vector2.UP*34.,p+Vector2(9.,-34.),p+Vector2(9.,0.)]),col,2.5,true)
		last=p+Vector2(9.,0.)
	_line(last,Vector2(672,y),col,2.5)
	_mid(str(events.size())+" edges" if events.size()!=1 else "1 edge",620,y-64,111,15,LIGHT)

func _lead(p:Vector2,black:bool):
	var k:float=-1. if black else 1.
	var tint:=Color("384a50") if black else Color("c44d36")
	var rim:=Color("a8bcbc") if black else Color("ffac80")
	var end:=Vector2(372.+k*289.,520.)
	var direction:=Vector2(.41*k,1).normalized()
	var start:=p+direction*132.
	var curve:=Curve2D.new()
	curve.add_point(start,Vector2.ZERO,direction*75.)
	curve.add_point(end,Vector2(0,-104.))
	var path:=curve.get_baked_points()
	draw_polyline(path,INK,9.,true)
	draw_polyline(path,tint,5.5,true)
	draw_polyline(path,rim,1.3,true)
	_line(p,start,INK,6.)
	_line(p,p+direction*47.,Color("edf0d5"),3.2)
	_line(p+direction*38.,start,INK,19.)
	_line(p+direction*39.,start,tint,15.)
	_line(p+direction*39.-direction.orthogonal()*5.,start-direction.orthogonal()*5.,rim,2.)
	for i in 5:
		var a:=p+direction*(45.+i*6.)
		_line(a-direction.orthogonal()*9.,a+direction.orthogonal()*9.,INK if i else rim,2.)
	_dot(end,14.,INK)
	_ring(end,10.,rim,2.)
	_dot(end,7.,tint)
	_dot(p,4.,GOLD)

func _circuit():
	var held:bool=pane.dragging.begins_with("pad")
	var a:int=int(pane.dragging.right(1)) if held else sim.pending
	var b:=-1
	var last:Dictionary=sim.readings.front() if sim.readings else {}
	if a<0 and last:
		a=last.a
		b=last.b
	for i in 4:
		var left:=lamps[i]
		var right:=lamps[i+1]
		var repair:bool=sim.patched and i==sim.gap
		var path:=PackedVector2Array([left,left+Vector2(18,0),left+Vector2(37,20),right+Vector2(-37,20),right+Vector2(-18,0),right])
		draw_polyline(path,INK,13.,true)
		draw_polyline(path,Color("b66e39"),8.,true)
		draw_polyline(path,MINT if repair or sim.done else GOLD,2.5,true)
		var mid:Vector2=left.lerp(right,.5)+Vector2(0,20)
		if _link_ready(i):
			var key:="link"+str(i)
			draw_rect(zones[key],MINT if hover==key else PAPER,false,2.,true)
		_box(Rect2(mid.x-16.,mid.y-9,32,18),INK,3)
		_box(Rect2(mid.x-10.,mid.y-7,20,14),MINT if repair else Color("ccaa74"),2)
		for j in [-1.,1.]:
			var p:=mid+Vector2(j*11.,0.)
			_line(p+Vector2.UP*6,p+Vector2.DOWN*6,PAPER,5.)
	for i in 5:
		var point:=lamps[i]
		var priority:bool=a==i or b==i or hover=="pad"+str(i)
		_mid(Lab.PADS[i],point.x,point.y-25.,45,18,MINT if priority else PAPER)
		_dot(point,17.,INK)
		if priority:_ring(point,20.,MINT if a==i or b==i else GOLD,2.4)
		_dot(point,14.,Color("b9783f"))
		_ring(point,11.5,GOLD,3.1)
		_dot(point,6.8,INK)
	if a>=0:_lead(lamps[a],true)
	if held:
		var p:=tip.clamp(Vector2(39,76),Vector2(657,350))
		if (p-lamps[a]).length()>12.:_lead(p,false)
	elif b>=0:_lead(lamps[b],false)
	_box(Rect2(219,482,303,67),Color("051d19fa"),9)
	if b>=0:
		_txt(Lab.PADS[a]+"  —  "+Lab.PADS[b],241,522,110,20,LIGHT)
		_mid(last.text,433,524,145,26,BAD if last.ol else MINT)
	elif a>=0:_mid("SECOND LEAD",370,522,276,19,GOLD)
	else:_mid("METER READY",370,522,276,19,LIGHT)

func _fan():
	var power:Vector2=zones.load.get_center()
	if hover=="load" or pane.dragging=="load":_ring(power,28.,MINT,3.)
	var ink:Color=INK
	draw_arc(power,11.,-.92,PI+.92,38,ink,2.8,true)
	_line(power+Vector2.UP*14.,power,ink,3.)
	for i in Lab.VENTS:
		var id:="vent"+str(i)
		var rect:Rect2=zones[id]
		if sim.clogged(i):
			_box(rect.grow_individual(-5,-3,-5,-3),Color("8f7352c9"),6)
			for j in dust[i].size():
				var shape:Array=dust[i][j]
				var p:Vector2=shape[0]
				var clr:Color=[Color("d5b482ce"),Color("b79471ca"),Color("836952dd"),Color("ece2cab3")][j%4]
				_dot(p,shape[1],clr)
				if not j%2:_line(p,p+shape[2],clr,1.3)
			if hover==id:draw_rect(rect.grow(-2.),GOLD,false,2.)
	_mid("FAN SPEED",MOTOR.x,119,200,16,LIGHT)
	_dial(MOTOR,0)
	_mid("%d%%"%sim.speed(),MOTOR.x,330,212,23,PAPER)
	_mid("%.1f dB"%sim.noise(),MOTOR.x,369,212,22,MINT if sim.noise()<=Lab.NOISE_LIMIT else BAD)
	_mid("VENTS    %d / 7 CLEAR"%(Lab.VENTS-sim.blocks()),MOTOR.x,403,235,15,LIGHT)
	_box(Rect2(31,444,668,104),INK,9)
	var graph:=Rect2(48,457,448,78)
	for i in 12:
		var x:=graph.position.x+graph.size.x*i/12.
		_line(Vector2(x,graph.position.y),Vector2(x,graph.end.y),Color("26483b"))
	for i in 5:
		var y:=graph.position.y+i*graph.size.y/4.
		_line(Vector2(graph.position.x,y),Vector2(graph.end.x,y),Color("26483b"))
	var limit:=graph.end.y-(Lab.TEMP_LIMIT-23.)/72.*graph.size.y
	draw_dashed_line(Vector2(graph.position.x,limit),Vector2(graph.end.x,limit),Color("bd9866"),1.4,6.)
	var points:=PackedVector2Array()
	var step:=graph.size.x/(Lab.HISTORY-1)
	for i in sim.samples.size():
		var y:float=graph.end.y-clampf((sim.samples[i]-23.)/72.,0.,1.)*graph.size.y
		points.append(Vector2(graph.end.x-step*(sim.samples.size()-1-i),y))
	var thermal:=MINT if sim.temp<=Lab.TEMP_LIMIT else BAD
	if points.size()>1:draw_polyline(points,thermal,2.6,true)
	if points.size():_dot(points[points.size()-1],4.,thermal)
	_mid("%.1f °C"%sim.temp,600,496,163,24,thermal)
	_mid("MAX  69 °C",600,524,163,15,LIGHT)
