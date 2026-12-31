## Baked occlusion on furniture receives additional broad contact around feet,
## removable instruments and the dog's bedding. One shared transparent surface.
extends MeshInstance3D

const CONTACT_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	float d = length(pow(q, vec2(UV2.x)));
	ALBEDO = vec3(0.025, 0.016, 0.009);
	ALPHA = UV2.y * (1.0 - smoothstep(0.0, 1.0, d));
}
"""

var _vertices := PackedVector3Array()
var _uv := PackedVector2Array()
var _settings := PackedVector2Array()


func contact(x: float, y: float, z: float, width: float, depth: float, alpha := .6, power := 2.65) -> void:
	for uv in [Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.RIGHT]:
		_vertices.append(Vector3(x + (uv.x-.5)*width, y, z + (uv.y-.5)*depth))
		_uv.append(uv)
		_settings.append(Vector2(power,alpha))


func setup() -> void:
	# Large objects. Contact extent corresponds to the support feet.
	contact(-4.947,.0027,0,1.33,4.26,.739,5.88)
	contact(-4.956,.0029,-2.319,1.185,1.118,.61)
	contact(-2.45,.003,-4.075,3.176,1.215,.62,4.39)
	contact(.64,.003,-3.924,3.674,1.515,.647,4.71)
	contact(3.07,.003,-3.99,1.66,1.269,.645,3.32)
	contact(4.865,.003,1.134,1.812,3.54,.716,4.979)
	contact(3.81,.0028,4.044,3.179,1.316,.671,5.)
	contact(1.26,.0029,4.044,2.89,1.32,.75,6.3)
	contact(-1.64,.0029,4.044,3.721,1.319,.61,5.8)
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			contact(-2.45+side*1.202,.004,-4.075+end*.269,.328,.331,.44,1.1)
			contact(4.86-end*.413,.004,1.13+side*1.337,.321,.309,.58,1.2)
	# Register and sundries
	contact(-4.87,1.053,1.537,.682,.714,.53)
	contact(-4.86,1.053,.118,.396,.392,.55)
	contact(-5.033,1.053,-.171,.241,.238,.56,1.16)
	contact(-4.672,1.053,-.316,.283,.283,.55,1.28)
	# Worktop equipment
	contact(.64,.922,-3.79,1.684,.764,.46,5.717)
	contact(-.318,.923,-3.956,.411,.389,.521,1.21)
	contact(.146,.923,-4.21,.337,.269,.597)
	contact(.462,.923,-4.257,.242,.228,.557,1.33)
	contact(.706,.923,-4.253,.211,.214,.526,1.34)
	contact(1.013,.923,-4.29,.289,.176,.459)
	contact(1.571,.923,-3.833,.312,.397,.484)
	contact(1.267,.929,-4.04,.272,.34,.457)
	# Reading lamp, collection and case
	contact(4.667,1.17,4.092,.634,.617,.564)
	contact(3.353,1.17,3.984,.316,.296,.457,1.12)
	contact(2.727,1.17,3.949,.381,.422,.617,1.12)
	for x in [.502,2.018]:
		contact(x,1.017,4.073,.617,.506,.593)
	contact(1.26,1.017,4.024,.901,.521,.647)
	contact(2.064,1.946,4.131,.513,.44,.519,1.12)
	# The dog's body contact stays on the cushion. The morning cup sits
	# on a removable cork tray on the opposite armrest.
	contact(4.771,.586,.672,.95,.64,.685,1.29)
	seal()


func seal() -> void:
	# Package all patches together. UV2 stores falloff and opacity in metres.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _settings
	var patches := ArrayMesh.new()
	patches.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = CONTACT_SHADER
	patches.surface_set_material(0,material)
	mesh = patches
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vertices.clear()
	_uv.clear()
	_settings.clear()
