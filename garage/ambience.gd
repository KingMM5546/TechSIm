## The only ambient motion in the room. No particle process function or physics.
extends Node3D

const AIR := preload("air.gdshader")
const OAK := preload("oak.gdshader")

var _wind := ShaderMaterial.new()
var _random := RandomNumberGenerator.new()


func setup(street: Node3D) -> void:
	name = "Air"
	_random.seed = 812456
	_wind.shader = OAK
	# The street GLB has one shared E04 atlas for branch and hedge clusters.
	for instance: MeshInstance3D in street.find_children("*", "MeshInstance3D", true, false):
		for i in instance.mesh.get_surface_count():
			var mat := instance.mesh.surface_get_material(i) as StandardMaterial3D
			if mat and mat.resource_name == "Oak twigs":
				_wind.set_shader_parameter("twigs", mat.albedo_texture)
				instance.set_surface_override_material(i, _wind)
	_particles(false, 84)
	# Steam follows the actual active mug in the room.


func set_motion(enabled: bool) -> void:
	visible = enabled
	_wind.set_shader_parameter("strength", 1. if enabled else 0.)


func _particles(steam: bool, count: int) -> void:
	add_child(motes(steam,count))


func motes(steam: bool, count: int, solo := false) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var seeds := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in count:
		var p: Vector3
		var seed: Vector2
		if steam:
			var side := i % 2
			p = Vector3(4.007,1.277,3.898) if side else Vector3(3.736,1.277,3.882)
			if solo:
				p = Vector3(0,.114,0)
			seed = Vector2(i / float(count), float(side))
		else:
			p = Vector3(_random.randf_range(-5.4,-1.5), _random.randf_range(.46,2.69), _random.randf_range(-2.49,2.29))
			p.z += .35 * (p.x + 3.4)
			seed = Vector2(_random.randf(),_random.randf())
		var j := verts.size()
		for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
			verts.append(p)
			uv.append(corner)
			seeds.append(seed)
		indices.append_array(PackedInt32Array([j,j+1,j+2,j,j+2,j+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = seeds
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := MeshInstance3D.new()
	instance.name = "Steam" if steam else "Sunbeams"
	instance.mesh = mesh
	instance.extra_cull_margin = .33
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = AIR
	mat.set_shader_parameter("steam", steam)
	instance.material_override = mat
	return instance
