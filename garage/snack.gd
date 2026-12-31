## A two-bone resting pose over the approved dog mesh. This skinned runtime
## copy uses the original normals, UVs and PBR materials. Only the muzzle,
## ears and neck move, with feet and shoulders planted on the cushion.
extends RefCounted

const PIVOT := Vector3(.080,.123,.092)
var _skeleton: Skeleton3D
var _foam: MeshInstance3D
var _seconds := 0.
var _served := false
var _awake := false
var petting := false


func setup(dog: Node3D, foam: MeshInstance3D):
	_foam=foam
	var model:=dog.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var skin:=Skin.new()
	_skeleton=Skeleton3D.new()
	dog.add_child(_skeleton)
	_skeleton.name="Rest"
	for joint in ["Body","Neck"]:
		var index:=_skeleton.get_bone_count()
		_skeleton.add_bone(joint)
		var frame:=Transform3D.IDENTITY
		if index==1:
			_skeleton.set_bone_parent(index,0)
			frame.origin=PIVOT
		_skeleton.set_bone_rest(index,frame)
		_skeleton.reset_bone_pose(index)
		skin.add_bind(index,frame.affine_inverse())
	var mesh:=ArrayMesh.new()
	for i in model.mesh.get_surface_count():
		var a:=model.mesh.surface_get_arrays(i)
		var points: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var bones:=PackedInt32Array()
		var weights:=PackedFloat32Array()
		bones.resize(points.size()*4)
		weights.resize(points.size()*4)
		for v in points.size():
			var p:=points[v]
			var front:=smoothstep(.052,.185,p.z)
			var paws:=smoothstep(.22,.325,p.z)
			var ear:=1.-smoothstep(.103,.135,absf(p.x-.072))
			var w:=front*maxf(smoothstep(.027,.094,p.y),paws*ear)
			bones[v*4+1]=1
			weights[v*4]=1.-w
			weights[v*4+1]=w
		a[Mesh.ARRAY_BONES]=bones
		a[Mesh.ARRAY_WEIGHTS]=weights
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_material(i,model.mesh.surface_get_material(i))
	model.mesh=mesh
	model.skin=skin
	model.skeleton=model.get_path_to(_skeleton)


func scratch(motion: bool) -> void:
	still()
	if not motion: return
	_seconds = 0.
	petting = true


func awake() -> void:
	petting = false
	_awake = true
	_served = false
	_seconds = 0.


func serve(motion: bool):
	_awake = false
	_served=true
	_foam.visible=true
	_foam.scale=Vector3.ONE
	_seconds=0.
	if not motion: still()


func still():
	if not _skeleton: return
	_skeleton.set_bone_pose_rotation(1,Quaternion.IDENTITY)
	_served=false
	_awake=false
	petting=false


func update(delta: float):
	if petting:
		_seconds += delta
		var t := _seconds
		var wake := smoothstep(.012,.447,t)*(1.-smoothstep(1.727,2.679,t))
		var lean := smoothstep(.284,.868,t)*(1.-smoothstep(1.263,2.292,t))
		var wiggle := sin(10.856*t)*lean
		var pose := Vector3(-.581*wake+.071*wiggle,.207*lean+.135*wiggle,-.279*lean+.059*wiggle)
		_skeleton.set_bone_pose_rotation(1,Quaternion.from_euler(pose))
		if t>2.69: still()
		return
	if _awake:
		_seconds += delta
		var t := _seconds
		var lift := smoothstep(.12,1.29,t)*(1.-smoothstep(3.17,5.52,t))
		var turn := smoothstep(.66,1.55,t)*(1.-smoothstep(3.19,5.22,t))
		var pose := Vector3((-.604+.038*sin(t*4.31))*lift,.728*turn,.134*turn)
		_skeleton.set_bone_pose_rotation(1,Quaternion.from_euler(pose))
		if t>5.58: still()
		return
	if not _served: return
	_seconds+=delta
	var t:=_seconds
	var lift:=smoothstep(.08,.79,t)*(1.-smoothstep(3.31,4.17,t))
	var turn:=smoothstep(.64,1.43,t)*(1.-smoothstep(2.97,3.65,t))
	var sniff:=smoothstep(1.38,1.73,t)*(1.-smoothstep(2.56,2.91,t))
	var pose:=Vector3(-.53*lift+(.122+.035*sin(16.*t))*sniff,.674*turn,.048*turn)
	_skeleton.set_bone_pose_rotation(1,Quaternion.from_euler(pose))
	_foam.scale.y=1.-smoothstep(1.74,2.66,t)*.125
	if t>4.2: still()
