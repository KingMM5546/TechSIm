shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(.51,.93,1.,.71);
uniform float intensity : hint_range(0.,2.) = 1.;
uniform float spike : hint_range(0.,1.) = .0;

void vertex() {
	// Face the optical axis. Centre follows the actual moving ceramic part.
	vec4 origin=MODELVIEW_MATRIX[3];
	float factor=length(MODELVIEW_MATRIX[0].xyz);
	MODELVIEW_MATRIX=mat4(vec4(factor,0.,0.,0.),vec4(0.,factor,0.,0.),vec4(0.,0.,1.,0.),origin);
}

void fragment() {
	vec2 p=UV*2.-1.;
	float d=length(p);
	float core=exp(-d*6.4)+.089*exp(-d*2.1);
	float crosslight=.32*exp(-abs(p.x*p.y)*455.)*pow(max(0.,1.-d),2.);
	float glow=clamp(core+crosslight*spike,0.,1.)*(1.-smoothstep(.74,.98,d));
	ALBEDO=color.rgb;
	ALPHA=color.a*intensity*glow;
}

