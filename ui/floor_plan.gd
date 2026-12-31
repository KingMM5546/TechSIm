extends Control
## Top-down drawing of the same coordinate space as garage.STATIONS. Hover
## areas follow the labels and brass pins, not a second list of positions.
const ROOM=Rect2(68,67,506,368)
const LABEL_ZONE=Rect2(12.,55.,618.,384.)
const ORIGIN=Vector2(321,251)
const SCALE=Vector2(46.,40.89)
const OFFSETS={
	"intake":Vector2(15,5),"pickup":Vector2(15,4),
	"shelf":Vector2(-37,49),"bench":Vector2(-44,37),"phone":Vector2(-39,43),
	"sofa":Vector2(-78,7),"door":Vector2(-122,2),
	"delivery":Vector2(15,12),"rent":Vector2(15,29),
	"career":Vector2(-44,33),"specialist":Vector2(31,8),"automation":Vector2(-41,-36),
	"upgrades":Vector2(-34,-32),"radio":Vector2(-28,-32),"coffee":Vector2(-41,-15)
}
const GOLD=Color("f2d294")
const FOAM=Color("b9edce")
const INK=Color("092323")
const IVORY=Color("fff5e1")
var desk
var g
var ui
var areas:={}
var hot:=""
var held:=""
var t:=0.
var plan:={}
var person:=Vector2.ZERO
var direction:=Vector2.ZERO
var pins:={}
var floor_zones:={}
var bounds:=ROOM
var world_to_map:=SCALE
var base:=ORIGIN

func setup(workshop):
	desk=workshop
	g=desk.g
	ui=g.ui
	focus_mode=FOCUS_NONE
	mouse_filter=MOUSE_FILTER_STOP
	var body:Vector3=g.garage.body.position
	var basis:Vector3=-g.garage.body.basis.z
	if g.garage.site:
		floor_zones=g.garage.location_floor()
		var meters:Rect2=floor_zones.bounds
		var factor:=minf(556./meters.size.x,360./meters.size.y)
		world_to_map=Vector2.ONE*factor
		bounds=Rect2(ROOM.get_center()-meters.size*factor*.5,meters.size*factor)
		base=bounds.position-meters.position*world_to_map
	person=base+Vector2(body.x,body.z)*world_to_map
	direction=Vector2(basis.x,basis.z)
	for id in desk.STATIONS:
		if not g.garage.station_enabled(id):continue
		var station:Vector2=floor_zones.stations[id] if floor_zones else g.garage.STATIONS[id]
		var point:Vector2=base+station*world_to_map
		var pos:Vector2=point+OFFSETS[id]
		# Both stores have a street door on the left. Its label points into the shop.
		if id=="door" and floor_zones:pos=point+Vector2(24.,5.)
		var title:String="Store switch" if floor_zones and id=="door" else g.STATIONS[id]
		var width:float=ui.heavy.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
		if id=="rent" and g.garage.station_enabled("delivery"):
			point.y+=18.
		var tag:=Rect2(pos-Vector2(8.,18.),Vector2(width+16,25))
		areas[id]=tag
		pins[id]=point
		plan[id]=title
	_reflow()
	mouse_exited.connect(func():_hover(""))
	set_process(not g.reduced)

# Keep the player marker, service pins and labels legible as the player
# moves around the room and the parcel and rent stations appear or leave.
func _reflow():
	var keep:=Rect2(person-Vector2(19,19),Vector2(38,38))
	for id in areas:
		var blocked:Array[Rect2]=[keep]
		for other in pins:
			if id!=other:blocked.append(areas[other].grow(5.))
			blocked.append(Rect2(pins[other]-Vector2(12,12),Vector2(24,24)))
		var tag:Rect2=areas[id]
		if not _fits(tag,blocked):
			areas[id]=_place_label(tag,pins[id],blocked)

func _fits(box:Rect2,blocked:Array[Rect2])->bool:
	if not LABEL_ZONE.encloses(box):return false
	for wall in blocked:
		if box.intersects(wall):return false
	return true

# A legal label can slide horizontally and vertically until it touches a
# keep-out edge. Check those coordinates independently so a crowded corner
# can use a short horizontal move and a longer vertical move together.
func _place_label(tag:Rect2,point:Vector2,blocked:Array[Rect2])->Rect2:
	var lo:=LABEL_ZONE.position
	var hi:=LABEL_ZONE.end-tag.size
	var wanted:=tag.position.clamp(lo,hi)
	var center:=(point-tag.size*.5).clamp(lo,hi)
	var xs:=PackedFloat32Array([wanted.x,center.x,lo.x,hi.x])
	var ys:=PackedFloat32Array([wanted.y,center.y,lo.y,hi.y])
	for wall in blocked:
		xs.append(floorf(wall.position.x-tag.size.x))
		xs.append(ceilf(wall.end.x))
		ys.append(floorf(wall.position.y-tag.size.y))
		ys.append(ceilf(wall.end.y))
	var best:=Rect2(wanted,tag.size)
	var score:=INF
	for y in ys:
		if y<lo.y or y>hi.y:continue
		for x in xs:
			if x<lo.x or x>hi.x:continue
			var candidate:=Rect2(Vector2(x,y),tag.size)
			var tip:=point.clamp(candidate.position,candidate.end)
			var cost:=point.distance_squared_to(tip)
			cost+=.14*wanted.distance_squared_to(candidate.position)
			cost+=.05*center.distance_squared_to(candidate.position)
			if cost>=score or not _fits(candidate,blocked):continue
			# Prefer short, unobstructed leaders over ones crossing another tag.
			var leader:=Rect2(point,tip-point).abs().grow(.7)
			for wall in blocked:
				if not wall.has_point(point) and wall.intersects(leader):cost+=9000.
			if cost<score:
				best=candidate
				score=cost
	return best

func _process(delta):
	t=fmod(t+delta,2.)
	queue_redraw()

func target(at:Vector2)->String:
	for id in areas:
		if areas[id].has_point(at):return id
	for id in pins:
		if pins[id].distance_to(at)<12.:return id
	return ""

func _hover(next:String):
	if next==hot:return
	hot=next
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if hot else CURSOR_ARROW
	queue_redraw()

func _gui_input(event):
	if event is InputEventMouseMotion:
		_hover(target(event.position))
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var id:=target(event.position)
		if event.pressed:held=id
		elif held and held==id:
			held=""
			accept_event()
			desk.pin(id)
		else:held=""

func shape(rect:Rect2,fill:Color,radius:=3):
	draw_style_box(ui.style(fill,radius),rect)

func table(x:float,y:float,w:float,h:float,tone:Color):
	var a:=Rect2(x,y,w,h)
	shape(Rect2(x+1,y+4,w+1,h),Color("0b241d99"),4)
	shape(a,tone.darkened(.35),4)
	shape(a.grow(-2),tone,3)
	draw_line(Vector2(x+5,y+3),Vector2(x+w-5,y+3),Color(IVORY,.35),1.,true)

func pot(x:float,y:float,r:=9.):
	var p:=Vector2(x,y)
	draw_circle(p+Vector2(1,3),r*1.3,Color("00000037"))
	draw_circle(p,r,Color("b26840"),true,-1,true)
	draw_circle(p,r*.74,Color("2c3420"),true,-1,true)
	for n in 7:
		var a:=Vector2.from_angle(n*TAU/7.+y*.1)
		var q:=p+a*r*1.44
		draw_colored_polygon(PackedVector2Array([p,q.lerp(p,.5)+a.orthogonal()*r*.36,q,q.lerp(p,.4)-a.orthogonal()*r*.31]),Color("548457") if n%2==0 else Color("97b96e"))
	draw_circle(p,r*.35,Color("bed58b"))

func surface():
	shape(ROOM,Color("214843"))
	for col in 11:
		var at:Vector2=ROOM.position+Vector2(col*46,0)
		draw_line(at,at+Vector2(0,368),Color("356057"),1.)
		for row in 9:
			var p:Vector2=at+Vector2(0.,40.89*row)
			draw_line(p,p+Vector2(46,0),Color("356057"),1.)
			draw_circle(p,1.,Color("487267"))
	# Exterior apron and dark outside wall
	shape(Rect2(25,122,43,267),Color("365652"))
	for i in 5:
		draw_line(Vector2(26,130+i*57),Vector2(66,130+i*57),Color("28453e"),1.1)
	for i in 8:
		draw_line(Vector2(61,136+i*33),Vector2(61,150+i*33),Color("769284"),2.)
	draw_polyline(PackedVector2Array([Vector2(68,146),Vector2(68,67),Vector2(574,67),Vector2(574,435),Vector2(68,435),Vector2(68,365)]),Color("6d9783"),5.,true)
	for i in 2:
		table(59,126+234*i,16,18,Color("be704f"))
	# Customer counter, separate mat at each end.
	table(78,152,49,198,Color("926442"))
	for i in 2:
		table(85,165+106*i,35,61,Color("334944"))
		for h in 3:shape(Rect2(90,172+h*6+i*106,23,2),Color("b09a60"))
	# Oak island and the four pads of the center rug.
	table(208,77,211,54,Color("ad784c"))
	table(268,81,113,46,Color("236353"))
	for i in 6:draw_line(Vector2(274+19*i,84),Vector2(274+19*i,123),Color("4c8e72"),.8)
	for i in 4:draw_line(Vector2(273,86+i*11),Vector2(377,86+i*11),Color("4c8e72"),.8)
	for i in 3:table(219,83+i*15,38,10,Color("e4b277"))
	for i in 2:draw_circle(Vector2(396+i*12,100),5.,Color("d0cc9b"))
	table(109,77,91,42,Color("956541"))
	for i in 5:
		shape(Rect2(113+17*i,82,14,32),Color("132c2b"))
		if g.shop.job(i+1):shape(Rect2(116+17*i,85,8,24),Color("dfae61"))
	table(427,79,70,42,Color("986843"))
	table(449,86,27,19,Color("d69948"))
	shape(Rect2(445,84,35,6),GOLD)
	shape(Rect2(223,184,182,132),Color("773928"))
	draw_rect(Rect2(231,192,166,116),Color("b97747"),false,2.)
	draw_rect(Rect2(238,199,152,102),Color("a75938"),false,1.)
	for i in 3:
		var c:=Vector2(272+i*43,249)
		for n in [1.,.75,.35]:
			draw_colored_polygon(PackedVector2Array([c+Vector2.UP*28*n,c+Vector2.RIGHT*18*n,c+Vector2.DOWN*28*n,c+Vector2.LEFT*18*n]),Color("693424") if n==.75 else Color("bd7640"))
	table(512,222,56,151,Color("b86335"))
	for i in 3:table(516,237+i*40,36,39,Color("cf7540"))
	for j in 2:table(513,224+133*j,53,13,Color("de9052"))
	table(522,244,22,23,Color("e4c485"))
	# Bean curls up on the left cushion.
	draw_circle(Vector2(534,299),12,Color("754122"))
	draw_circle(Vector2(529,305),7,Color("e5954c"))
	draw_circle(Vector2(524,308),4,IVORY)
	table(174,385,114,45,Color("5d8a78") if g.d.home.tier>=2 else Color("896343"))
	table(190,390,78,35,Color("163d39"))
	for x in [200,254]:draw_circle(Vector2(x,407),8.,GOLD,true,-1,true)
	table(314,390,116,38,Color("9d6036"))
	for x in [333,410]:
		draw_circle(Vector2(x,409),12.,Color("443127"),true,-1,true)
		draw_circle(Vector2(x,409),8.,Color("212923"))
		draw_circle(Vector2(x,409),3.,Color("b4774c"))
	table(351,399,38,21,Color("163c38"))
	table(457,391,106,38,Color("9e7750"))
	table(500,395,32,30,Color("3d4a42"))
	draw_circle(Vector2(478,410),7,IVORY)
	draw_circle(Vector2(478,410),5,Color("522e1f"))
	for loc in [Vector2(545,101),Vector2(546,196),Vector2(127,406),Vector2(446,410)]:pot(loc.x,loc.y)

func _store():
	shape(bounds.grow(4.),Color("6d9783"))
	shape(bounds,Color("214843"))
	for x in range(1,ceili(bounds.size.x/world_to_map.x)):
		var col:=bounds.position+Vector2(x*world_to_map.x,0.)
		draw_line(col,col+Vector2(0.,bounds.size.y),Color("356057"),1.)
	for y in range(1,ceili(bounds.size.y/world_to_map.y)):
		var row:=bounds.position+Vector2(0.,y*world_to_map.y)
		draw_line(row,row+Vector2(bounds.size.x,0.),Color("356057"),1.)
	for item in floor_zones.fixtures:
		var pt:Vector2=base+item.position*world_to_map
		var dim:Vector2=item.size*world_to_map
		if minf(dim.x,dim.y)<7.:
			shape(Rect2(pt,dim),Color("739782"))
			continue
		var tone:=Color("987554") if pt.x<bounds.position.x+.36*bounds.size.x else Color("607c74")
		table(pt.x,pt.y,dim.x,dim.y,tone)

func _draw():
	if floor_zones:_store()
	else:surface()
	var name_id:String=preload("res://campaign/firm.gd").SITES[g.garage.site].to_upper() if floor_zones else "GARAGE"
	draw_string(ui.tracked,Vector2(28,36),name_id+"    ·    FLOOR PLAN",HORIZONTAL_ALIGNMENT_LEFT,-1,14,FOAM)
	draw_string(ui.normal,Vector2(292,36),"Click a station to pin it",HORIZONTAL_ALIGNMENT_RIGHT,319,16,IVORY)
	var goal:String=g.goal()[0]
	for id in pins:
		var point:Vector2=pins[id]
		var tag:Rect2=areas[id]
		var active:bool=id==goal
		var col:Color=GOLD if active else (FOAM if hot==id else IVORY)
		var end:Vector2=point.clamp(tag.position,tag.end)
		draw_line(point,end,col,1.25,true)
		if active:
			var wave:=fmod(t,1.)
			draw_circle(point,10.+wave*8.,Color(GOLD,(1.-wave)*.55),false,1.6,true)
		draw_circle(point,9. if active else 7.,INK,true,-1.,true)
		draw_circle(point,6. if active else 4.5,col,true,-1.,true)
		shape(tag,FOAM if hot==id else Color("0a2827f6"),6)
		draw_string(ui.heavy,tag.position+Vector2(8,18),plan[id],HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK if hot==id else col)
	draw_circle(person,13.,INK,true,-1,true)
	draw_colored_polygon(PackedVector2Array([person+direction*17.,person+direction.rotated(2.36)*11.,person-direction*5.,person+direction.rotated(-2.36)*11.]),FOAM)
	for i in 2:
		var x:=109+i*208
		draw_circle(Vector2(x,457),5.,GOLD if i else FOAM,true,-1,true)
		draw_string(ui.heavy,Vector2(x+14,462),"Current destination" if i else "Your position",HORIZONTAL_ALIGNMENT_LEFT,-1,15,IVORY)

