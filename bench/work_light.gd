extends RefCounted
## The material is local to a visit. Only the bench sees the microshadow pass.
## Reverse Z, orthographic projection. One scene unit represents one centimetre.
const CONTACT=preload("res://bench/contact_light.gdshader")
const CONTACT_LAYER=1<<16

static func fit(camera:Camera3D)->MeshInstance3D:
	var plane:=MeshInstance3D.new()
	var face:=QuadMesh.new()
	var shader:=ShaderMaterial.new()
	shader.shader=CONTACT
	shader.render_priority=-125
	shader.set_shader_parameter("span_cm",camera.far-camera.near)
	face.size=Vector2(2.,2.)
	plane.name="ContactShade"
	plane.mesh=face
	plane.material_override=shader
	plane.extra_cull_margin=8.
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	plane.position.z=-2.
	plane.layers=CONTACT_LAYER
	camera.cull_mask|=CONTACT_LAYER
	camera.add_child(plane,false,Node.INTERNAL_MODE_BACK)
	return plane
