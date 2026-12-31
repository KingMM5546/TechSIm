// Sky seen between the tree crowns. The reflection panorama belongs to the
// workshop. Daylight and the cloud drift follow the garage instead of TIME
// so the background holds still when motion is reduced.
shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, fog_disabled, depth_draw_never;
varying vec3 local_view;
uniform float noon = 0.;
uniform float late = 0.;
uniform float dusk = 0.;
uniform float haze = 0.;
uniform float travel = 0.;
uniform vec3 source = vec3(-.506,.423,-1.);

float rand2(vec2 p) {
	vec3 a=fract(vec3(p.x,p.y,p.x)*vec3(.13113,.12537,.1172));
	a+=dot(a,a.yzx+16.27);
	return fract((a.x+a.y)*a.z);
}
float sky_noise(vec2 p) {
	vec2 i=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(rand2(i),rand2(i+vec2(1.,0.)),t.x),
		mix(rand2(i+vec2(0.,1.)),rand2(i+1.),t.x),t.y);
}
void vertex() { local_view=VERTEX; }
void fragment(){
	vec3 ray=normalize(local_view);
	float h=smoothstep(.0,.86,ray.y);
	vec3 horizon=mix(vec3(.97,.85,.69),vec3(.82,.918,.98),noon);
	horizon=mix(mix(horizon,vec3(1.,.64,.39),late),vec3(.87,.434,.388),dusk);
	vec3 high=mix(vec3(.40,.69,.86),vec3(.34,.64,.891),noon);
	high=mix(mix(high,vec3(.298,.50,.708),late),vec3(.12,.19,.349),dusk);
	vec3 sky=mix(horizon,high,pow(h,.452));
	float sun=max(.0,dot(ray,normalize(source)));
	float m=pow(sun,18.);
	vec3 light=mix(vec3(.28,.19,.11),vec3(.65,.248,.064),late);
	sky+=light*(m+.42*pow(sun,111.))*(1.-.4*haze);
	if(ray.y>.038) {
		vec2 p=ray.xz*(2.83/max(ray.y,.102))+vec2(travel,.266*travel);
		float shape=.59*sky_noise(p)+.263*sky_noise(p*2.19+1.27)+.147*sky_noise(p*5.54);
		float opacity=smoothstep(.44-haze*.15,.746-haze*.076,shape)*smoothstep(.04,.265,ray.y);
		vec3 cloud=mix(vec3(1.,.964,.857),vec3(1.,.728,.524),late);
		cloud=mix(cloud,vec3(.827,.527,.521),dusk);
		sky=mix(sky,cloud+(shape-.57)*.27,opacity*(.52+.34*haze));
	}
	sky=mix(sky,vec3(.87,.88,.91),haze*.21);
	ALBEDO=mix(vec3(.21,.31,.19),sky,smoothstep(-.035,.015,ray.y));
}
