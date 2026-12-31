extends RefCounted
## Narrow, tinted measurement plane from the inspection head to the upper
## surface of the actual carrier. The optical head is never a third claw.
const Reader=preload("res://locations/reader.gdshader")
const START:=Vector3(.0,.531,-.149)
static var shape:ArrayMesh
var optic:MeshInstance3D
var rig:Node3D
var to:=Vector3(.0,.121,.029)
var span:=.06

static func profile()->ArrayMesh:
	if shape:return shape
	shape=ArrayMesh.new()
	var streams:=[]
	streams.resize(Mesh.ARRAY_MAX)
	streams[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(-.097,.0,.0),Vector3(.097,.0,.0),Vector3(1.,1.,.0),Vector3(-1.,1.,.0)])
	streams[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	streams[Mesh.ARRAY_INDEX]=PackedInt32Array([0,2,1,0,3,2])
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,streams)
	var mat:=ShaderMaterial.new()
	mat.shader=Reader
	shape.surface_set_material(0,mat)
	return shape

func mount(parent:Node3D):
	rig=parent
	optic=MeshInstance3D.new()
	optic.name="Inspection line"
	optic.mesh=profile()
	optic.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	optic.hide()
	parent.add_child(optic)

func fixture(local:Vector3,width:float):
	to=rig.transform.affine_inverse()*local
	span=clampf(.343*width,.014,.119)/rig.scale.x

func point(phase:float):
	var end:=to+Vector3(0.,.003,.022*sin(phase))
	var delta:=end-START
	var x:=Vector3.RIGHT.slide(delta.normalized()).normalized()
	var frame:=Basis(span*x,delta,x.cross(delta).normalized())
	optic.transform=Transform3D(frame,START)

