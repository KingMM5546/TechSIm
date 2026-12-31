extends RefCounted
## Every footprint, pin and path shares metre coordinates with the technician.
## A room's local origin is the centre of its counter aisle. The street runs
## along Z. Every loaded address gets its own non-overlapping physics island.
const GAP:=112.
const LINE_X:=9.237
const ROWS:Array[float]=[-1.012,1.738,4.488]
const POSTS:Array[float]=[5.827,9.237,12.647]
const COLUMNS:Array[float]=[3.849,7.534,10.937,14.622]
const PILLARS:=5.492
const DECK:=3.216
const STEP_X:=-4.087
const STEP_END:=1.706
const STEP_Z:=6.576
const WIDTH:=1.383
const STEP_RUN:=STEP_END-STEP_X
const DECK_START:=4.601
const STAIRS:=Rect2(STEP_X,STEP_Z-WIDTH*.5,STEP_RUN,WIDTH)
const NORTH:=Vector2.DOWN
const SOUTH:=Vector2.UP
const WEST:=Vector2.RIGHT
const EAST:=Vector2.LEFT
const WALKER:=.284
const NAMES:=["Home","Pine & Third","Tramworks"]

var index:=0
var works:=false
var offset:=Vector3.ZERO
var shift:=Vector2.ZERO
var bounds:=Rect2()
var anchors:={}
var fixtures:Array[Rect2]=[]
var walls:Array[Rect2]=[]
var records:={}
var padded:Array[Rect2]=[]
var portals:=PackedVector2Array()
var weights:={}
var map:={}
var _goal:=""
var _from:=Vector3.INF
var _point:=Vector2.ZERO
var shelf:=Vector2.ZERO
var bench:=Vector2.ZERO
var phone:=Vector2.ZERO
var radio:=Vector2.ZERO
var upgrades:=Vector2.ZERO
var specialist:=Vector2.ZERO
var cell:=Vector2.ZERO
var door:=Vector2.ZERO
var travel:=Vector2.ZERO

func _init(number:int):
	assert(number in [1,2])
	index=number
	works=index==2
	offset=Vector3(0.,0.,GAP*number)
	shift=Vector2(0.,offset.z)
	var extent:=7.36 if works else 4.12
	var rear:=16.78 if works else 3.78
	bounds=Rect2(-5.49,-extent,rear+5.49,2.*extent)
	door=Vector2(-5.221 if works else -5.348,3.385 if works else 3.098)
	travel=Vector2(-5.315,4.908) if works else Vector2(-4.035,4.03)
	shelf=Vector2(-2.556,-extent+.396)
	bench=Vector2(.21,-extent+.526)
	phone=Vector2(2.272,-extent+.462)
	specialist=Vector2(8.121,-extent+.558) if works else Vector2(rear-.473,-.994)
	upgrades=Vector2(1.04,5.391) if works else Vector2(rear-.394,1.246)
	radio=Vector2(-1.423,5.385) if works else Vector2(1.128,extent-.398)
	cell=Vector2(3.517,1.018) if works else Vector2(-1.772,extent-.617)
	# Ticket centres and material staging agree exactly with Visitors and
	# DeviceStaging. These values never drift when switching addresses.
	_fixed("counter",Vector2(-4.945,0.),Vector2(.95,3.724))
	# Keep the eye outside the projecting brass opener and the travel
	# board even when the technician walks straight into a wall.
	var depth:=.302 if works else .181
	_fixed("switch_wall",Vector2(-5.49+.5*depth,door.y),Vector2(depth,.608))
	if works:_fixed("route_mount",Vector2(-5.365,travel.y),Vector2(.25,.834))
	else:_fixed("route_mount",Vector2(travel.x,4.045),Vector2(.763,.15))
	_fixed("parcel",Vector2(-4.956,-2.319),Vector2(.75,.74))
	_anchor("intake",Vector2(-4.47,-1.046),WEST,.802)
	_anchor("pickup",Vector2(-4.47,.795),WEST,.913)
	for key in ["delivery","rent"]:_anchor(key,Vector2(-4.577,-2.319),WEST,.362)
	_anchor("door",door,WEST,.183)
	_anchor("career",travel,WEST if works else SOUTH,.31)
	_fit("shelf",shelf,2.604,.791,NORTH)
	_fit("bench",bench,2.856,1.047,NORTH)
	_fit("phone",phone,1.218,.912,NORTH)
	_fit("specialist",specialist,3.348 if works else 2.451,1.09 if works else .936,NORTH if works else EAST)
	_fit("upgrades",upgrades,1.987 if works else 1.776,.783,SOUTH if works else EAST)
	_fit("radio",radio,2.243,.792,SOUTH)
	if works:_depot()
	else:_corner()
	var global_rects:Array[Rect2]=[]
	for rect in fixtures:
		global_rects.append(Rect2(rect.position+shift,rect.size))
		padded.append(rect.grow(WALKER))
	var stations:={}
	for key in anchors:stations[key]=anchors[key].at+shift
	map={"bounds":Rect2(bounds.position+shift,bounds.size),"fixtures":global_rects,"stations":stations}
	_network()

func _fit(id:String,mid:Vector2,width:float,depth:float,normal:Vector2):
	var dim:=Vector2(width,depth) if normal.y else Vector2(depth,width)
	_fixed(id,mid,dim)
	_anchor(id,mid+normal*(.5*depth),normal,width*.473)

func _anchor(id:String,at:Vector2,n:Vector2,half:float):
	anchors[id]={"at":at,"normal":n,"span":half,"approach":at+n*1.156}

func _fixed(id:String,mid:Vector2,size:Vector2):
	var area:=Rect2(mid-.5*size,size)
	fixtures.append(area)
	records[id]=area

func _wall(id:String,at:Vector2,size:Vector2):
	_fixed(id,at,size)
	walls.append(records[id])

func _corner():
	_anchor("biscuits",Vector2(-4.674,-1.722),WEST,.097)
	_fit("automation",cell,3.074,1.22,SOUTH)
	_fixed("corner_case",Vector2(2.982,3.761),Vector2(1.363,.703))
	_fixed("ferns",Vector2(3.334,-3.386),Vector2(.652,.704))
	_fixed("books",Vector2(-4.739,-3.777),Vector2(1.339,.662))
	_fixed("window_pot",Vector2(-5.114,2.197),Vector2(.59,.548))

func _depot():
	_anchor("sky_map",Vector2(13.016,-3.837),SOUTH,.78)
	_anchor("lab_photo",Vector2(5.378,-7.182),NORTH,.454)
	_fit("automation",cell,1.693,.843,EAST)
	# One line of real machines per strip. The safety cases always reserve
	# these pads, even while the player is working towards new equipment.
	for i in ROWS.size():_fixed("line"+str(i),Vector2(LINE_X,ROWS[i]),Vector2(10.22,1.572))
	# A glazed vestibule leads to the lab from either the bench or the line.
	_wall("glass_a",Vector2(5.597,-3.712),Vector2(2.716,.13))
	_wall("glass_b",Vector2(13.016,-3.712),Vector2(7.528,.13))
	_wall("return_a",Vector2(4.301,-6.873),Vector2(.137,.974))
	_wall("return_b",Vector2(4.301,-4.027),Vector2(.137,.657))
	_fixed("metrology",Vector2(13.068,-6.943),Vector2(5.849,.828))
	_fixed("labdrawers",Vector2(16.375,-5.285),Vector2(.798,2.437))
	_fixed("bins",Vector2(16.377,2.015),Vector2(.8,8.931))
	for i in COLUMNS.size():_fixed("col"+str(i),Vector2(COLUMNS[i],PILLARS),Vector2(.397,.397))
	_fixed("library",Vector2(9.632,6.982),Vector2(13.815,.756))
	_fixed("stair",Vector2((STEP_X+STEP_END)*.5,STEP_Z),Vector2(STEP_RUN,WIDTH))
	_fixed("stair_store",Vector2(-1.247,5.853),Vector2(5.887,.117))
	_fixed("crates",Vector2(-4.493,-6.858),Vector2(1.79,.93))
	_fixed("rack",Vector2(-5.095,-4.448),Vector2(.777,2.197))
	_fixed("herbs",Vector2(-5.066,2.193),Vector2(.6,.562))
	_fixed("bonsai",Vector2(3.459,-6.867),Vector2(.731,.755))
	# Short sight-line waypoints keep the path to each part of the floor
	# readable. Paths are validated with a swept capsule, including corners.
	for x in [-3.887,-.093,3.462,7.996,11.647,15.217]:
		for z in [-5.323,-2.661,.363,3.113,5.944]:_portal(Vector2(x,z))
	for z in [-1.118,.251,2.197,4.17]:_portal(Vector2(2.798,z))

func _portal(p:Vector2):
	portals.append(p)

# Segment against an axis-aligned rectangle. Keep the endpoint tolerance
# below a millimetre so a guide point never cuts through a clipped corner.
static func _through(a:Vector2,b:Vector2,rect:Rect2)->bool:
	if maxf(a.x,b.x)<rect.position.x or minf(a.x,b.x)>rect.end.x or maxf(a.y,b.y)<rect.position.y or minf(a.y,b.y)>rect.end.y:return false
	var delta:=b-a
	var first:=.0001
	var last:=.9999
	for i in 2:
		if absf(delta[i])<.00001:
			if a[i]<rect.position[i] or a[i]>rect.end[i]:return false
		else:
			var t0:float=(rect.position[i]-a[i])/delta[i]
			var t1:float=(rect.end[i]-a[i])/delta[i]
			first=maxf(first,minf(t0,t1))
			last=minf(last,maxf(t0,t1))
			if first>last:return false
	return true

func _clear(a:Vector2,b:Vector2)->bool:
	for rect in padded:
		if _through(a,b,rect):return false
	return true

func open(p:Vector2)->bool:
	if not bounds.grow(-WALKER).has_point(p):return false
	for area in padded:
		if area.has_point(p):return false
	return true

func _network():
	# Precompute visibility and shortest distance to every interaction.
	# No pathfinding or temporary waypoint arrays are needed per frame.
	var candidates:=portals
	portals=PackedVector2Array()
	for rect in fixtures:
		var grown:=rect.grow(.404)
		for p in [grown.position,grown.end,Vector2(grown.position.x,grown.end.y),Vector2(grown.end.x,grown.position.y)]:
			candidates.append(p)
	for p in candidates:
		if open(p) and not portals.has(p):portals.append(p)
	var n:=portals.size()
	var links:Array[PackedFloat32Array]=[]
	for i in n:
		var row:=PackedFloat32Array()
		row.resize(n)
		for j in i:
			var edge:=portals[i].distance_to(portals[j]) if _clear(portals[i],portals[j]) else INF
			row[j]=edge
			links[j][i]=edge
		links.append(row)
	for key in anchors:
		var target:Vector2=anchors[key].approach
		var distance:=PackedFloat32Array()
		distance.resize(n)
		for i in n:distance[i]=target.distance_to(portals[i]) if _clear(target,portals[i]) else INF
		var settled:=PackedByteArray()
		settled.resize(n)
		for step in n:
			var best:=-1
			var cost:=INF
			for i in n:
				if not settled[i] and distance[i]<cost:
					cost=distance[i]
					best=i
			if best<0:break
			settled[best]=1
			for i in n:
				if settled[i]:continue
				distance[i]=minf(distance[i],cost+links[best][i])
		weights[key]=distance

func _free_origin(foot:Vector2)->Vector2:
	var p:=foot
	for rect in padded:
		if not rect.has_point(p):continue
		var q:=p-rect.get_center()
		var gap:=rect.size*.5-q.abs()
		var axis:=0 if gap.x<gap.y else 1
		p[axis]+=signf(q[axis])*(gap[axis]+.011)
	return p

func guide(body_at:Vector3,key:String)->Vector2:
	if key!=_goal or _from.distance_squared_to(body_at)>.0004:
		_goal=key
		_from=body_at
		_point=route(body_at,key)
	return _point

func route(body_at:Vector3,key:String)->Vector2:
	if not anchors.has(key):return Vector2.ZERO
	var p:=Vector2(body_at.x,body_at.z)-shift
	if works and body_at.y>.064:
		if p.x>STEP_END and p.y<STEP_Z-.247:return shift+Vector2(maxf(p.x,STEP_END+.631),STEP_Z)
		return shift+Vector2(STEP_X-.72,STEP_Z)
	var dest:Dictionary=anchors[key]
	var end:Vector2=dest.approach
	var foot:=_free_origin(p)
	if _clear(foot,end):
		# Turn toward the actual face once it is safe to approach. At
		# grazing angles keep the intermediate point slightly off the desk.
		var travel:Vector2=dest.at-foot
		var stop:=foot.move_toward(dest.at,maxf(0.,travel.length()-.577))
		if travel.dot(dest.normal)<-.315*travel.length() and open(stop) and _clear(foot,stop):
			return dest.at+shift
		return end+shift
	var distance:PackedFloat32Array=weights[key]
	var value:=INF
	var via:=end
	for i in portals.size():
		var span:=foot.distance_to(portals[i])
		if span<.096 or span+distance[i]>=value:continue
		if _clear(foot,portals[i]):
			value=span+distance[i]
			via=portals[i]
	return via+shift

func enabled(key:String,last:Dictionary)->bool:
	if key=="delivery":return last.get("delivery",false)
	if key=="rent":return last.get("rent",false) and not last.get("delivery",false)
	return anchors.has(key)

func pick(body:CharacterBody3D,last:Dictionary)->String:
	if body.position.y>.161:return ""
	var p:=Vector2(body.position.x,body.position.z)-shift
	var dir:=Vector2(-body.basis.z.x,-body.basis.z.z)
	var best:=""
	var score:=INF
	for key in anchors:
		if not enabled(key,last):continue
		var record:Dictionary=anchors[key]
		var d:Vector2=record.at-p
		var n:Vector2=record.normal
		var front:float=-d.dot(n)
		if front<.033 or front>2.038:continue
		# Rosa's jar is a small point of interest on the same counter.
		# It must never capture the normal customer or courier direction.
		if key=="biscuits":
			if d.length_squared()<2.14 and absf(dir.angle_to(d))<.119:return key
			continue
		if key in ["lab_photo","sky_map"] and (absf(dir.angle_to(d))>.412 or d.length_squared()>3.148):continue
		var right:=n.orthogonal()
		var edge:=d-right*clampf(d.dot(right),-record.span,record.span)
		if edge.length_squared()>4.16:continue
		var angle:=minf(absf(dir.angle_to(edge)),absf(dir.angle_to(d)))
		if angle>.779:continue
		var candidate:=angle*1.864+.725*edge.length()+.174*d.length()
		if candidate<score:
			score=candidate
			best=key
	if best!="" or not works:return best
	var to:=p+dir*1.94
	for i in ROWS.size():
		if _through(p,to,records["line"+str(i)]):return "automation"
	return ""
