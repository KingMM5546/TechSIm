## One physical parcel at a time. Kit parks, walks up with the delivery,
## leaves the box at the trolley and returns to the van. Rosa uses the same
## private window at rent time. Both yield the two customer lanes.
extends Node3D

signal delivery_arrived

const Attendant = preload("res://garage/people/attendant.gd")
const Pieces = preload("res://garage/pieces.gd")
const Transport = preload("res://garage/transport.gd")
const BAY := Vector3(2.312,0.,-.267)
const PORCH := Vector3(2.319,.915,.831)
const VAN := Vector3(2.694,0.,-8.498)
const READY := 8.743
const DEPART := 2.626
const RIDE := 5.36
const SLIDE := .916
const EXTENT := .443
var van := Transport.new()
var kit: Attendant
var rosa: Attendant
var parcel: MeshInstance3D
var _packet: MeshInstance3D
var _motion := true
var _order := false
var _rent := false
var _time := 0.
var _release := 0.
var _rosa_clock := 0.
var _payment := 0.
var _drive_started := false
var _step_started := false
var _notified := false
var _first_sync := true
var _start_rosa := false


func setup() -> void:
	name = "Parts delivery"
	add_child(van)
	van.setup()
	parcel = Pieces.attach(self,"Parcel",PORCH)
	parcel.hide()


func _make_attendant(who: String, place: Vector3) -> Attendant:
	var person := Attendant.new()
	person.setup(who,place)
	person.set_motion(_motion)
	add_child(person)
	return person


func _prepare() -> void:
	if not kit:
		kit = _make_attendant("Kit",VAN)
		_packet = Pieces.attach(kit,"Parcel")
		_packet.hide()
	kit.set_motion(_motion)
	kit.reset(VAN)
	kit.hide()
	van.park(0.,0.)
	_time = 0.
	_release = 0.
	_step_started = false
	_drive_started = false
	_notified = false


func _owner() -> void:
	if not rosa:
		rosa = _make_attendant("Rosa",BAY)
	rosa.set_motion(_motion)
	rosa.reset(BAY)
	rosa.show()
	_payment = 0.
	_rosa_clock = 0.
	_start_rosa = false


func sync(_closed: bool, order: bool, rent: bool, reset: bool) -> void:
	if reset or _first_sync:
		_first_sync = false
		van.van.hide()
		if kit: kit.hide()
		if rosa: rosa.hide()
		parcel.hide()
		_order = false
		_rent = false
		_step_started = false
		_drive_started = false
		_notified = false
		_release = 0.
		_payment = 0.
		_start_rosa = false
	if order and not _order:
		_prepare()
	elif not order and _order:
		parcel.hide()
		_release = .001
		if not _motion:
			kit.hide()
			van.van.hide()
	if rent and not _rent:
		_start_rosa = true
	elif not rent and _rent:
		_start_rosa = false
		if rosa and rosa.visible:
			_payment = .001
			if _motion: rosa.wave()
			else: rosa.hide()
	_order = order
	_rent = rent
	if _rent and (not _order or not _motion) and _start_rosa:
		_owner()
	if not _motion:
		_still()
	elif rosa and rosa.visible:
		# Always present an idle pose on the first interaction frame.
		_approach_rosa(0.,_view())


func _view() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return to_local(camera.global_position) if camera else Vector3(2.3,1.63,2.53)


func _still() -> void:
	if _order:
		_time = READY+1.
		kit.reset(BAY)
		kit.show()
		kit.unload()
		_packet.hide()
		van.park(_time,0.)
		kit.advance(0.,_view(),true)
		_drop()
	else:
		if kit: kit.hide()
		van.van.hide()
		parcel.hide()
	if _rent and not _order:
		if _start_rosa: _owner()
		rosa.show()
		rosa.reset(BAY)
		rosa.advance(0.,_view(),true)
	elif rosa:
		rosa.hide()


func set_motion(enabled: bool) -> void:
	_motion = enabled
	van.set_motion(enabled)
	if kit: kit.set_motion(enabled)
	if rosa: rosa.set_motion(enabled)
	if not enabled: _still()


func ready_for_pickup() -> bool:
	return _order and _notified


func has_window_visit() -> bool:
	return _order or _rent or (kit and kit.visible) or (rosa and rosa.visible)


func visitor(who: String) -> Vector3:
	if who=="Kit" and kit: return kit.anchor()
	if who=="Rosa" and rosa: return rosa.anchor()
	return Vector3.INF


func speak(who: String, seconds: float) -> void:
	if who=="Kit" and kit and kit.visible: kit.pose.speak(seconds)
	if who=="Rosa" and rosa and rosa.visible: rosa.pose.speak(seconds)


func _drop() -> void:
	parcel.transform = Transform3D(Basis(Vector3.UP,.056),PORCH)
	parcel.show()
	if not _notified:
		_notified = true
		_ring.call_deferred()


func _ring() -> void:
	if ready_for_pickup(): delivery_arrived.emit()


func _inbound(t: float, dt: float, player: Vector3) -> void:
	if t<DEPART: return
	if not _step_started:
		_step_started = true
		kit.reset(VAN)
		kit.show()
		kit.travel([Vector3(2.816,0.,-7.433),Vector3(2.704,0.,-5.896),
			Vector3(2.711,0.,-2.411),BAY],[.031,-.091,.017,0.],RIDE)
		kit.load_parcel(0.)
		_packet.show()
	var act := smoothstep(DEPART+RIDE-.216,READY-.124,t)
	if t<READY:
		kit.load_parcel(act)
	else:
		kit.unload()
	kit.advance(dt,player,t>=READY-.247)
	var settle := smoothstep(READY-.556,READY,t)
	var release := smoothstep(READY-.714,READY-.403,t)
	_packet.visible = t<READY and release<1.
	_packet.transform = kit.motion.device
	if release>0. and t<READY:
		# A short slide over the roller shelf transfers from Kit's side of the
		# window to the trolley. The two models never overlap visibly.
		_packet.hide()
		parcel.visible = true
		var source := kit.transform*kit.motion.device
		var tip := Vector3(2.319,1.214,.696)
		var slide := source.interpolate_with(Transform3D(Basis(Vector3.UP,.056),tip),release)
		slide.origin = slide.origin.lerp(PORCH,settle)
		slide.origin.y += .064*sin(release*PI)
		parcel.transform = slide
	elif t>=READY:
		_drop()


func _outbound(dt: float, player: Vector3) -> void:
	_release += dt
	if not _drive_started:
		_drive_started = true
		kit.unload()
		_packet.hide()
		kit.travel([Vector3(2.687,0.,-.92),Vector3(2.565,0.,-2.231),
			Vector3(2.69,0.,-6.468),VAN],[2.52,PI,PI,PI],5.154)
	if kit.visible: kit.advance(dt,player,false)
	if not kit.walk.active() or _release>5.412:
		kit.hide()
	van.park(maxf(_time,READY),_release)
	if not van.van.visible: _release = 0.


func _approach_rosa(dt: float, player: Vector3) -> void:
	if not rosa or not rosa.visible: return
	_rosa_clock += dt
	if _payment>0.:
		_payment += dt
		if _payment>.69 and not rosa.walk.active() and rosa.position.z> -4.:
			rosa.travel([Vector3(2.669,0.,-1.034),Vector3(2.811,0.,-2.776),
				Vector3(2.763,0.,-7.246),Vector3(3.184,0.,-7.586),
				Vector3(12.644,0.,-7.696)],[2.552,PI,PI,2.056,PI*.5],12.94)
		rosa.advance(dt,player,_payment<.693)
		if _payment>1. and not rosa.walk.active():
			rosa.hide()
			_payment = 0.
		return
	var target := BAY
	if _order or (_release>0. and _release<1.):
		target = Vector3(2.922,0.,-1.804)
	var step := (target-rosa.position).length()
	if not rosa.walk.active() and step>.02:
		rosa.travel([target],[0.],1.29)
	rosa.advance(dt,player,step<.02)


func crossing() -> bool:
	return (kit and kit.visible and kit.position.z< -5.481) or (rosa and rosa.visible and rosa.position.z< -4.823 and rosa.position.x<4.415)


func advance(dt: float) -> void:
	if not _motion: return
	van.advance(dt)
	var player := _view()
	if _order:
		var prior := _time
		_time += dt
		van.park(_time,0.)
		var delta := _time-maxf(DEPART,prior) if _time>=DEPART else 0.
		_inbound(_time,delta,player)
	elif _release>0.:
		_outbound(dt,player)
	if _rent and not _order and _start_rosa and (_release<=0. or _release>.212):
		_owner()
	_approach_rosa(dt,player)


func idle(dt: float) -> void:
	if not _motion: return
	var player := _view()
	if kit and kit.visible and ready_for_pickup():
		kit.advance(dt,player,true)
	if rosa and rosa.visible and not rosa.walk.active():
		rosa.advance(dt,player,true)
