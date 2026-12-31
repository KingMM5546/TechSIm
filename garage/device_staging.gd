## Visual projection of existing ticket ownership. Shop remains the only source of
## pickup, payment and delivery state. Exactly one physical prop per visible job.
extends Node3D

const Props = preload("res://garage/service_props.gd")
const DEVICE := {
	"Maya":"gamepad", "Eli":"gamepad", "Jo":"console", "Sam":"pc", "Nina":"tv"
}
const ORDER := ["Maya", "Eli", "Jo", "Sam", "Nina"]
const TRAY_POS := {
	"Maya": Vector3(-.144,0.,.229), "Eli": Vector3(.144,0.,.229),
	"Jo": Vector3(-.131,0.,-.006), "Sam": Vector3(.172,0.,-.015),
	"Nina": Vector3(0.,0.,-.257)
}
const HANDOFF := Vector3(-5.01, 1.0655, -1.046)

var carried_anchor := Node3D.new()
var tray_anchor := Node3D.new()
var _clients: Node3D
var _devices := {}
var _bays: Array
var _host: CharacterBody3D
var _clock := 0.
var _gait := 0.
var _motion := 0.
var _motion_enabled := true
var _kinds := {}


func setup(host: CharacterBody3D, camera: Camera3D, clients: Node3D, bays: Array) -> void:
	_clients = clients
	_bays = bays
	_host = host
	add_child(tray_anchor)
	tray_anchor.name = "Incoming"
	tray_anchor.position = Vector3(-4.956,.915,-2.319)
	tray_anchor.rotation.y = PI*.5
	camera.add_child(carried_anchor)
	carried_anchor.name = "InHand"
	carried_anchor.position = Vector3(.076,-.0453,-.157)
	_clients.exchange_completed.connect(_handoff)
	set_process(false)


func set_motion(enabled: bool) -> void:
	_motion_enabled = enabled
	set_process(enabled and carried_anchor.get_child_count() > 0)
	if not enabled:
		_motion = 0.
		carried_anchor.position = Vector3(.076,-.0453,-.157)
		carried_anchor.rotation = Vector3.ZERO


func begin_return(previous: Dictionary, current: Dictionary) -> void:
	# Match the model transform at the instant ownership leaves the technician.
	# Stowing a job or resetting the day must never trigger a pickup gesture.
	var id := int(previous.get("carried",0))
	if id == 0 or int(current.get("carried",0)) != 0 or not _devices.has(id):
		return
	if previous.get("day",1) != current.get("day",1):
		return
	var line: Array = previous.get("pickups",[])
	var now: Array = current.get("pickups",[])
	if line.is_empty() or line[0].id != id or now.has(line[0]):
		return
	var held: Node3D = _devices[id].node
	if held.visible and held.get_parent() == carried_anchor:
		_clients.begin_return(id, held.global_transform)


func _process(delta: float) -> void:
	# Ease the held model into each step without moving the player's camera.
	var walking := clampf(Vector2(_host.velocity.x,_host.velocity.z).length()/3.5,0.,1.)
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		walking = 0.
	_motion = move_toward(_motion,walking,delta*7.5)
	_gait += delta * _motion * 7.
	_clock += delta
	carried_anchor.position = Vector3(.076+.0016*sin(_gait)*_motion,
		-.0453+.00043*sin(1.75*_clock)+.0017*cos(_gait*2.)*_motion,-.157)
	carried_anchor.rotation = Vector3(.013*cos(_gait)*_motion,0.,.017*sin(_gait)*_motion)


func _device(id: int, owner: String,job: Dictionary={}) -> Dictionary:
	var kind := Props.key(owner,str(job.get("kind",_kinds.get(owner,""))))
	var serial:=int(job.get("serial",id))
	if _devices.has(id):
		var current: Dictionary = _devices[id]
		if current.owner == owner and current.kind == kind and current.serial==serial:
			return current
		_release(id)
	var model := Props.create(kind)
	var entry := {"serial":serial,"owner":owner,"kind":kind,"node":model,"location":"","move":null}
	_devices[id] = entry
	add_child(model)
	model.name = "Job%03d"%id
	return entry


func _release(id: int) -> void:
	var entry: Dictionary = _devices[id]
	if entry.move:
		entry.move.kill()
	entry.node.free()
	_devices.erase(id)


func _tray_pose(entry: Dictionary, id: int) -> Transform3D:
	if _kinds.is_empty() and TRAY_POS.has(entry.owner):
		return Transform3D(Basis.IDENTITY,TRAY_POS[entry.owner])
	# Five numbered pads remain disjoint when the same large kind arrives twice.
	var size := Props.dimensions(entry.kind)
	var k := minf(1.,minf(.292/size.x,.186/size.z))
	var x := .16 if id%2==0 else -.16
	var z := .216-.216*floorf((id-1)*.5)
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*k),Vector3(x,0,z))


func _handoff(owner: String, id: int, pickup: bool) -> void:
	if pickup or not _devices.has(id):
		return
	var entry: Dictionary = _devices[id]
	if entry.owner != owner:
		return
	var model: Node3D = entry.node
	model.visible = true
	if entry.location != "intake":
		# A fast batch action can assign a home during the handover.
		return
	var target := _tray_pose(entry,id)
	var source := Transform3D(Basis.IDENTITY,tray_anchor.to_local(to_global(HANDOFF)))
	model.transform = source
	if not _motion_enabled:
		model.transform = target
		return
	var move := create_tween()
	entry.move = move
	move.tween_method(func(u: float):
		model.transform = source.interpolate_with(target,u).translated(Vector3.UP * (sin(u*PI)*.313)),
		0., 1., .51).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _show(entry: Dictionary, id: int, location: String) -> void:
	var waiting: bool = _clients.is_exchanging(id,entry.owner)
	if entry.location == location:
		if not waiting and not entry.node.visible:
			entry.node.visible = true
		return
	if entry.move:
		entry.move.kill()
		entry.move = null
	entry.location = location
	var model: Node3D = entry.node
	model.visible = not waiting
	model.transform = Transform3D.IDENTITY
	for instance in model.find_children("*","MeshInstance3D",true,false):
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if location == "hand" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if location == "hand":
		model.reparent(carried_anchor,false)
		# Preserve the angular size of a device at forearm distance in a shorter
		# projection, so the entire prop stays inside the movement capsule.
		match entry.kind:
			"tv":
				model.scale = Vector3.ONE*.159
				model.rotation = Vector3(-.239,-.31,.04)
				model.position.y = -.017
			"pc":
				model.scale = Vector3.ONE*.146
				model.rotation = Vector3(-.322,-.524,.059)
				model.position.y = -.018
			"console":
				model.scale = Vector3.ONE*.236
				model.rotation = Vector3(.408,-.34,.05)
				model.position.y = .001
			"gamepad":
				model.scale = Vector3.ONE*.396
				model.rotation = Vector3(.827,-.154,.091)
				model.position.y = -.002
			_:
				var dimensions := Props.dimensions(entry.kind)
				model.scale = Vector3.ONE*(.071/dimensions.length())
				model.rotation = Vector3(.865,-.182,.057)
				model.position.y = -.006
	elif location == "intake":
		model.reparent(tray_anchor,false)
		model.transform = _tray_pose(entry,id)
	else:
		model.reparent(_bays[id-1].part,false)
		if entry.kind == "gamepad":
			# Both grips touch the liner, with the rear shell nestled
			# against the moulded rubber support in slots one and two.
			model.rotation.x = .795
			model.position = Vector3(0,.03195,.0226)
		elif not Props.OLD.has(entry.kind):
			var size := Props.dimensions(entry.kind)
			model.rotation.x = .813 if size.z<.173 else .596
			model.position = Vector3(0,size.z*.5*sin(model.rotation.x)+.003,.067)


func sync(data: Dictionary) -> void:
	_kinds = data.get("kinds",{}).duplicate()
	var tickets: Dictionary = data.get("tickets",{})
	var by_bay:={}
	for job in data.get("jobs",[]):
		by_bay[job.id]=job
	var bays: Array = data.get("bays",[])
	var tray: Array = data.get("tray_ids",[])
	var hand := int(data.get("carried",0))
	var seen := {}
	for i in range(_bays.size()):
		var id := i+1
		var shelved: bool = i < bays.size() and not str(bays[i]).is_empty()
		_bays[i].part.visible = shelved
		var location := ""
		if id == hand:
			location = "hand"
		elif tray.has(id) or id == int(data.get("tray",0)):
			location = "intake"
		elif shelved:
			location = "shelf"
		if location.is_empty():
			continue
		var who: Variant = tickets.find_key(id)
		var job:Dictionary=by_bay.get(id,{})
		var owner: String = job.get("name",str(who) if who!=null else ORDER[i])
		if not _kinds.is_empty() and (location!="intake" or tray.size()>1):
			_clients.finish_drop(id,owner)
		var entry := _device(id,owner,job)
		_show(entry,id,location)
		seen[id] = true
	set_process(_motion_enabled and hand != 0)
	for id in _devices.keys():
		if not seen.has(id):
			_release(id)
