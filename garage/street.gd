## The neighborhood shares the customer coordinate frame. +Z faces the garage,
## +X is the right-hand side when seen through the open shutter.
extends Node3D

signal delivery_arrived

const Block = preload("res://garage/block.gd")
const Shutter = preload("res://garage/shutter.gd")
const Neighbors = preload("res://garage/neighbors.gd")
const Visits = preload("res://garage/visits.gd")
var block := Block.new()
var neighbors := Neighbors.new()
var visits := Visits.new()
var _shutter := Shutter.new()
var closed := true
var _motion := true
var _day := -1
var _open := 0.
var _wanted := 0.


func setup(original: Node3D, forecourt: Node3D) -> void:
	name = "Pine Street"
	position = Vector3(-5.79,0,0)
	rotation.y = PI*.5
	forecourt.get_node("Sky neighborhood").hide()
	add_child(block)
	block.setup()
	add_child(_shutter)
	_shutter.setup(original)
	add_child(visits)
	visits.setup()
	add_child(neighbors)
	neighbors.name = "Neighbors"
	neighbors.hide()
	visits.delivery_arrived.connect(func(): delivery_arrived.emit())


func sync(data: Dictionary) -> void:
	var day := int(data.get("day",1))
	var reset := _day!=day
	closed = bool(data.get("closed",false))
	_wanted = 0. if closed else 1.
	if reset or not _motion: _open = _wanted
	visits.sync(closed,bool(data.get("delivery",false)),bool(data.get("rent",false)),reset)
	if reset: neighbors.reset(day)
	_day = day
	if not _motion: _shutter.hatch(1.,closed and visits.has_window_visit())
	_shutter.display(_open,closed)


func set_motion(enabled: bool) -> void:
	_motion = enabled
	visits.set_motion(enabled)
	if not enabled: neighbors.hide()
	if not enabled:
		_open = _wanted
		_shutter.hatch(1.,closed and visits.has_window_visit())
		_shutter.display(_open,closed)


func delivery_ready() -> bool:
	return visits.ready_for_pickup()


func visitor(who: String) -> Vector3:
	return visits.visitor(who)


func advance(dt: float) -> void:
	_open = move_toward(_open,_wanted,dt*.572)
	visits.advance(dt)
	if _motion and (_open>.014 or not closed):
		neighbors.advance(dt,visits._view(),visits.crossing())
	_shutter.hatch(dt,closed and visits.has_window_visit())
	_shutter.display(_open,closed)
