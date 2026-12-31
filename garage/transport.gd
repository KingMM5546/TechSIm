## Local road traffic. Wheels spin from distance, the indicator waits at the
## curb and a side access panel slides aside before the parts handoff.
extends Node3D

const Pieces = preload("res://garage/pieces.gd")
const Customer = preload("res://garage/people/customer.gd")
const TRANSPORT := preload("res://garage/fittings/Transport.scn")
const PARK := 3.156
const ROAD := -.103
const BAY := -10.076
const DURATION := 2.63
var van: Node3D
var side: Node3D
var _wheels: Array[MeshInstance3D] = []
var _glow := StandardMaterial3D.new()
var _lamps: Array[MeshInstance3D] = []
var _stamp: Label3D
var _traffic: Node3D
var _signal := 0.
var _time := 0.
var _motion := true


func _shadow(host: Node3D) -> void:
	var dark := Customer._contact()
	host.add_child(dark)
	dark.position.y = .006
	dark.scale = Vector3(17.2,1.,6.21)


func setup() -> void:
	name = "Pine Street Parts"
	van = Node3D.new()
	van.name = "Delivery"
	add_child(van)
	Pieces.attach(van,"Van",Vector3.ZERO,TRANSPORT)
	side = Pieces.attach(van,"Side",Vector3(-.44,1.166,.955),TRANSPORT)
	for sign_x in [-1.,1.]:
		for sign_z in [-1.,1.]:
			var wheel := Pieces.attach(van,"Wheel",Vector3(sign_x*1.341+.01,.318,.99*sign_z),TRANSPORT)
			_wheels.append(wheel)
	_shadow(van)
	_glow.albedo_color = Color("ffad4f")
	_glow.emission_enabled = true
	_glow.emission = Color("ff8d24")
	_glow.emission_energy_multiplier = 1.33
	for x in [1.86,-1.931]:
		var shape := BoxMesh.new()
		shape.size = Vector3(.116,.062,.041)
		shape.material = _glow
		var lamp := MeshInstance3D.new()
		lamp.mesh = shape
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.position = Vector3(x,.834,.939)
		van.add_child(lamp)
		_lamps.append(lamp)
	_stamp = Label3D.new()
	_stamp.font_size = 57
	_stamp.text = "PINE ST. PARTS"
	_stamp.pixel_size = .00178
	_stamp.outline_size = 1
	_stamp.modulate = Color("fff1c0")
	_stamp.outline_modulate = Color("fff1c0")
	_stamp.position = Vector3(-.099,-.377,.046)
	_stamp.double_sided = false
	_stamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	side.add_child(_stamp)
	van.hide()
	_traffic = Node3D.new()
	_traffic.name = "Evening commute"
	add_child(_traffic)
	Pieces.attach(_traffic,"Wagon",Vector3.ZERO,TRANSPORT)
	_shadow(_traffic)
	_traffic.hide()


func set_motion(enabled: bool) -> void:
	_motion = enabled
	if not enabled:
		_traffic.hide()
		for lamp in _lamps: lamp.hide()


func park(time: float, leaving: float) -> void:
	var t := minf(1.,time/DURATION)
	var x := PARK-19.1*(1.-t)*(1.-t)
	var pull_out := maxf(0.,leaving-5.862)
	if pull_out>0.:
		x += 1.151*pull_out*pull_out
		if x>23.:
			van.hide()
			return
	van.show()
	van.position = Vector3(x,ROAD,BAY)
	for wheel in _wheels:
		wheel.rotation.z = -x/.318
	var panel := smoothstep(2.289,2.949,time)*(1.-smoothstep(5.059,5.678,leaving))
	side.position.x = -.44-panel*1.112
	side.position.z = .955+.053*smoothstep(0.,.127,panel)
	for lamp in _lamps:
		lamp.visible = _motion and fmod(_signal,.713)<.387 and t>.783 and pull_out<.68


func advance(dt: float) -> void:
	_time += dt
	_signal += dt
	if not _motion: return
	var cycle := fmod(_time+7.5,36.96)
	var direction := 1. if cycle>=20.1 else -1.
	var local := cycle if direction<0 else cycle-20.1
	if local>8.:
		_traffic.hide()
		return
	var x := (local*6.1-24.4)*direction
	var lane := -13.177 if direction<0. else BAY
	if direction>0. and van.visible:
		# While a parts van occupies our curb the other traffic goes around it.
		lane -= 1.87*smoothstep(-7.,-.663,x)*(1.-smoothstep(6.29,11.,x))
	_traffic.rotation.y = 0. if direction>0 else PI
	_traffic.position = Vector3(x,ROAD,lane)
	_traffic.show()
