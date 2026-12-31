extends RefCounted
## Polar travel handles circling around the pressed screw. Heading curvature
## handles a loop that starts on the perimeter. Both use screen coordinates,
## where positive angular travel means clockwise. Never add the two estimates.
const Fasteners=preload("res://bench/fasteners.gd")
const ARC=PI*.878
const DEAD=5.5
const DARK=Color("102f2df2")
const PAPER=Color("fff7e6")
const HONEY=Color("f5bf64")
const MINT=Color("86edc7")
const RUST=Color("ff9864")
var id:=""
var sign_dir:=1.
var pending:=2
var committed:=0
var pivot:=Vector2.ZERO
var current:=Vector2.ZERO
var angular:=0.
var tangent:=0.
var vector:=Vector2.ZERO
var previous:=Vector2.ZERO
var heading:=Vector2.ZERO
var segments:=0
var distance:=0.
var area_twice:=0.
var starting_spin:=0.
var extent:=0.
var sweep:=0.

func begin(b,key:String,at:Vector2):
	id=key
	sign_dir=-1. if Fasteners.loosens(b.r,key) else 1.
	if key.begins_with("screw"):
		var count:int=b.r.turns[int(key.right(1))]
		pending=count if sign_dir<0. else 2-count
	elif Fasteners.Teardown.is_stud(key): pending=Fasteners.Teardown.remaining(b.r,key)
	else: pending=1 if b.r.partial else 2
	pivot=at
	starting_spin=b.held.spin

func sample(displacement:Vector2):
	current=displacement
	var step:=displacement-previous
	if step.length()<2.6 or finished(): return
	extent=maxf(extent,displacement.length())
	distance+=step.length()
	segments+=1
	area_twice+=previous.cross(displacement)
	previous=displacement
	if displacement.length()>=DEAD and vector.length()>=DEAD:
		var delta:=vector.angle_to(displacement)
		if absf(delta)<2.36:
			angular=clampf(angular+sign_dir*delta,-PI,TAU)
	vector=displacement
	if segments>2 and heading.length()>=2.5:
		var bend:=heading.angle_to(step)
		if absf(bend)<2.06:
			tangent=clampf(tangent+sign_dir*bend,-PI,TAU)
	heading=step
	if extent>=DEAD+1.:
		sweep=minf(maxf(angular,tangent),distance/5.)
		# A natural wrist loop often starts at its edge. Coalesced mouse
		# packets can miss the very first and last tangent. A closed loop
		# with sufficient signed area certifies a complete turn even then.
		if segments>=5 and extent>DEAD*2. and displacement.length()<maxf(3.5,extent*.17):
			var circularity:=TAU*sign_dir*area_twice/(distance*distance)
			if circularity>.62: sweep=TAU

func ready()->bool:
	return not finished() and sweep>=(committed+1)*ARC

func finished()->bool:
	return committed>=pending

func reversed()->bool:
	return angular<-.98 and tangent<-.5

func progress()->float:
	return clampf(((2-pending)+maxf(float(committed),sweep/ARC))*.5,0.,1.)

static func draw(b):
	var c:Control=b.pointer
	var active:bool=b.drag.has("dial")
	var dial:Variant=b.drag.dial if active else null
	var key:String=dial.id if active else b.hover
	if not active and (b.drag or b.tool!="driver" or b.powered or b.assist or not Fasteners.is_thread(key)): return
	if not active and b.r.stage not in ["loosen","tighten","inside"]: return
	if not active:
		if key.begins_with("screw"):
			if Fasteners.reject(b.r,int(key.right(1)),b.selected,b.tech): return
		elif not Fasteners.Teardown.is_stud(key) and b.Lesson.goal(b)!=key: return
	var tip:Vector2=dial.pivot if active else b.cursor
	var center:=tip.clamp(Vector2(43,123),Vector2(1237,568))
	var dir:float=dial.sign_dir if active else (-1. if Fasteners.loosens(b.r,key) else 1.)
	var radius:=30. if active else 23.
	if not center.is_equal_approx(tip):
		c.draw_line(tip,center,DARK,5.,true)
		c.draw_line(tip,center,PAPER,1.6,true)
	c.draw_arc(center,radius,0,TAU,64,DARK,8.,true)
	c.draw_arc(center,radius,0,TAU,64,Color("849c85"),2.,true)
	var phase:float=dial.progress() if active else .18
	var tint:=MINT if active else HONEY
	if active and dial.reversed(): tint=RUST
	var start:=-PI*.5
	var end:=start+dir*maxf(.08,phase)*TAU
	c.draw_arc(center,radius,minf(start,end),maxf(start,end),62,tint,4.3,true)
	var radial:=Vector2.from_angle(end)
	var forward:=radial.orthogonal()*-dir
	var point:=center+radius*radial
	var wing:=point-forward*3.
	c.draw_colored_polygon(PackedVector2Array([point+forward*8.,wing+radial*6.,wing-radial*6.]),tint)
	if active and not dial.finished() and not b.reduced:
		var aim:Vector2=center+dial.current.limit_length(radius+5.)
		c.draw_circle(aim,5.,DARK,true,-1,true)
		c.draw_circle(aim,3.,PAPER,true,-1,true)
	if active and dial.finished():
		c.draw_circle(center,13.,DARK,true,-1,true)
		c.draw_polyline(PackedVector2Array([center+Vector2(-6,0),center+Vector2(-2,4),center+Vector2(7,-5)]),MINT,2.8,true)
