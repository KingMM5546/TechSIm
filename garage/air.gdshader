// Motes are visible only at the open door, steam only just above the cups.
// Single billboard mesh per area, no emitter simulation or CPU updates.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform bool steam = false;
varying float intensity;

void vertex() {
	float phase = UV2.x * 6.283185;
	float size;
	if (steam) {
		float rise = fract(UV2.x + TIME * (0.39 + UV2.y * 0.026));
		float drift = TIME * 2.13 - 4.23 * rise + 6.64 * UV2.y;
		VERTEX.y += 0.218 * rise;
		VERTEX.x += 0.039 * sin(drift) * rise + 0.014 * sin(phase);
		VERTEX.z += 0.012 * cos(phase) + 0.018 * rise * cos(drift * 0.68);
		size = 0.011 + 0.035 * rise;
		intensity = smoothstep(0.0, 0.20, rise) * (1.0 - rise) * 0.065;
	} else {
		float drift = TIME * (0.37 + 0.33 * UV2.y) + phase;
		VERTEX.x += sin(drift) * 0.191;
		VERTEX.z += cos(drift * 1.2) * 0.146;
		VERTEX.y += sin(drift * 0.67) * 0.149;
		size = 0.0035 + UV2.y * 0.004;
		float range = distance(VERTEX, CAMERA_POSITION_WORLD);
		intensity = (0.124 + 0.091 * sin(1.4 * drift)) * smoothstep(0.52, 1.54, range);
	}
	vec2 corner = UV * 2.0 - 1.0;
	// A carried mug can turn in the player's hand. Keep the transparent
	// flecks facing the lens instead of collapsing edge-on in local space.
	vec3 billboard = INV_VIEW_MATRIX[0].xyz * corner.x + INV_VIEW_MATRIX[1].xyz * corner.y;
	VERTEX += size * (transpose(mat3(MODEL_MATRIX)) * billboard);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float falloff = max(0.0, 1.0 - dot(q, q));
	ALBEDO = vec3(1.0, 0.891, 0.69);
	ALPHA = falloff * falloff * intensity;
}
