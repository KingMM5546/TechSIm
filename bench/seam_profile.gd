extends RefCounted
## Coordinates in centimetres on the closed lower rim. The blade follows the
## visible lip on the far side instead of disappearing behind the upper shell.
const Seam=preload("res://bench/seam.gd")
const Devices=preload("res://shop/new_devices.gd")
const Shell=preload("res://bench/neighborhood/enclosures.gd")
const SAMPLES:=384
const UNIT:=36
# production/arc_body.py, including both finger valleys below the centre bridge.
const GRIP:=[
	[Vector2(0,-3.94),Vector2(1.1,-3.94),Vector2(4.53,-4.16),Vector2(5.34,-4.08)],
	[Vector2(5.34,-4.08),Vector2(6.83,-3.93),Vector2(7.28,-2.44),Vector2(7.75,-.60)],
	[Vector2(7.75,-.60),Vector2(8.19,.98),Vector2(8.55,3.21),Vector2(7.92,4.58)],
	[Vector2(7.92,4.58),Vector2(7.38,5.76),Vector2(6.18,5.56),Vector2(5.58,4.66)],
	[Vector2(5.58,4.66),Vector2(4.32,2.65),Vector2(4.26,2.37),Vector2(2.92,2.32)],
	[Vector2(2.92,2.32),Vector2(2.07,2.29),Vector2(.87,2.27),Vector2(0,2.27)]]
# production/gear.py. Half-size, corner radius, split height and rim thickness.
const LARGE:={
	"console":[Vector2(14.705,11.2),3.958,5.877,.465],
	"pc":[Vector2(13.007,14.3845),1.012,20.791,.302],
	"tv":[Vector2(24.925,14.884),.868,2.751,.3705]}

var kind:String
var rim:=PackedVector2Array()
var points:=PackedVector2Array()
var clips:=PackedInt32Array()
var split:=.12
var depth:=0.
var extent:=Vector2.ZERO
var frame:=Rect2()
var bounds:=Rect2()
var stroke_limit:=0.
var bite:=0
var _lens:=Transform3D.IDENTITY
var _size:=0.

func _init(id:String):
	kind=id
	var path:=PackedVector2Array()
	if kind=="pad":
		extent=Vector2(8.26,5.42)
		for segment in GRIP:
			for i in 17:
				path.push_back(segment[0].bezier_interpolate(segment[1],segment[2],segment[3],float(i)/17.))
		var last:=path.size()-1
		path.push_back(Vector2(0,2.27))
		for i in range(last,-1,-1): path.push_back(path[i]*Vector2(-1,1))
	else:
		var radius:float
		if kind in LARGE:
			var dims:Array=LARGE[kind]
			extent=dims[0]
			radius=dims[1]
			split=dims[2]
			depth=dims[3]
		else:
			extent=Devices.EXTENT[kind]-Vector2.ONE*.023
			radius=Shell.CASE[kind][3]
			depth=Shell.lid_depth(kind)
			split=Devices.HEIGHT[kind]-depth
		if kind=="mouse":
			for i in 120: path.push_back(Vector2.from_angle(TAU*i/120.-PI*.5)*extent)
			path.push_back(path[0])
		else:
			var center:=Vector2(0,-.544 if kind=="pc" else 0.)
			path.push_back(center-Vector2(0,extent.y))
			var sides:=[Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]
			for corner in 4:
				var axis:Vector2=center+(extent-Vector2.ONE*radius)*sides[corner]
				for i in 17: path.push_back(axis+Vector2.from_angle((corner-1.+i/16.)*PI*.5)*radius)
			path.push_back(path[0])
	var length:=_sample(path)
	if kind=="pad":
		# The six molded tabs in the exported ARC rear, mirrored left to right.
		for x in [-1.,1.]:
			for site in [Vector2(2.3,-3.76),Vector2(4.,-3.76),Vector2(3.,2.13)]:
				var best:=INF
				var index:=0
				for i in SAMPLES:
					var d:=rim[i].distance_squared_to(site*Vector2(x,1.))
					if d<best:
						best=d
						index=i
				clips.push_back(index*UNIT)
		clips.sort()
	else:
		var count:=clampi(roundi(length/19.),3,6)*2
		for i in count: clips.push_back(roundi(Seam.LENGTH*(i+.5)/count))

func _sample(raw:PackedVector2Array) -> float:
	var length:=0.
	var dist:=PackedFloat32Array([0.])
	for i in range(1,raw.size()):
		length+=raw[i-1].distance_to(raw[i])
		dist.push_back(length)
	var j:=0
	for i in SAMPLES:
		var u:=i*length/SAMPLES
		while dist[j+1]<u: j+=1
		rim.push_back(raw[j].lerp(raw[j+1],inverse_lerp(dist[j],dist[j+1],u)))
	return length

func project(camera:Camera3D,body:Node3D):
	var lens:=camera.global_transform.affine_inverse()*body.global_transform
	var screen:=camera.get_viewport().get_visible_rect()
	if lens==_lens and camera.size==_size and screen==frame: return
	_lens=lens
	_size=camera.size
	frame=screen
	var scale:=frame.size.y/_size
	var center:=frame.get_center()
	var flat:=PackedVector2Array()
	for p in rim:
		var v:=lens*Vector3(p.x,split,p.y)
		flat.push_back(center+Vector2(v.x,-v.y)*scale)
	var rise:=-lens.basis.y.y
	points.resize(SAMPLES+1)
	var length:=0.
	for i in SAMPLES:
		var outward:=(flat[(i+1)%SAMPLES]-flat[i-1]).orthogonal().normalized()
		var up:=maxf(0.,outward.y*rise)
		var lip:=depth*up
		if kind=="pad":
			# Support of the rolled bevel at the current lens angle. Using only
			# the split plane here hides up to a centimetre of the far shoulder.
			lip=maxf(0.,maxf(.56*up-.008,maxf(.98*up-.042,maxf(1.264*up-.11,1.475*up-.195))))
		points[i]=flat[i]+outward*(lip*scale)
		if i==0: bounds=Rect2(points[i],Vector2.ZERO)
		else:
			bounds=bounds.expand(points[i])
			length+=points[i-1].distance_to(points[i])
	points[SAMPLES]=points[0]
	length+=points[SAMPLES-1].distance_to(points[0])
	stroke_limit=clampf(length*.073,40.,138.)
	bite=clampi(roundi(Seam.LENGTH*6./length),1,69)

func point(at:int) -> Vector2:
	var u:=float(posmod(at,Seam.LENGTH))/UNIT
	var i:=floori(u)
	return points[i].lerp(points[i+1],u-i)

func outward(at:int) -> Vector2:
	return (point(at+3*UNIT)-point(at-3*UNIT)).orthogonal().normalized()

func local(at:int) -> Vector2:
	return rim[roundi(float(posmod(at,Seam.LENGTH))/UNIT)%SAMPLES]

func contact(at:int) -> Vector3:
	var p:=local(at)
	var h:=split
	if kind=="pad" and p.y< -3.1:
		# Each shoulder button projects beyond the rolled lip. Run along its
		# recess instead of sending the blade underneath the entire trigger.
		var edge:=absf(p.x)
		var shoulder:=smoothstep(2.91,3.39,edge)*(1.-smoothstep(6.27,6.75,edge))
		h+=.965*shoulder*(1.-smoothstep(-3.61,-3.1,p.y))
	return Vector3(p.x,h,p.y)

func tolerance(assist:bool) -> float:
	var width:=minf(bounds.size.x,bounds.size.y)
	return clampf(width*.20,9.,31.) if assist else clampf(width*.141,6.,22.)

func nearest(cursor:Vector2,radius:float) -> int:
	if not frame.has_point(cursor) or not bounds.grow(radius).has_point(cursor): return -1
	var best:=radius*radius
	var value:=-1
	for i in SAMPLES:
		var p:=Geometry2D.get_closest_point_to_segment(cursor,points[i],points[i+1])
		var d:=cursor.distance_squared_to(p)
		if d>=best: continue
		best=d
		var axis:=points[i+1]-points[i]
		var t:=(p-points[i]).dot(axis)/maxf(axis.length_squared(),.00001)
		value=roundi((i+t)*UNIT)%Seam.LENGTH
	return value

func follows(a:int,b:int,from:Vector2,to:Vector2,assist:bool) -> bool:
	var n:=Seam.delta(a,b)
	if absi(n)>Seam.MAX_STEP or from.distance_to(to)>stroke_limit: return false
	# The whole bent section, not just its ends, must be within reach of this
	# straight pointer sample. This stops chords across corners and grips.
	var radius:=tolerance(assist)
	var start_point:=point(a)
	var finish:=point(b)
	if start_point.distance_to(finish)>stroke_limit: return false
	var cut:=minf(radius*.70,13.)
	var steps:=ceili(absf(float(n))/(UNIT*1.5))
	for i in range(1,steps):
		var p:=point(a+roundi(float(n)*i/steps))
		if Geometry2D.get_closest_point_to_segment(p,start_point,finish).distance_to(p)>cut: return false
		if Geometry2D.get_closest_point_to_segment(p,from,to).distance_to(p)>radius+1.: return false
	return true

func line(a:int,n:int) -> PackedVector2Array:
	var section:=PackedVector2Array([point(a)])
	for i in range(a+UNIT-a%UNIT,a+n,UNIT): section.push_back(points[(i/UNIT)%SAMPLES])
	section.push_back(point(a+n))
	return section
