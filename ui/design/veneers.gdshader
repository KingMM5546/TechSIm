shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Local units are cm. Grain stays registered to each real front slat
// through orbit, zoom and case changes.
varying vec3 point;
uniform float power:hint_range(0.,1.)=0.;
void vertex(){ point=VERTEX; }
void fragment() {
	vec3 paint=COLOR.rgb;
	float chrome=.125;
	float rough=.51;
	if (point.z>17.6 && point.x>-8.75 && point.x<2.85 && point.y>3.3 && point.y<32.3) {
		float n=(point.x+8.29)/1.188;
		float section=floor(n+.5);
		float u=fract(n+.5)-.5;
		float v=point.y+7.72*section;
		float sway=sin(v*.53+section)*.54+.41*sin(v*1.31+section*11.);
		float lines=sin(14.*u+sway)+.5*sin(38.*u+1.8*sway)+.3*sin(57.*u-.7*sway);
		float grain=lines*.068;
		paint=paint*vec3(.82,.74,.70)*(1.+grain);
		paint+=.031*smoothstep(.19,.31,u);
		chrome=.04;
		rough=.55;
	} else {
		float brightness=dot(paint,vec3(.299,.587,.114));
		paint*=1.-.23*smoothstep(.35,.92,brightness);
		float weave=.004*sin(point.y*17.3+point.z*.37);
		paint+=weave;
		chrome=mix(.17,.08,smoothstep(.33,.71,brightness));
	}
	if (point.z>17.91 && distance(point.xy,vec2(6.81,28.92))<.83) {
		paint=mix(paint,vec3(.14,.66,.51),power);
		EMISSION=power*vec3(.26,.79,.56);
	}
	ALBEDO=paint;
	METALLIC=chrome;
	ROUGHNESS=rough;
}
