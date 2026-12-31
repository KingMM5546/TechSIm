## A single first-person camera take. The eye moves while the walking capsule
## stays outside the sofa. Skip and reduced motion both land on the same frame.
extends Node3D

const Pieces = preload("res://garage/pieces.gd")
const TRAY_ORIGIN := Vector3(4.571,.925,2.467)
const CUP_AT := TRAY_ORIGIN + Vector3(0,.026,0)

signal beat(action: String)
signal finished
const LANDING := Vector3(3.618,.002,2.307)
const YAW := 4.70
const LENGTH := 6.84
const EVENTS := {"coffee":0.,"sip":1.93,"set_down":4.37,"stand":5.64}
var active := false
var _time := 0.
var _next := 0
var _body: CharacterBody3D
var _camera: Camera3D
var _lounge
var _cup: Node3D
var _hand: Node3D
var _brew: Node3D
var _sleeve: Node3D
var _steam: MeshInstance3D


func setup(body: CharacterBody3D, camera: Camera3D, lounge) -> void:
	name = "First cup"
	_body = body
	_camera = camera
	_lounge = lounge
	_setup_cup()


func _setup_cup() -> void:
	Pieces.attach(self,"Arm_tray",TRAY_ORIGIN)
	_cup = Pieces.attach(self,"Mug",CUP_AT)
	_cup.rotation.y = PI*.797
	_hand = Pieces.attach(self,"Hand")
	preload("res://garage/opening_finish.gd").grip(_hand)
	_hand.hide()
	_sleeve = Pieces.attach(self,"Sleeve")
	_sleeve.hide()
	_brew = Pieces.attach(_cup,"Brew",Vector3(0,.076,0))
	preload("res://garage/first_pour.gd").fit(_brew)
	var air = preload("res://garage/ambience.gd").new()
	_steam = air.motes(true,19,true)
	air.free()
	add_child(_steam)
	_steam.hide()


func begin(motion: bool) -> void:
	_time = 0.
	_next = 0
	active = true
	_body.position = LANDING
	_body.rotation = Vector3(0,YAW,0)
	_body.velocity = Vector3.ZERO
	_camera.current = true
	_cup.show()
	_hand.show()
	if not motion:
		skip()
		return
	_frame(0.)
	_events()


func skip() -> void:
	if not active: return
	active = false
	_time = LENGTH
	_frame(LENGTH)
	_hand.hide()
	_sleeve.hide()
	_steam.hide()
	_camera.position = Vector3(0,1.63,0)
	_camera.rotation = Vector3(-.108,0,0)
	_camera.near = .025
	_camera.fov = 62.
	_lounge.awake(false)
	finished.emit()


func advance(dt: float) -> void:
	if not active: return
	_time = minf(LENGTH,_time+dt)
	_frame(_time)
	_events()
	if _time>=LENGTH: skip()


func _events() -> void:
	while active and _next<EVENTS.size():
		var key: String = EVENTS.keys()[_next]
		if _time<EVENTS[key]: break
		_next += 1
		if key=="coffee":
			_lounge.awake(true)
		beat.emit(key)


func _frame(t: float) -> void:
	var rise := smoothstep(5.06,6.77,t)
	var lean := smoothstep(4.77,5.7,t)*(1.-smoothstep(5.68,6.63,t))
	var sip := smoothstep(.83,1.91,t)*(1.-smoothstep(2.33,3.28,t))
	var set_down := smoothstep(3.57,4.37,t)
	var tilt := smoothstep(1.81,2.22,t)*(1.-smoothstep(2.47,2.86,t))
	var pan := smoothstep(2.48,4.24,t)*(1.-smoothstep(4.93,6.64,t))
	var seat := Vector3(4.594+.22*pan,1.261,1.731+.054*pan)
	var eye := seat.lerp(LANDING+Vector3.UP*1.63,rise)
	eye += Vector3(-.267,-.074,0)*lean
	eye.y += .0053*sin(2.67*t)*(1.-rise)
	var yaw := lerpf(.224+2.459*smoothstep(2.48,4.24,t),YAW,rise)
	var pitch := lerpf(-.547+.176*sip,-.108,rise)+.105*pan-.095*lean
	_camera.global_transform = Transform3D(Basis.from_euler(Vector3(pitch,yaw,.029*tilt)),eye)
	_camera.fov = 67.-rise*5.
	_camera.near = .018
	var start := Vector3(.166,-.206,-.434)
	var high := Vector3(.008,-.145,-.184)
	var pos := _camera.global_transform*start.lerp(high,sip)
	pos = pos.lerp(CUP_AT,set_down)
	pos.y += sin(set_down*PI)*.091
	var mug_yaw := lerpf(yaw,PI*.797,set_down)
	var orient := Basis(Vector3.UP,mug_yaw)*Basis(Vector3.RIGHT,.235*tilt+.073*sip)
	_cup.global_transform = Transform3D(orient,pos)
	_brew.position.y = .091-.015*smoothstep(2.,2.77,t)
	_brew.rotation.x = -.235*tilt-.073*sip
	preload("res://garage/first_pour.gd").move(_brew,t,(.22+.67*sip+.31*sin(PI*set_down))*(1.-smoothstep(4.37,5.49,t)))
	var release := smoothstep(4.38,4.99,t)
	var retreat := Vector3(.32,-.225,.416)*release
	retreat.y += sin(release*PI)*.117
	_hand.global_transform = _cup.global_transform.translated_local(retreat)
	_hand.visible = release<1.
	var wrist := _hand.global_transform*Vector3(.168,.041,.086)
	var elbow := _camera.global_transform*Vector3(.345,-.491,.163)
	var forearm := elbow-wrist
	var sleeve := Basis(Quaternion(Vector3.UP,forearm.normalized()))
	sleeve.y *= maxf(.82,forearm.length()/.646)
	_sleeve.global_transform = Transform3D(sleeve,wrist)
	_sleeve.visible = _hand.visible
	_steam.position = pos
	_steam.visible = active and sip<.823
