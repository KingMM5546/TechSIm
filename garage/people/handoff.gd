## Physical staging for a reversible two-handed handoff. The same path is
## sampled backwards on collection so all four objects keep their room orientation.
extends RefCounted

const Props = preload("res://garage/service_props.gd")
const MODELS := {"Maya":"gamepad","Eli":"gamepad","Jo":"console","Sam":"pc","Nina":"tv"}
const WEIGHT := {"gamepad":.10,"console":.48,"pc":1.0,"tv":.69}
const STEP_UP := .082
const MAT_Y := 1.0655
const MAT_Z := .78-STEP_UP
const DURATION := 2.22
const RELEASE := 1.065
const LIFT := .72
const RAIL := 1.402

var kind: String
var weight: float
var velocity: float
var device := Transform3D.IDENTITY
var claim := Transform3D.IDENTITY
var held := Transform3D.IDENTITY
var stub := Transform3D.IDENTITY
var claim_visible := false
var device_visible := true
var contact := false
var bend := 0.0
var support := 0.0
var open := 0.0
var load_transfer := 0.0
var slip := 0.0
var paper_grip := 0.0
var wave := 0.0
var unladen := 0.
var leash := false
var packet := false
var time := 0.0

var _owner: String
var _arrival := false
var _extended := 0.0
var _paper_reach := 0.0
var _from_player := false
var _source := Transform3D.IDENTITY


func _init(who: String, pickup: bool, item := "") -> void:
	_owner = who
	_arrival = pickup
	kind = Props.key(who,item)
	weight = WEIGHT.get(kind,clampf(Props.dimensions(kind).length()*.904,.08,.49))
	velocity = 1.0-.151*weight
	sample(0)


func from_hand(source: Transform3D) -> void:
	_from_player = true
	_source = source


func sample(elapsed: float) -> void:
	wave = 0.
	var action := minf(DURATION,elapsed*velocity)
	time = DURATION-action if _arrival else action
	# Load is first lifted over the lip, supported with both palms and then
	# lowered onto the mat. Fingers uncurl before the short final slide.
	_extended = smoothstep(.10,.774,time)
	_paper_reach = 1.-smoothstep(1.505,2.055,time)
	bend = smoothstep(.024,.706,time)*(1.-smoothstep(1.323,2.073,time))
	support = 1.-smoothstep(.327,.656,time)
	open = smoothstep(.69,.934,time)
	load_transfer = smoothstep(.807,1.078,time)
	slip = smoothstep(.91,1.51,time)
	paper_grip = smoothstep(1.216,1.55,time)
	contact = time <= LIFT if _arrival else time >= RELEASE
	claim_visible = time > 1.133
	device_visible = (_from_player or time <= RAIL) if _arrival else time < RELEASE
	if not _arrival and _owner in ["Maya","Jo"]:
		wave = smoothstep(1.523,2.032,elapsed*velocity)*(1.-smoothstep(2.17,2.732,elapsed*velocity))


func position_props(height: float, face: float, counter: float, drift: Vector3, angles: Vector3) -> void:
	if packet:
		var set := smoothstep(.21,.86,time)
		var held_at := Vector3(0.,1.174,.374)+drift
		held_at.y += sin(PI*set)*.124
		var destination := Vector3(0.,1.195,.557)
		held = Transform3D(Basis.from_euler(angles*Vector3(.037,.44,.35)*(1.-set)),held_at.lerp(destination,set))
		device = held
		return
	var base := Vector3(0,height-.024,.302)
	var turn := angles
	if not WEIGHT.has(kind):
		var size := Props.dimensions(kind)
		base.z = .332+size.z*.291
		base.y += .037
		turn.x *= .481+.67*smoothstep(.278,.139,size.z)
	match kind:
		"console":
			base = Vector3(0,lerpf(.998,1.183,counter),.326)
			turn *= Vector3(.097,.66,.57)
		"pc":
			base = Vector3(0,lerpf(1.141,1.186,counter),.381)
			turn *= Vector3(.039,.44,.32)
		"tv":
			base = Vector3(0,lerpf(.959,1.109,counter),.304)
			turn *= Vector3(-.162,.54,.33)
	# Carry from the bottom centre, matching the actual authored GLB pivots.
	var raised := .076 if kind!="pc" else .058
	var landing := .611 if kind!="tv" else .583
	var center := (base+drift).lerp(Vector3(0,MAT_Y,landing),_extended)
	center.y += sin(_extended*PI)*raised
	var rotation := Basis.from_euler(turn*(1.-_extended))
	held = Transform3D(rotation,center)
	var seated := Vector3(0,MAT_Y,MAT_Z)
	device = held.interpolate_with(Transform3D(Basis.IDENTITY,seated),smoothstep(.774,1.032,time))
	if _arrival and time > RELEASE:
		var entry := smoothstep(RELEASE,RAIL,time)
		device.origin += Vector3(.027,.006,.362)*entry
		device.origin.y += sin(entry*PI)*.012
		# Blend from the camera projection back to life size while clearing the lip.
		if _from_player and time>RAIL:
			var u := 1.-smoothstep(RAIL,DURATION,time)
			device = _source.interpolate_with(device,u)
			device.origin.y += sin(u*PI)*.067
	var grip := Vector3(-.018,face, .303 if kind=="pc" else .277)+drift
	var paper := Basis.from_euler(Vector3(-.115,angles.y-.038,angles.z-.043))
	# The claim is passed on the customer's right, clear of the departing device.
	var edge := Vector3(-.095,1.277,.477)
	var receipt := Basis.from_euler(Vector3(-.32,-.087,.042))
	stub = Transform3D(paper,grip).interpolate_with(Transform3D(receipt,edge),_paper_reach)
	claim = stub
	if time < 1.534:
		var travel := 1.-smoothstep(1.133,1.534,time)
		var side := -.357 if _arrival and kind=="tv" else -.232
		var player := Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(side,1.093,1.033))
		claim = stub.interpolate_with(player,travel)
		claim.origin.y += .042*sin(PI*travel)
		if _arrival and kind in ["tv","pc"]:
			claim.origin.x -= .1*sin(PI*travel)
