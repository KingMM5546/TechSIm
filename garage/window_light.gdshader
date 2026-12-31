shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled;

// A recessed plane sits inside each actual sash, behind the raised mullions.
// Warm direct light falls toward the upper corners, across a folded curtain.
uniform float warmth = 0.;
uniform float arrangement = .4;
void fragment() {
	vec2 p = UV;
	vec2 edge = min(p,vec2(1.)-p);
	vec2 bulb = vec2(mix(.29,.7,arrangement),.62);
	vec2 diff = p-bulb;
	float lamp = exp(-dot(diff*vec2(1.3,1.),diff)*5.2);
	float falloff = .75+.25*smoothstep(0.,.18,min(edge.x,edge.y));
	float curtain = smoothstep(.04,.19,edge.x) * .37 + .63;
	float pleat = .93+.07*cos(p.x*39.+p.y*2.);
	float shade = .57+.43*smoothstep(.02,.18,edge.y);
	ALBEDO = mix(vec3(.92,.384,.096),vec3(1.,.707,.34),lamp);
	ALPHA = warmth*falloff*curtain*pleat*shade*(.39+.61*lamp);
}
