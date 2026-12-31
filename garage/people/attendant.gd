## Reuses the customer skeleton without creating a ticket, device, or transaction.
## Scripted gestures only. Business and collection state belong to the shop.
extends Node3D

const Customer = preload("customer.gd")
const Resident = preload("resident.gd")
const Pose = preload("pose.gd")
const Handoff = preload("handoff.gd")
const Stride = preload("stride.gd")
var owner_name: String
var walk := Stride.new()
var pose: Pose
var motion: Handoff
var _rests: Array[MeshInstance3D] = []
var _base: String
var _width := .11
var _offset := .02
var _clock := 0.
var _wave := -2.
var _at_counter := false
var gestures := true


func setup(who: String, at: Vector3, yaw := 0.) -> void:
	owner_name = who
	_base = Resident.face(who)
	name = who
	var skin := Resident.actor(who)
	add_child(skin)
	motion = Handoff.new(_base,false,"pad")
	motion.device_visible = false
	motion.unladen = 1.
	motion.weight = 0.
	pose = Pose.new(skin,_base,.873+float(who.hash()%114)*.043,motion)
	pose.characterize(who,who=="Rosa")
	_width = .154 if _base=="Sam" else (.098 if _base=="Eli" else .106)
	_offset = Customer.SWAY[_base]
	for i in 2:
		var patch := Customer._contact()
		add_child(patch)
		_rests.append(patch)
	reset(at,yaw)


func reset(at: Vector3, yaw := 0.) -> void:
	walk.reset(at,_width,_offset,yaw)
	walk.pace = 1.
	transform = walk.center
	_at_counter = false
	advance(0.,Vector3.ZERO,false)


func travel(path: Array[Vector3], facing: Array[float], seconds: float) -> void:
	if walk.active(): reset(walk.center.origin,walk.center.basis.get_euler().y)
	walk.pace = 1.
	walk.route(path,facing)
	walk.pace = clampf(walk.duration()/maxf(.01,seconds),.64,1.93)


func wave() -> void:
	if not gestures: return
	_wave = _clock
	pose.greet()


func set_motion(enabled: bool) -> void:
	gestures = enabled
	pose.reduced(not enabled)
	if not enabled:
		_wave = -2.
		motion.wave = 0.


func load_parcel(drop: float) -> void:
	motion.packet = true
	motion.weight = .571
	motion.time = drop
	motion.unladen = smoothstep(.591,.89,drop)
	motion.bend = .753*smoothstep(.022,.476,drop)*(1.-smoothstep(.661,.993,drop))
	motion.open = motion.unladen


func unload() -> void:
	motion.packet = false
	motion.unladen = 1.
	motion.weight = 0.
	motion.bend = 0.
	motion.open = 0.


func anchor() -> Vector3:
	return to_global(Vector3(0,pose.eye_line+.23,0)) if is_visible_in_tree() else Vector3.INF


func advance(dt: float, player: Vector3, service: bool) -> void:
	if not visible: return
	_clock += dt
	if service and not _at_counter: wave()
	_at_counter = service
	walk.advance(dt)
	transform = walk.center
	var since := _clock-_wave
	motion.wave = smoothstep(0.,.479,since)*(1.-smoothstep(1.462,1.941,since))
	pose.animate(dt,walk,transform.inverse()*player,service)
	for i in 2:
		var heel := walk.center.affine_inverse()*walk.feet[i]
		var patch := _rests[i]
		var point := heel.origin+heel.basis.z*.04
		patch.position = Vector3(point.x,.008,point.z)
		patch.rotation.y = heel.basis.get_euler().y
		patch.scale = Vector3.ONE*(1.-clampf(heel.origin.y*6.4,0.,.87))
		patch.visible = heel.origin.y<.13
