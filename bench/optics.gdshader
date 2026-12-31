// A wider ocular keeps both ends of a lead visible at working magnification.
// The centre is optically clear. Only the outer barrel samples nearby pixels.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;

void fragment() {
	vec2 uv=SCREEN_UV;
	vec2 q=(uv-vec2(.5,.493))/SCREEN_PIXEL_SIZE*SCREEN_PIXEL_SIZE.y;
	float r=length(q);
	vec3 barrel=vec3(.008,.013,.011);
	if (r<.468) {
		discard;
	} else if (r>.709) {
		COLOR=vec4(barrel,1.);
	} else {
		float shoulder=smoothstep(.468,.662,r);
		float stop=smoothstep(.604,.705,r);
		vec2 offset=SCREEN_PIXEL_SIZE*vec2(1.21,1.21)*shoulder;
		vec3 a=textureLod(scene,uv+offset,0.).rgb;
		vec3 b=textureLod(scene,uv-offset,0.).rgb;
		vec3 c=textureLod(scene,uv+offset*vec2(1.,-1.),0.).rgb;
		vec3 d=textureLod(scene,uv+offset*vec2(-1.,1.),0.).rgb;
		vec3 edge=(a+b+c+d)*.25;
		edge=vec3(.94,.983,.971)*edge+vec3(0.,.017,.014);
		COLOR=vec4(mix(edge,barrel,stop),smoothstep(.468,.591,r));
	}
}

