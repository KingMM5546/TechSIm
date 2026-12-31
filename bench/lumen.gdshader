shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool fault = false;
uniform bool complete = false;
uniform bool reduced = false;
uniform int test_mode = 0;

vec3 bars(float x){
	return x<.143 ? vec3(.82,.82,.77) : x<.286 ? vec3(.84,.75,.06) :
		x<.429 ? vec3(.047,.73,.68) : x<.572 ? vec3(.09,.68,.09) :
		x<.715 ? vec3(.69,.075,.56) : x<.858 ? vec3(.76,.05,.043) : vec3(.031,.071,.68);
}
void fragment(){
	float t = reduced ? .0 : TIME;
	vec2 p = UV;
	vec3 col = bars(p.x)*.77;
	float scan = .93+.07*sin(p.y*845.);
	if (fault){
		float band = floor(p.x*103.);
		float tear = fract(sin(band*1.7+24.)*551.9978);
		float h=fract(p.y*.7+t*.36);
		col = mix(vec3(.007,.012,.023),bars(fract(tear+.2*h))*.37,step(.63,tear));
		if (h>.77 && h<.81) col*=.19;
		if (p.x>.39 && p.x<.73) col*=.079;
	} else if(test_mode==1){
		col = vec3(.75,.08,.08);
		if (mod(t*2.,3.)>1.) col=vec3(.11,.74,.1);
		if (mod(t*2.,3.)>2.) col=vec3(.06,.11,.74);
	} else {
		if (p.y>.76) col=vec3(floor(p.x*12.)/12.)*.9;
		if (p.y>.917) col=complete ? vec3(.02,.323,.226) : vec3(.018,.036,.06);
		float ring = length((UV-vec2(.5)) * vec2(1.78,1.));
		if (abs(ring-.421)<.004) col=vec3(.98);
		if (abs(UV.x-.5)<.0017 || abs(UV.y-.5)<.002) col=vec3(.11);
	}
	ALBEDO = col*scan;
}
