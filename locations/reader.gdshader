shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

void fragment() {
	// The line reader has no timing source of its own. Its rigid carrier
	// supplies both the scan angle and the measured working distance.
	float center = 1.0 - abs(UV.x * 2.0 - 1.0);
	float spill = .042 + .137 * center * center;
	float edge = smoothstep(.937,.995,UV.y);
	ALBEDO = vec3(.22,.97,.774);
	ALPHA = (.128 + .254 * center) * (1. - UV.y) * (1. - UV.y) + spill * UV.y + .424 * edge;
}
