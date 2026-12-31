## Physical projection of the two shop queues. Origin at the intake end of
## the driveway. +Z faces the shop, +X is the right lane as seen by the player.
## Only Shop issues tickets, decides arrival order and accepts handoffs.
extends Node3D

signal exchange_completed(who: String, id: int, pickup: bool)

const Customer = preload("people/customer.gd")
const Handoff = preload("people/handoff.gd")
const APPROACH_TIME := 8.8
const DROP := 0
const PICKUP := 1
const LATERAL := [0.,-.544,.367,.146,-.721]
const GAP := 1.17
const EXIT_CLEAR := 1.77

var _drop: Array[Customer] = []
var _pickup: Array[Customer] = []
var _exiting: Array[Customer] = []
var _reports := {}
var _scheduled: Array = []
var _inbound: Array = []
var _kinds := {}
var _serials := {}
var _issued := {}
var _by_bay:={}
var _next_claim:={}
var _deferred_claims:={}
var _clock := 0.0
var _day := -1
var _closed := false
var _transfers := {}
var _motion := true


func set_motion(enabled: bool) -> void:
	_motion = enabled
	for line in [_drop,_pickup,_exiting]:
		for actor: Customer in line:
			actor.pose.reduced(not enabled)


func finish_drop(id: int, who: String) -> void:
	var actor: Customer = _transfers.get(id)
	if not actor or actor.owner_name!=who or actor.is_pickup: return
	actor.finish_drop()
	_transfers.erase(id)
	exchange_completed.emit(who,id,false)


func speak(who: String, seconds: float) -> void:
	for line in [_drop,_pickup]:
		for actor: Customer in line:
			if actor.owner_name==who and not actor.leaving:
				actor.pose.speak(seconds)


func visitor(who: String) -> Vector3:
	for list in [_drop,_pickup]:
		for actor in list:
			if actor.owner_name==who and not actor.leaving:
				return actor.to_global(Vector3(0,actor.pose.eye_line+.245,0))
	return Vector3.INF


## Sight line for pedestrians waiting beside the driveway. Checking both
## departures and new arrivals keeps pets clear of courier and service traffic.
func crossing() -> bool:
	for line in [_drop,_pickup,_exiting]:
		for actor: Customer in line:
			var at := actor.position
			if actor.leaving:
				if at.z<=-3.37 and at.x>=-3.15 and at.x<=4.16: return true
			elif at.z< -6.714: return true
	return false


func at_counter(who:String,pickup:bool) -> bool:
	var line:=_pickup if pickup else _drop
	if line.is_empty(): return false
	var actor:Customer=line.front()
	return actor.owner_name==who and not actor.served and actor.waiting(_slot(PICKUP if pickup else DROP,0))


func is_exchanging(id: int, who := "") -> bool:
	return _transfers.has(id) and (who.is_empty() or _transfers[id].owner_name==who)


## The paid item starts in the player's hand. Preserve its scale and orientation
## before the staging manager releases that model in the same sync.
func begin_return(id: int, world: Transform3D) -> void:
	if _pickup.is_empty():
		return
	var actor: Customer = _pickup.front()
	if actor.ticket==id and not actor.served and actor.waiting(_slot(PICKUP,0)):
		actor.receive_from(world)


func sync(data: Dictionary) -> void:
	var date := int(data.get("day",1))
	var tickets: Dictionary = data.get("tickets",{})
	# A paid receipt frees exactly one shelf bay. Keep the other customers
	# and any ongoing return gestures on their feet, in both lanes.
	_by_bay.clear()
	_next_claim.clear()
	_deferred_claims.clear()
	for job in data.get("jobs",[]):
		_by_bay[job.id]=job
	var reset := date != _day
	if reset:
		_clear()
	_day = date
	_closed = data.get("closed",false)
	_issued = tickets.duplicate()
	_kinds = data.get("kinds",{}).duplicate()
	_serials = data.get("serials",{}).duplicate()
	_inbound = data.get("drop_eta",[]).duplicate(true)
	_inbound.sort_custom(func(a,b): return a.eta < b.eta)
	_scheduled = data.get("approaching",[]).duplicate(true)
	_scheduled.sort_custom(func(a,b):
		if a.eta == b.eta:
			return a.id < b.id
		return a.eta < b.eta)
	_reports.clear()
	if not _closed:
		for who in data.get("queue",[]):
			_reports[who] = DROP
			if not _find(_drop,who):
				_add(who,DROP,0,reset)
		for record in _inbound:
			_reports[record.name] = DROP
	for record in data.get("pickups",[]):
		if _next_claim.has(record.name): continue
		_next_claim[record.name]=record.id
		_reports[record.name] = PICKUP
		var claimant:=_find(_pickup,record.name)
		if not claimant:
			_add(record.name,PICKUP,int(record.id),reset)
		elif claimant.ticket!=record.id:
			# A skipped wait can make the second appointment current while
			# the first return is still being animated.
			_deferred_claims[record.name]=record.id
	for record in _scheduled:
		if not _next_claim.has(record.name):
			_next_claim[record.name]=record.id
		_reports[record.name] = PICKUP
	for actor in _drop:
		actor.pending = _reports.get(actor.owner_name,-1) != DROP
		if actor.pending and not actor.transferred and _issued.has(actor.owner_name):
			actor.ticket = int(_issued[actor.owner_name])
			actor.set_serial(int(_serials.get(actor.owner_name,actor.ticket)))
			_transfers[actor.ticket] = actor
	for actor in _pickup:
		# An owner's next appointment must not keep their paid claim alive.
		actor.pending = _next_claim.get(actor.owner_name,-1)!=actor.ticket
		if actor.pending and not actor.transferred and not _transfers.has(actor.ticket) and not _closed:
			_transfers[actor.ticket] = actor
	_admit()


## Advance only alongside Shop.tick. Conversation, settings and paused clocks
## can continue showing idle gestures without advancing upcoming arrivals.
func advance_clock(dt: float) -> void:
	if dt <= 0.0:
		return
	_clock += dt
	for records in [_scheduled,_inbound]:
		for record in records:
			record.eta = maxf(0,record.eta-dt)
	_admit()


func _admit() -> void:
	if not _closed:
		for record in _inbound:
			if record.eta > APPROACH_TIME:
				break
			if not _find(_drop,record.name):
				_add(record.name,DROP,0,false,record.eta)
	for record in _scheduled:
		if record.eta > APPROACH_TIME:
			break
		if _next_claim.get(record.name)==record.id and not _find(_pickup,record.name):
			_add(record.name,PICKUP,int(record.id),false,record.eta)


func _add(who: String, lane: int, id: int, present: bool, eta := 0.0) -> void:
	if who.is_empty(): return
	var queue := _pickup if lane==PICKUP else _drop
	var at := _slot(lane,queue.size())
	if lane==PICKUP:
		# Sleeping or a rapid completed repair can overlap the visual departure.
		# Transfer the actor without ever showing two copies of a neighbor.
		var old := _find(_drop,who)
		if old:
			if _transfers.get(old.ticket)==old: _transfers.erase(old.ticket)
			_drop.erase(old)
			old.free()
		old = _find(_exiting,who)
		if old:
			_exiting.erase(old)
			old.free()
	var actor := Customer.new()
	var start := at
	var side := -1. if lane==PICKUP else 1.
	var corner := Vector3(1.491*side,0,-8.401)
	var turn := Vector3(.961*side,0,-7.39)
	if not present:
		# Approach along the curb edge. A paid customer can leave on the
		# inside of the same sidewalk, even if both reach the bend together.
		start = Vector3(2.94*side,0,corner.z)
		if not queue.is_empty():
			var previous: Customer = queue.back()
			if previous.position.z < -7.3:
				start.x = side*maxf(side*start.x,side*previous.position.x+1.04)
		if eta > 0.0:
			var progress := clampf(1-eta/APPROACH_TIME,0,1)
			if progress<.15:
				start = start.lerp(corner,progress/.15)
			elif progress<.26:
				start = corner.lerp(turn,(progress-.15)/.11)
			else:
				start = turn.lerp(at,(progress-.26)/.74)
	var job:Dictionary=_by_bay.get(id,{}) if lane==PICKUP else {}
	actor.setup(who,lane==PICKUP,id,start,str(job.get("kind",_kinds.get(who,""))))
	actor.set_serial(int(job.get("serial",_serials.get(who,id))))
	actor.pose.reduced(not _motion)
	add_child(actor)
	queue.append(actor)
	if not present:
		var path: Array[Vector3] = []
		var yaw: Array[float] = []
		if start.x*side > corner.x*side:
			path.append(corner)
			yaw.append(-side*1.04)
		if start.z < turn.z:
			path.append(turn)
			yaw.append(-side*.33)
		path.append(at)
		yaw.append(0.)
		actor.walk.route(path,yaw)
		var duration := eta if eta>0 else 6.3
		actor.walk.pace = clampf(actor.walk.duration()/maxf(duration-.16,.5),.91,1.38)
	else:
		actor.take_place(at,queue.size()==1)


func _process(dt: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var target := to_local(camera.global_position) if camera else Vector3(0,1.62,2)
	for index in range(_exiting.size()-1,-1,-1):
		var actor := _exiting[index]
		actor.step(dt,target)
		if not actor.walk.active():
			_exiting.remove_at(index)
			actor.queue_free()
	_line(_drop,DROP,dt,target)
	_line(_pickup,PICKUP,dt,target)
	if _deferred_claims:
		for who in _deferred_claims.keys():
			if _find(_pickup,who): continue
			_add(who,PICKUP,_deferred_claims[who],false)
			_deferred_claims.erase(who)
	_clock = 0.


func _line(line: Array[Customer], lane: int, dt: float, target: Vector3) -> void:
	if line.is_empty():
		return
	for i in line.size():
		var actor := line[i]
		var stop := _slot(lane,i)
		actor.take_place(stop,i==0)
		if actor.pending and not actor.served and i==0 and actor.waiting(stop):
			var claim := actor.ticket
			if lane==PICKUP and _closed:
				claim = 0
				if _transfers.get(actor.ticket)==actor: _transfers.erase(actor.ticket)
			if claim > 0:
				actor.serve(claim)
			else:
				actor.depart()
		var step_time := dt
		if not actor.pending and _in_transit(actor.owner_name,actor.ticket):
			step_time = _clock
		actor.step(step_time,target)
		if actor.served and actor.motion.contact and not actor.transferred:
			actor.transferred = true
			if _transfers.get(actor.ticket)==actor:
				_transfers.erase(actor.ticket)
			exchange_completed.emit(actor.owner_name,actor.ticket,actor.is_pickup)
	var first: Customer = line.front()
	if first.leaving and absf(first.position.x) > EXIT_CLEAR:
		_exiting.append(line.pop_front())


func _in_transit(who: String, ticket:=0) -> bool:
	for records in [_scheduled,_inbound]:
		for record in records:
			if record.name == who and (not ticket or int(record.get("id",ticket))==ticket):
				return true
	return false


func _slot(lane: int, i: int) -> Vector3:
	var x := 1.046 if lane==DROP else -.795
	var shift: float = LATERAL[i%LATERAL.size()]
	return Vector3(x+shift*(1. if lane==DROP else .78),0,Handoff.STEP_UP-i*GAP)


func _find(line: Array[Customer], who: String) -> Customer:
	for actor in line:
		if actor.owner_name == who:
			return actor
	return null


func _clear() -> void:
	for child in get_children():
		child.free()
	_drop.clear()
	_pickup.clear()
	_exiting.clear()
	_transfers.clear()
	_clock = 0
