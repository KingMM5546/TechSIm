## A dog and a neighbor share a continuous sidewalk route. The handler plants
## each step. The dog trots in a parallel lane attached by a soft, sagging lead.
extends Node3D

const Attendant = preload("res://garage/people/attendant.gd")
const Companion = preload("res://garage/people/companion.gd")
const SPAN := 22.
var neighbor := Attendant.new()
var dog := Companion.new()
var _lead: MeshInstance3D
var _shape := ImmediateMesh.new()
var _webbing := StandardMaterial3D.new()
var _time := 0.
var _last := Vector3.ZERO
var _side := 1.
var _walkway := -8.03
var _stage := 0
var _timer := 0.
var _flair := 0.
var _speed := 1.
var _go := false
var _hold := false


func setup(who: String, breed: int, far_side: bool) -> void:
	name = "Promenade"
	_walkway = -16.217 if far_side else -7.853
	_side = 1. if far_side else -1.
	neighbor.setup(who,Vector3.ZERO)
	add_child(neighbor)
	neighbor.motion.leash = true
	add_child(dog)
	dog.setup(breed)
	_lead = MeshInstance3D.new()
	_lead.mesh = _shape
	_lead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lead.material_override = _webbing
	_webbing.albedo_color = Color("ad4e29") if breed==0 else Color("246356")
	_webbing.roughness = .85
	_webbing.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(_lead)
	place(9.721 if far_side else 6.154)
	_speed = 1.177 if far_side else 1.296


func place(distance: float) -> void:
	var point := Vector3(-distance*_side,.01,_walkway)
	neighbor.reset(point,_side*PI*.5)
	neighbor.motion.leash = true
	dog.rotation.y = _side*PI*.5
	dog.position = point+Vector3(_side*.73,.0,-_side*.457)
	_last = dog.position
	_timer = 0.
	_stage = 0
	_hold = false
	_go = true
	visible = true


func _route(target: float) -> void:
	var x := target*_side
	var z := _walkway
	var dest := Vector3(x,.01,z)
	var yaw := PI*.5*_side
	var from := neighbor.position.x
	var run := absf(x-from)
	var middle := neighbor.position.lerp(dest,.56)+Vector3(0.,0.,.072*_side)
	neighbor.travel([middle,dest],[yaw-.036,yaw],run/_speed)


func _rope(a: Vector3, b: Vector3, sag: float) -> void:
	_shape.clear_surfaces()
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 13:
		var t := i/12.
		var p := a.lerp(b,t)
		p.y -= sag*4.*t*(1.-t)
		var lift := Vector3(0.,.013,.004)
		_shape.surface_set_normal(Vector3(0.,1.,0.))
		_shape.surface_add_vertex(p+lift)
		_shape.surface_set_normal(Vector3(0.,1.,0.))
		_shape.surface_add_vertex(p-lift)
	_shape.surface_end()


func advance(dt: float, player: Vector3, yield_lane: bool) -> void:
	_time += dt
	if not _go:
		_timer -= dt
		if _timer<=0.: place(SPAN)
		return
	var moving := neighbor.walk.active()
	var stop := 0.
	if _stage==0:
		_route(-3.183)
		_stage = 1
	elif _stage==1 and not moving:
		_stage = 2
		_timer = 1.034+.406*sin(_time)
		_hold = true
	elif _stage==2:
		_timer -= dt
		if _timer<=0. and not yield_lane:
			_stage = 3
			_timer = 0.
			_hold = false
			_route(SPAN)
		else:
			stop = 1.
	elif _stage==3 and not moving:
		_go = false
		_timer = 3.6
		hide()
		return
	_flair = move_toward(_flair,stop,dt*2.62)
	neighbor.advance(dt,player,false)
	var gait := .045*sin(_time*3.12)
	var lead := .767+gait+.313*_flair
	var destination := neighbor.position+Vector3(_side*lead,0.,-_side*(.517+.077*sin(_time*1.29)))
	destination.y = .008
	dog.position = dog.position.lerp(destination,1.-exp(-dt*16.65))
	var motion := dog.position-_last
	_last = dog.position
	var glance := smoothstep(7.,2.,absf(dog.position.x))*(-_side)
	dog.rotation.y = _side*PI*.5+glance*.163+sin(_time*2.17)*.041
	dog.pose(dt,motion.length(),_flair,glance)
	var hand := neighbor.transform*neighbor.pose.hand_point()
	var neck := dog.transform*dog.collar
	_rope(hand,neck,.136+.049*sin(_time*2.289))
