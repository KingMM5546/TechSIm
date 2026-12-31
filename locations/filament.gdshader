shader_type spatial;
render_mode unshaded,blend_add,shadows_disabled,cull_disabled,depth_draw_never;

void vertex(){
	vec4 at=MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);
	MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),at);
}

void fragment(){
	vec2 pos=UV*2.-1.;
	float r=dot(pos,pos);
	float core=.37*exp(-r*69.);
	float veil=.196*exp(-r*6.3);
	ALBEDO=vec3(1.,.491,.156)*(core+veil);
	ALPHA=1.-smoothstep(.8,1.,r);
}
