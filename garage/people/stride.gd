## Footprints in driveway space. A contact stays fixed until that foot's next swing.
extends RefCounted

const STEP := .46
const STANCE := .112
var center := Transform3D.IDENTITY
var feet: Array[Transform3D] = []
var walking := 0.0
var shift := 0.0
var pitch := 0.0
var stride := 0.0
var pace := 1.0

var _planted: Array[Transform3D] = []
var _steps: Array[Transform3D] = []
var _swing := 0
var _time := 0.0
var _duration := 0.0
var _start: Transform3D
var _end: Transform3D
var _stance := STANCE
var _stagger := .035


func reset(at: Vector3, width: float, stagger: float, yaw := 0.) -> void:
	_stance = width
	_stagger = stagger
	center = Transform3D(Basis(Vector3.UP,yaw), at)
	_steps.clear()
	_planted.assign([center,center])
	feet.assign([_foot(0,center),_foot(1,center)])
	walking = 0
	_time = 0
	shift = 0.
	pitch = 0.
	stride = 0.


func _foot(id: int, place: Transform3D) -> Transform3D:
	var side := -1.0 if id == 0 else 1.0
	return place.translated_local(Vector3(_stance*side, 0, -.044 + _stagger*side))


func active() -> bool:
	return not _steps.is_empty()


func duration() -> float:
	var last := center
	var planted := center
	var seconds := 0.0
	for heel in _steps:
		var next := planted.interpolate_with(heel,.5)
		seconds += _step_duration(last.origin.distance_to(next.origin))
		last = next
		planted = heel
	return seconds


func _step_duration(travel: float) -> float:
	return clampf(.206+travel*.39,.246,.43)/pace


func route(waypoints: Array[Vector3], headings: Array[float]) -> void:
	assert(not active() and waypoints.size() == headings.size())
	if waypoints.is_empty():
		return
	var start := center
	_swing = 0 if waypoints.front().x < center.origin.x else 1
	for i in waypoints.size():
		var goal := Transform3D(Basis(Vector3.UP,headings[i]),waypoints[i])
		var turn := start.basis.get_rotation_quaternion().angle_to(goal.basis.get_rotation_quaternion())
		var distance := start.origin.distance_to(goal.origin)
		var count := ceili(maxf(distance/STEP,turn/1.06))
		for j in count:
			_steps.append(start.interpolate_with(goal,float(j+1)/count))
		start = goal
	if active():
		_steps.append(start)
		_begin()


func _begin() -> void:
	_start = center
	_end = _planted[1-_swing].interpolate_with(_steps.front(),.5)
	var travel := _start.origin.distance_to(_end.origin)
	_duration = _step_duration(travel)


func advance(dt: float) -> void:
	walking = move_toward(walking,1.0 if active() else 0.0,dt*4.7)
	shift = 0
	pitch = 0
	if not active():
		return
	_time += dt
	while _time >= _duration:
		_time -= _duration
		center = _end
		_planted[_swing] = _steps.pop_front()
		feet[_swing] = _foot(_swing,_planted[_swing])
		_swing = 1-_swing
		if not active():
			_time = 0
			stride = 0
			return
		_begin()
	var t := _time / _duration
	var arc := sin(t*PI)
	center = _start.interpolate_with(_end,t)
	var heel := _foot(_swing,_planted[_swing])
	var goal := _foot(_swing,_steps.front())
	var moving := heel.interpolate_with(goal,smoothstep(.045,.985,t))
	var reach := clampf(heel.origin.distance_to(goal.origin)/(.97*STEP*2.0),.16,1.0)
	# Roll off the toe, then lead with the heel. Lift at both ends of the shoe
	# compensates for the pivot being at the ankle instead of at the sole.
	pitch = reach * (.43*sin(2*PI*t)+.13*arc)
	moving.origin.y += (.024+.052*reach)*arc*arc + maxf(.146*pitch,-.066*pitch)
	moving.basis *= Basis(Vector3.RIGHT,pitch)
	feet[_swing] = moving
	shift = (1.0 if _swing == 0 else -1.0)*arc
	var lead := center.basis.z.dot(feet[1].origin-feet[0].origin)-2*_stagger
	stride = clampf(lead / STEP,-1.0,1.0)
