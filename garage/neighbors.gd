## Passers-by live in the same local frame as the driveway. None of these
## actors holds an order. Only the active opening clocks their routes.
extends Node3D

const DogWalk = preload("res://garage/people/dog_walk.gd")
const Robin = preload("res://garage/people/robin.gd")
const Attendant = preload("res://garage/people/attendant.gd")
const VisitorLine = preload("res://garage/visitors.gd")

var line: VisitorLine
var near: DogWalk
var far: DogWalk
var walker: Attendant
var birds: Array[Robin] = []
var _day := 1
var _elapsed := 0.
var _promenade := 19.


func _pair(who: String, breed: int, opposite: bool) -> DogWalk:
	var pair := DogWalk.new()
	add_child(pair)
	pair.setup(who,breed,opposite)
	return pair


func reset(day: int) -> void:
	_day = day
	_elapsed = 0.
	_promenade = 17.789
	if near:
		near.place(5.57+fposmod(day*.618,2.3))
		far.place(9.153+fposmod(day*.9,4.3))
		if walker: walker.hide()
	hide()


func _prepare() -> void:
	near = _pair("Sky",0,false)
	far = _pair("Mo",1,true)
	for i in 2:
		var robin := Robin.new()
		add_child(robin)
		robin.setup(i)
		birds.append(robin)


func _jog(dt: float, player: Vector3) -> void:
	if walker and walker.visible:
		walker.advance(dt,player,false)
		if not walker.walk.active():
			walker.hide()
			_promenade = 29.38+cos(_elapsed)*6.
		return
	_promenade -= dt
	if _promenade>0.: return
	var start := Vector3(23.34,.003,-15.698)
	var yaw := -PI*.5
	if not walker:
		walker = Attendant.new()
		walker.setup("Pat",start,yaw)
		add_child(walker)
	walker.show()
	walker.reset(start,yaw)
	walker.travel([Vector3(11.12,.003,-15.813),Vector3(-9.117,.003,-15.741),
		Vector3(-22.21,.003,-15.953)],[yaw-.017,yaw+.017,yaw],28.165)


func advance(dt: float, player: Vector3, delivery_lane: bool) -> void:
	if not near: _prepare()
	_elapsed += dt
	show()
	var yield_lane := delivery_lane or (line and line.crossing())
	near.advance(dt,player,yield_lane)
	far.advance(dt,player,false)
	_jog(dt,player)
	for bird in birds: bird.advance(dt)

