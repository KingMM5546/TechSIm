## One persistent person. The queue owns the transaction, this actor only depicts it.
extends Node3D

const Resident = preload("resident.gd")
const Props = preload("res://garage/service_props.gd")
const Footwork = preload("stride.gd")
const Pose = preload("pose.gd")
const Claim = preload("claim.gd")
const Handoff = preload("handoff.gd")
const TIMING := {"Maya":.19, "Eli":1.51, "Jo":3.79, "Sam":2.54, "Nina":5.18}
const SWAY := {"Maya":.021, "Eli":.033, "Jo":-.017, "Sam":-.01, "Nina":-.031}

var owner_name: String
var is_pickup: bool
var ticket: int
var serial: int
var pending := false
var served := false
var leaving := false
var elapsed := 0.0
var walk := Footwork.new()
var pose: Pose
var motion: Handoff
var transferred := false
var expedited := false

var _slip: Claim
var _device: Node3D
var _service := false
var _rests: Array[MeshInstance3D] = []


func setup(who: String, pickup: bool, number: int, at: Vector3, item := "") -> void:
	owner_name = who
	name = who
	is_pickup = pickup
	ticket = number
	serial = number
	var base := Resident.face(who)
	var skin := Resident.actor(who)
	add_child(skin)
	motion = Handoff.new(base,pickup,item)
	var offset: float = TIMING[base]
	if not TIMING.has(who):
		offset += (who.hash()%73)*.041
	pose = Pose.new(skin,base,offset,motion)
	pose.characterize(who,pickup)
	_device = Props.create(motion.kind,true)
	add_child(_device)
	_slip = Claim.new()
	add_child(_slip)
	_slip.number(ticket)
	var width := .155 if base=="Sam" else (.098 if base=="Eli" else .113)
	walk.reset(at,width,SWAY[base])
	walk.pace = 1.0 if pickup else motion.velocity
	position = at
	for i in 2:
		var contact := _contact()
		_rests.append(contact)
		add_child(contact)
	display(0,Vector3.ZERO)


## A soft contact patch under each shoe supplements the garage's directional shadows.
static var _contact_mesh: PlaneMesh
static func _contact() -> MeshInstance3D:
	if not _contact_mesh:
		_contact_mesh = PlaneMesh.new()
		_contact_mesh.size = Vector2(.344,.492)
		var mask := GradientTexture2D.new()
		mask.fill = GradientTexture2D.FILL_RADIAL
		mask.fill_from = Vector2(.5,.5)
		mask.fill_to = Vector2(1,.5)
		mask.gradient = Gradient.new()
		mask.gradient.colors = PackedColorArray([Color(.12,.075,.03,.52),Color(.15,.086,.041,0)])
		mask.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = mask
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_contact_mesh.material = mat
	var spot := MeshInstance3D.new()
	spot.mesh = _contact_mesh
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return spot


func waiting(at: Vector3) -> bool:
	return not walk.active() and walk.center.origin.is_equal_approx(at)


func take_place(at: Vector3, is_first: bool) -> void:
	if leaving or served or walk.active():
		return
	if waiting(at):
		if is_first and not _service:
			pose.greet()
		_service = is_first
		return
	var dir := at - walk.center.origin
	var angle := clampf(atan2(dir.x,dir.z),-.65,.65)
	var mid := walk.center.origin.lerp(at,.48)
	walk.route([mid,at],[angle,0.])


func set_serial(number: int) -> void:
	if number==serial: return
	serial = number
	_slip.number(serial)


func serve(number: int) -> void:
	if served or leaving:
		return
	served = true
	ticket = number
	if serial<=0: set_serial(number)
	elapsed = 0


func finish_drop() -> void:
	# A batch accepted from the counter may be stowed before the line has
	# moved. Show the live slip now and let each actor leave in queue order.
	if is_pickup or transferred: return
	expedited = true
	transferred = true
	_device.hide()
	_slip.show()
	motion.sample(Handoff.DURATION/motion.velocity)
	display(0.,Vector3(0.,1.6,1.8))


func receive_from(world: Transform3D) -> void:
	var local := global_transform.affine_inverse()*world
	motion.from_hand(local)
	_device.transform = local
	_device.visible = true


func depart() -> void:
	if leaving or walk.active():
		return
	leaving = true
	_service = false
	walk.pace = motion.velocity if is_pickup or not served else 1.0
	var side := -1.0 if is_pickup else 1.0
	var z := walk.center.origin.z
	var edge := 2.37*side
	# Depart on the garage side of the sidewalk to pass incoming claimants.
	var pavement := -7.596 if is_pickup else -8.0
	var points: Array[Vector3] = [
		walk.center.origin+Vector3(.25*side,0,-.096),
		Vector3(1.92*side,0,z-.273),
		Vector3(2.29*side,0,z-.703),
		Vector3(edge,0,z-1.146),
		Vector3(edge,0,-7.34),
		Vector3(2.56*side,0,-7.492 if is_pickup else -7.75),
		Vector3(3.03*side,0,pavement),
		Vector3(9.2*side,0,pavement),
	]
	var turns: Array[float] = [1.06*side,1.90*side,2.72*side,PI*side,
			PI*side,2.56*side,1.75*side,PI*.5*side]
	walk.route(points,turns)


func step(dt: float, view: Vector3) -> void:
	if served:
		if expedited: elapsed = Handoff.DURATION/motion.velocity
		elapsed += dt
		if elapsed*motion.velocity >= Handoff.DURATION:
			depart()
		elif elapsed*motion.velocity >= 1.68 and (elapsed-dt)*motion.velocity < 1.68:
			pose.greet()
	walk.advance(dt)
	transform = walk.center
	display(dt,transform.inverse()*view)


func display(dt: float, gaze: Vector3) -> void:
	motion.sample(Handoff.DURATION/motion.velocity if expedited else elapsed)
	pose.animate(dt,walk,gaze,_service)
	_device.transform = motion.device
	_slip.transform = motion.claim
	_device.visible = motion.device_visible
	_slip.visible = motion.claim_visible
	# Grounded stickers never tilt with the swinging ankle.
	for i in 2:
		var local := walk.center.inverse()*walk.feet[i]
		var point := local.origin+local.basis.z*.047
		var yaw := local.basis.get_euler().y
		var shadow := _rests[i]
		shadow.position = Vector3(point.x,.003,point.z)
		shadow.rotation.y = yaw
		shadow.visible = local.origin.y < .14
		shadow.scale = Vector3.ONE*(1.-clampf(local.origin.y*5,0,.78))
