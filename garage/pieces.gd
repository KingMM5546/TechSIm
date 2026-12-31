## Compressed scene archives are shape libraries. Extract once and instance
## their shared meshes without cloning complete model trees every day.
extends RefCounted

const PORCH := preload("res://garage/fittings/Porch.scn")
static var _kits := {}


static func attach(parent: Node3D, piece: String, position := Vector3.ZERO, library := PORCH) -> MeshInstance3D:
	if not _kits.has(library):
		var meshes := {}
		var root := library.instantiate() as Node3D
		for member: MeshInstance3D in root.get_children():
			meshes[str(member.name)] = member.mesh
		root.free()
		_kits[library] = meshes
	var instance := MeshInstance3D.new()
	instance.name = piece
	instance.mesh = _kits[library][piece]
	parent.add_child(instance)
	instance.position = position
	return instance
