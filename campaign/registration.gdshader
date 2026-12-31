shader_type canvas_item;
render_mode unshaded;
// A fixed plate contributes the cool channel. The second camera turns
// around the optical centre, then translates in science-field pixels.
uniform vec2 shift;
uniform float cosine;
uniform float sine;
uniform vec2 extent;
void fragment(){
	vec2 v=(UV-vec2(.5))*extent-shift;
	vec2 moved=vec2(v.x*cosine+v.y*sine,v.y*cosine-v.x*sine)/extent+vec2(.5);
	vec3 a=texture(TEXTURE,UV).rgb;
	vec3 b=texture(TEXTURE,clamp(moved,vec2(.001),vec2(.999))).rgb;
	vec2 bound=min(moved,vec2(1.)-moved);
	float coverage=smoothstep(0.0,.032,min(bound.x,bound.y));
	vec3 sep=vec3(b.r,.74*a.g+.26*b.g,a.b);
	vec3 fixed_only=vec3(.16,.50,.57)*a;
	vec3 light=mix(fixed_only,sep,coverage);
	float vig=1.0-.31*smoothstep(.29,.69,length(UV-.5));
	COLOR=vec4(light*vig*.90,1.);
}
