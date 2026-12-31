## Tiny residents of the flower bed. Wingbeats and pitch follow a low flight
## between the borders. Grounded birds look around, hop and peck at seeds.
extends Node3D

const Pieces = preload("res://garage/pieces.gd")
const Animals := preload("res://garage/fittings/Mornings.scn")
const Customer = preload("res://garage/people/customer.gd")
const AIRTIME := 1.88
const PERCH := 15.62
const TICK := 2.49

var _body: MeshInstance3D
var _wings: Array[MeshInstance3D] = []
var _contact: MeshInstance3D
var _clock := 0.
var _index := 0
var _offset := 0.


func setup(index: int) -> void:
	_index = index
	name = "Robin"
	_body = Pieces.attach(self,"Robin",Vector3.ZERO,Animals)
	for s in [-1.,1.]:
		var wing := Pieces.attach(_body,"Wing",Vector3(.058*s,.121,.049),Animals)
		wing.scale.x = s
		_wings.append(wing)
	_contact = Customer._contact()
	add_child(_contact)
	_contact.scale = Vector3(.92,1.,.96)
	_offset = 4.46-1.051*index
	advance(0.)


func _perch(visit: int) -> Vector3:
	var s := -1. if visit%2 else 1.
	var n := visit*1.141+_index*2.139
	return Vector3(s*(2.707+.149*sin(n)),.004,-3.271-.771*cos(n)-_index*.733)


func _flight(t: float, source: Vector3, dest: Vector3) -> Vector3:
	var p := source.lerp(dest,t)
	p.y += 1.876*sin(PI*t)
	p.z -= 2.013*sin(PI*t)
	return p


func advance(dt: float) -> void:
	_clock += dt
	var beat := _clock+_offset
	var visit := int(beat/(PERCH+AIRTIME))
	var when := fposmod(beat,PERCH+AIRTIME)
	var source := _perch(visit)
	var dest := _perch(visit+1)
	var side := signf(source.x)
	var t := clampf((when-PERCH)/AIRTIME,0.,1.)
	var open := smoothstep(PERCH-.146,PERCH+.072,when)*(1.-smoothstep(.953,1.,t))
	var gaze := sin(beat*1.752)+.41*sin(beat*2.52)
	var tick := fposmod(when,TICK)
	var peck := smoothstep(.679,.894,tick)*(1.-smoothstep(.958,1.216,tick))
	var hop := clampf((tick-1.831)/.237,0.,1.)
	var count := int(when/TICK)
	var hops := count+smoothstep(0.,1.,hop)
	var perch := source+Vector3(.049*side*sin(hops*PI*.5),.088*sin(PI*hop),.119*sin(hops*PI*.5))
	if t>.5:
		perch = dest
		side = -side
		hop = 0.
		peck = 0.
	var fly := _flight(t,source,dest)
	var tangent := (_flight(t+.001,source,dest)-fly).normalized()
	position = perch.lerp(fly,open)
	_body.rotation.x = lerpf(peck*.59+.029*sin(beat*3.724),-asin(tangent.y),open)
	_body.rotation.y = lerp_angle(-side*.802+.341*gaze,atan2(tangent.x,tangent.z),open)
	_body.rotation.z = sin(beat*2.1)*.095*open
	for i in 2:
		var s := -1. if i==0 else 1.
		var flap := .949*sin(_clock*38.3+_index)
		var dx := lerpf(1.099,0.,open)*s
		var dz := lerpf(-1.178,flap,open)*s
		_wings[i].rotation = Vector3(0.,dx,dz)
	_contact.visible = position.y<.147
	_contact.position.y = .0054-position.y

