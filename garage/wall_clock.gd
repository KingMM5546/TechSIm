## Brass rim and dial live in the static work wall. Only the two pointers move.
extends Node3D

var _hour: Node3D
var _minute: Node3D


func _ready() -> void:
	position = Vector3(3.07, 2.552, -4.499)
	_hour = _pointer(.127,.017,.096,"30342a")
	_minute = _pointer(.198,.011,.103,"873320")
	show_time(540.)


func _pointer(length: float, width: float, depth: float, tint: String) -> Node3D:
	var pivot := Node3D.new()
	add_child(pivot)
	var pointer := MeshInstance3D.new()
	var strip := BoxMesh.new()
	strip.size = Vector3(width,length+.028,.005)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.metallic = .15
	mat.roughness = .37
	strip.material = mat
	pointer.mesh = strip
	pointer.position = Vector3(0,(length-.028)*.5,depth)
	pivot.add_child(pointer)
	return pivot


func show_time(minutes: float) -> void:
	# Untimed shifts keep the hands at opening time.
	var now := minutes if minutes >= 0. and is_finite(minutes) else 540.
	_hour.rotation.z = -TAU*fposmod(now,720.)/720.
	_minute.rotation.z = -TAU*fposmod(now,60.)/60.
