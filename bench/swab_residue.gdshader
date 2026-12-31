shader_type spatial;

// Per-instance preview on the actual lint, grit or compound. The base
// assembly, its cached mesh and the underlying materials remain untouched.
uniform sampler2D swept : filter_linear, repeat_disable;
uniform sampler2D finish : source_color, hint_default_white, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness = .8;
uniform float metallic = .03;
uniform mat4 local_to_pad;
varying vec2 pad;

void vertex() {
	pad = (local_to_pad * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	if (texture(swept, pad).r > .5) discard;
	ALBEDO = tint.rgb * COLOR.rgb * texture(finish, UV).rgb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
}
