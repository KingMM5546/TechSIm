shader_type spatial;
render_mode cull_disabled;

// Only the loose tail follows a held terminal. The board-side joint stays
// pinned. Geometry and repair records are immutable during a drag.
uniform vec3 grab;
uniform vec3 travel;
uniform float width;
uniform float reach;
uniform float sheen;

void vertex() {
	float weight = 1.0 - smoothstep(width, reach, distance(VERTEX.xz, grab.xz));
	VERTEX += travel * weight;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.53;
	METALLIC = sheen;
}
