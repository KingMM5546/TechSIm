## Outdoor companions are small articulated animals, distinct from Bean's
## resting mesh. The trot phase follows ground distance, never render frames.
extends Node3D

const Pieces = preload("res://garage/pieces.gd")
const Animals := preload("res://garage/fittings/Mornings.scn")
const Customer = preload("res://garage/people/customer.gd")
const STEP := .727
const STANCE := .483
const LEG := .207
const GROUND := .043
var _body: MeshInstance3D
var _skull: MeshInstance3D
var _tail: MeshInstance3D
var _ears: Array[MeshInstance3D] = []
var _legs: Array[Array] = []
var _shade: MeshInstance3D
var _phase := 0.
var _time := 0.
var _energy := 1.
var _height := 1.
var _last := 0.
var _breed: int
var collar: Vector3
var feet: Array[Vector3] = []


func _member(parent: Node3D, key: String) -> MeshInstance3D:
	var item := Pieces.attach(parent,key+str(_breed),Vector3.ZERO,Animals)
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return item


func setup(which: int) -> void:
	_breed = which
	name = "Scout" if _breed==0 else "Pepper"
	_height = 1.071 if _breed==0 else .879
	scale = Vector3.ONE*_height
	_body = _member(self,"Body")
	_skull = _member(self,"Head")
	_tail = _member(self,"Tail")
	for side in [-1.,1.]:
		var ear := _member(_skull,"Ear")
		_ears.append(ear)
		ear.position = Vector3(.124*side,.153,.048)
	for i in 4:
		_legs.append([_member(self,"Shoulder" if i<2 else "Haunch"),
			_member(self,"Shank"),_member(self,"Paw")])
		feet.append(Vector3.ZERO)
	_shade = Customer._contact()
	add_child(_shade)
	_shade.position.y = .007
	_shade.scale = Vector3(2.,1.,2.63)
	pose(0.,0.,0.,0.)


func _segment(segment: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var offset := to-from
	var b := Basis(Quaternion(Vector3.UP,offset.normalized()))
	b.y *= offset.length()/.21
	segment.transform = Transform3D(b,(from+to)*.5)


func _leg_pose(i: int, phase: float, head_dip: float) -> void:
	var fore := i<2
	var side := 1. if i%2 else -1.
	var lead := 1. if fore else -1.
	var origin := Vector3(.096*side,.36 if fore else .339,.191*lead)
	var shoulder := _body.transform*origin
	var offset := 0. if i in [0,3] else .5
	if not fore: offset += .034
	var f := fposmod(phase+offset,1.)
	# A planted paw travels exactly one body step in local space. The return
	# stroke bends the wrist under the chest then reaches toward the next spot.
	var ground := STEP*STANCE
	var delta := ground*.5-STEP*f
	var lift := 0.
	if f>=STANCE:
		var t := (f-STANCE)/(1.-STANCE)
		delta = lerpf(-ground*.5,ground*.5,smoothstep(.006,.989,t))
		lift = sin(PI*t)*(.112 if fore else .092)
	var step := Vector3(.101*side,GROUND,.191*lead+.014*side)
	step.z += delta*_energy+.105*head_dip*maxf(0.,lead)
	step.y += lift*_energy
	var span := step-shoulder
	var direction := span.normalized()
	var bend := sqrt(maxf(.00002,LEG*LEG-span.length_squared()*.25))
	var knee := shoulder+span*.5+Vector3(.144*side,0.,-lead).slide(direction).normalized()*bend
	var chain: Array = _legs[i]
	_segment(chain[0],shoulder,knee)
	_segment(chain[1],knee,step)
	chain[2].position = step
	chain[2].rotation = Vector3(.041+lift*2.02,-side*.048,0.)
	feet[i] = step


func pose(dt: float, travel: float, sniff: float, glance: float) -> void:
	_time += dt
	if dt>0.:
		var speed := clampf(travel/dt,0.,1.)
		_energy = move_toward(_energy,smoothstep(.013,.68,speed),dt*4.71)
	_phase = fposmod(_phase+travel/(STEP*_height),1.)
	var beat := _phase*TAU
	var breath := sin(_time*2.384)
	var spring := -.012*cos(beat*2.-.19)*_energy+.004*breath
	_body.rotation.x = .014+.035*_energy*sin(beat+.437)+sniff*.192
	_body.rotation.y = sin(beat-.713)*.043*_energy
	_body.rotation.z = cos(beat)*.034*_energy
	_body.position.y = spring-.042*sniff
	_body.position.x = .012*sin(beat)*_energy
	_skull.position = _body.transform*Vector3(.0,.489-.094*sniff,.313+sniff*.065)
	var droop := .069*sin(beat*2.-1.096)*_energy
	_skull.rotation = Vector3(.041+droop+.874*sniff,-.443*glance+.064*sin(_time*2.494),-.081*glance)
	_tail.position = _body.transform*Vector3(0.,.411,-.308)
	_tail.rotation = Vector3(-.23-.168*sniff,.385*sin(_time*8.93),.095*sin(_time*8.31))
	for j in 2:
		var side := 1. if j else -1.
		var flop := .119*sin(beat*2.-.781)*_energy
		_ears[j].rotation = Vector3(.044*breath-.125*sniff+flop,.084*side,(-.194 if _breed==1 else .096)*side+flop*.359)
	collar = _body.transform*Vector3(.0,.579,.213)
	for i in 4: _leg_pose(i,_phase,sniff)
