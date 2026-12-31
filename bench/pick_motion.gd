extends RefCounted
## Bench adapter for the nylon tool. All input paths, including keyboard
## access, visit the same projected seam and feed the same interval solver.
const Seam=preload("res://bench/seam.gd")
const Profile=preload("res://bench/seam_profile.gd")
const Visual=preload("res://bench/pick_visual.gd")

var profile:Profile
var trace:=Seam.new()
var visual:=Visual.new()
var latch:=false
var slipped:=false
var _previous:=Vector2.ZERO
var _moved:=false
var _aim:=-1

func _init(kind:String):
	profile=Profile.new(kind)

func project(b):
	profile.project(b.camera,b.model.pad)

func path(b,reverse:bool,steps:int) -> PackedVector2Array:
	project(b)
	var route:=PackedVector2Array()
	var origin:=Seam.start(b.r) if reverse else Seam.end(b.r)
	var count:=clampi(steps,4,Seam.LENGTH)
	var direction:=-1 if reverse else 1
	for i in count+1:
		route.push_back(profile.point(origin+direction*roundi(float(i)*Seam.LENGTH/count)))
	return route

func target(b) -> Vector2:
	project(b)
	if b.r.has("seam"):
		for at in [Seam.end(b.r),Seam.start(b.r)]:
			var p:=profile.point(at)
			if profile.frame.has_point(p): return p
	else:
		for i in range(0,Profile.SAMPLES,4):
			if profile.frame.has_point(profile.points[i]): return profile.points[i]
	return Vector2.INF

func hit(b,p:Vector2) -> bool:
	project(b)
	return profile.nearest(p,profile.tolerance(b.assist))>=0

func _insertion(b,at:int) -> int:
	if at<0: return -1
	if not b.r.has("seam") or Seam.contains(b.r,at): return at
	var a:=Seam.start(b.r)
	var z:=Seam.end(b.r)
	var closer:=a if absi(Seam.delta(at,a))<absi(Seam.delta(at,z)) else z
	if _at_end(b,closer,at,b.cursor): return closer
	return -1

func _at_end(b,anchor:int,at:int,p:Vector2) -> bool:
	# The narrow gold end glides under a slightly offset cursor. The wider
	# side-to-side tolerance should never grant a free jump along the rim.
	var end:=profile.point(anchor)
	var slack:=9. if b.assist else 6.5
	return end.distance_to(p)<=profile.tolerance(b.assist) and end.distance_to(profile.point(at))<=slack

func press(b) -> bool:
	project(b)
	var near:=profile.nearest(b.cursor,profile.tolerance(b.assist))
	if near<0: return false
	var at:=_insertion(b,near)
	if not trace.begin(b.r,at,true):
		b.feedback.emit("Resume at either gold end of the open seam.",false)
		return true
	b.drag={"seam":true,"id":"rear","start":b.cursor,"precision":true}
	_previous=b.cursor
	_moved=false
	latch=false
	slipped=false
	b.sound.emit("device_camera_unlock")
	b.pointer.queue_redraw()
	return true

func interrupt(b):
	if not b.seam_active(): return
	b.drag={}
	latch=false
	slipped=false
	_aim=-1
	if trace.changed: b.changed.emit()
	trace=Seam.new()
	b.pointer.queue_redraw()

func input(b,e:InputEvent):
	if e is InputEventMouseButton:
		if e.button_index!=MOUSE_BUTTON_LEFT or e.pressed!=latch: return
		if b.assist and not latch and not _moved and b.cursor.distance_to(e.position)<4.:
			latch=true
			trace.single=false
			b.pointer.queue_redraw()
			return
		interrupt(b)
		return
	if not e is InputEventMouseMotion: return
	if not latch and not (e.button_mask&MOUSE_BUTTON_MASK_LEFT):
		interrupt(b)
		return
	b.cursor=e.position
	if _moved or b.cursor.distance_to(_previous)>=2.:
		_moved=true
		_move(b,b.cursor,profile.nearest(b.cursor,profile.tolerance(b.assist)))
	b.pointer.queue_redraw()

func _move(b,p:Vector2,at:int):
	if slipped:
		# A cut across a corner cannot buy a new grip. Bring the tip back.
		if at>=0 and _at_end(b,trace.head,at,p):
			slipped=false
			_previous=p
		return
	if at<0 or not profile.follows(trace.head,at,_previous,p,b.assist):
		slipped=true
		trace.single=false
		return
	var a:=Seam.start(b.r)
	var n:=Seam.span(b.r)
	if not trace.advance(b.r,at,profile.bite): return
	_previous=p
	if trace.complete:
		b.drag={}
		latch=false
		_aim=-1
		b.act("rear","",0.)
		trace=Seam.new()
	elif n!=Seam.span(b.r):
		visual.advance(b,profile,a,n)

func step(b):
	# Enter seats one short section at a time. No hidden or off-screen work.
	project(b)
	var at:=Seam.end(b.r)
	var dir:=1
	if not b.r.has("seam"):
		var p:=target(b)
		at=profile.nearest(p,1.) if p.is_finite() else -1
	elif not profile.frame.has_point(profile.point(at+Profile.UNIT)) or not profile.frame.has_point(profile.point(at)):
		at=Seam.start(b.r)
		dir=-1
	if at<0 or not profile.frame.has_point(profile.point(at)) or not profile.frame.has_point(profile.point(at+dir*Profile.UNIT)):
		b.feedback.emit("Recenter the view to reach the next clip.",false)
		return
	if not trace.begin(b.r,at,false): return
	b.drag={"seam":true,"id":"rear","start":profile.point(at),"precision":true}
	_previous=profile.point(at)
	for i in range(1,33):
		var next:=posmod(at+dir*Profile.UNIT*i,Seam.LENGTH)
		b.cursor=profile.point(next)
		if not profile.frame.has_point(b.cursor): break
		_move(b,b.cursor,next)
		if not b.seam_active(): return
	interrupt(b)

func process(b) -> bool:
	project(b)
	_aim=trace.head if b.seam_active() else _insertion(b,profile.nearest(b.cursor,profile.tolerance(b.assist)))
	visual.pose(b,profile)
	if _aim<0 or slipped or b.drag.get("right",false): return false
	var edge:Vector3=b.model.pad.to_global(profile.contact(_aim))
	b.held.follow_seam(b.camera,profile.point(_aim),profile.outward(_aim),edge,b.seam_active(),visual.kick(b))
	return true

func draw(b):
	visual.draw(b,profile,trace.head if b.seam_active() else _aim,slipped)

func task(b) -> String:
	if slipped: return "Return the pick to the marked point."
	if latch: return "Slide around the rim. Tap again to stop."
	if b.seam_active(): return "Follow the seam back to your start."
	if b.r.has("seam"): return "Continue from either gold end."
	if b.assist: return "Tap the rim and follow the seam."
	return "Hold and slide along the whole seam."

func detail(b) -> String:
	if b.assist: return "Or press Enter for one short section."
	if slipped: return "Your open section is safe."
	if b.seam_active() or b.r.has("seam"): return "Lift to pause. Your progress is saved."
	return "Start at any edge. Go either way."
