// Soft contact shadow for centimetre-scale, orthographic service views.
// Evaluate each horizon as a pair. A flat but tilted plane cancels out.
// This pass only modulates opaque geometry. Glass, markings and the HUD
// are still drawn in their normal order. No frame history or moving noise.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled,
	fog_disabled, shadows_disabled, blend_mul;

uniform sampler2D bench_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float span_cm = 279.95;
uniform float gain : hint_range(0.,2.) = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float horizon(vec2 p, vec2 steps, float depth, float pitch, vec2 pixel) {
	steps = round(steps);
	vec2 offsets = steps * pixel;
	vec2 difference = (vec2(textureLod(bench_depth, p + offsets, 0.).r,
		textureLod(bench_depth, p - offsets, 0.).r) - depth) * span_cm;
	float reach = length(steps) * pitch;
	vec2 slope = difference * inversesqrt(difference*difference + vec2(reach*reach));
	vec2 gate = 1.0 - smoothstep(vec2(.6 + reach*2.), vec2(4.5 + reach*5.), abs(difference));
	return clamp(dot(slope,gate) - .055, 0., 1.3);
}

void fragment() {
	float d = textureLod(bench_depth, SCREEN_UV, 0.).r;
	vec2 pixel = 1. / VIEWPORT_SIZE;
	float pitch = 2.0 / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]);
	float mids = clamp(round(.109 / pitch), 2., 5.);
	float far_ring = clamp(round(.307 / pitch), 5., 12.);
	float a = horizon(SCREEN_UV, vec2(1.,0.), d, pitch, pixel)
		+ horizon(SCREEN_UV, vec2(0.,1.), d, pitch, pixel)
		+ horizon(SCREEN_UV, vec2(mids,mids), d, pitch, pixel)
		+ horizon(SCREEN_UV, vec2(-mids,mids), d, pitch, pixel);
	float b = horizon(SCREEN_UV, vec2(far_ring,2.), d, pitch, pixel)
		+ horizon(SCREEN_UV, vec2(2.,-far_ring), d, pitch, pixel)
		+ horizon(SCREEN_UV, vec2(far_ring*.67,far_ring), d, pitch, pixel)
		+ horizon(SCREEN_UV, vec2(far_ring,-far_ring*.67), d, pitch, pixel);
	float shade = clamp((a*.077 + b*.068)*gain, 0., .46);
	ALBEDO = vec3(1.) - shade * vec3(1.0,.965,.91);
	ALPHA = 1.0;
}
