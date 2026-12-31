extends RefCounted
## Conservative visibility through real external openings. No part of a
## building is culled until its complete bounds leave both projections.
## Street axes are X across the front, +Z into the shop, in local metres.
const FRONT:=.296
const END:= -4.108
const WINDOW_MIN:=.254
const WINDOW_MAX:=2.337
const CORNER_WIDTH:=3.051
const DEPOT_WIDTH:=7.442
const MARGIN:=.139
var eye:=Vector3.INF
var active:=0
var kept:=0

static func _wedge(a:float,b:float,half:float,lo:float,hi:float,across_min:float,across_max:float,depth_min:float,depth_max:float)->bool:
	if b<=half:return true
	if depth_min>half:return false
	# Two half-spaces pass through the eye and each vertical jamb.
	# The nearer horizontal distance is clipped at the aperture itself.
	var front:=maxf(b-depth_max,b-half)
	var rear:=b-depth_min
	var left:=(lo-a)/(b-half)
	var right:=(hi-a)/(b-half)
	return a+minf(left*front,left*rear)<=across_max and a+maxf(right*front,right*rear)>=across_min

static func visible_at(p:Vector3,item:AABB,depot:bool)->bool:
	var width:=DEPOT_WIDTH if depot else CORNER_WIDTH
	var q:=item.position
	var r:=item.end
	if _wedge(p.x,p.z,FRONT,-width,width,q.x,r.x,q.z,r.z):return true
	if depot:return false
	return _wedge(p.z,p.x,END,WINDOW_MIN,WINDOW_MAX,q.z,r.z,q.x,r.x)

func reset():
	eye=Vector3.INF

func update(room):
	if not room.site:return
	var street=room._street.block
	var p:Vector3=street.to_local(room.camera.global_position)
	if eye.distance_squared_to(p)<.0009 and active==room.site:return
	eye=p
	active=room.site
	kept=0
	for i in street._parts.size():
		var item:MeshInstance3D=street._parts[i]
		var bounds:AABB=street._bounds[i]
		var show:bool=visible_at(eye,bounds.grow(MARGIN),active==2)
		if show:kept+=1
		if item.visible!=show:item.visible=show

