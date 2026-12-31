shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 point;
void vertex() {
	point=VERTEX;
}
float line(float coordinate,float edge) {
	return 1.-smoothstep(.04,.04+max(.08,fwidth(coordinate)),abs(coordinate-edge));
}
void fragment() {
	vec2 p=point.xz;
	float rad=length(p);
	float angle=atan(p.y,p.x)/6.2831853+.5;
	float tick=1.-smoothstep(.05,.16,abs(fract(angle*120.+.5)-.5));
	float marks=line(rad,21.95)*.48+line(rad,23.89)*.65;
	float index=1.-smoothstep(.1,.18,abs(fract(angle*12.+.5)-.5));
	marks+=tick*smoothstep(23.65-index*1.39,23.8-index*1.39,rad)*(1.-smoothstep(24.,24.15,rad));
	vec3 stone=vec3(.24,.34,.316)+.009*cos(rad*5.6);
	stone=mix(stone,vec3(.93,.8,.54),clamp(marks*.86,0.,1.));
	float footprint=length(max(abs(p)-vec2(8.,13.75),vec2(0.)));
	stone*=mix(.33,1.,smoothstep(0.,8.6,footprint));
	stone*=mix(.55,1.,smoothstep(-.8,-.01,point.y));
	ALBEDO=stone;
	ROUGHNESS=.65;
	METALLIC=.13;
}

