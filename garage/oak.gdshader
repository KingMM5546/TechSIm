// E04 twigs. Branches and trunks stay fixed. Each cluster inherits the same
// slow gust with a much smaller flutter towards the free end of each leaf.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D twigs : source_color, filter_linear_mipmap_anisotropic;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	float phase = dot(VERTEX.xz, vec2(0.81, -0.56));
	float gust = sin(TIME * 1.31 + phase) + 0.32 * sin(TIME * 2.15 + VERTEX.y);
	float flutter = sin(TIME * 3.53 + 5.14 * phase + 2.17 * VERTEX.y);
	float reach = 0.17 + smoothstep(0.42, 3.5, VERTEX.y);
	float bend = strength * reach * (gust * 0.018 + flutter * 0.004);
	VERTEX.xz += vec2(0.52, -1.0) * bend;
	VERTEX.y += strength * reach * 0.004 * flutter;
}

void fragment() {
	vec4 leaf = texture(twigs, UV);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = leaf.rgb * COLOR.rgb;
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.727;
	ROUGHNESS = 0.945;
	BACKLIGHT = vec3(0.33, 0.312, 0.142);
}
