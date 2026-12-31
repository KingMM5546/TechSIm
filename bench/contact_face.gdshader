shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Local coordinates match the thirteen pads on the service edge.
// Keep this in material space so it survives zoom, rotation and low light.
uniform bool exposed = false;
uniform float sample_id = 0.;
// Transient nib coverage in board coordinates. Reversed limits mean idle.
uniform vec2 wipe_band = vec2(7.0,-7.0);
uniform vec3 brass : source_color = vec3(0.79, 0.57, 0.29);
uniform vec3 polish : source_color = vec3(0.96, 0.76, 0.42);
uniform vec3 residue : source_color = vec3(0.30, 0.18, 0.08);
uniform vec3 deposit : source_color = vec3(0.27, 0.51, 0.40);
uniform vec3 rim : source_color = vec3(0.48, 0.36, 0.15);

float hash21(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1217, .1132, .1345));
	q += dot(q, q.yzx + 33.31);
	return fract((q.x + q.y) * q.z);
}

float grain(vec2 p){
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash21(i), hash21(i+vec2(1.,0.)), f.x),
		mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)), f.x),f.y);
}

void fragment(){
	vec2 p = (UV-.5) * vec2(6.57,2.75);
	float pin = round(p.x/.504);
	vec2 at = vec2(p.x - pin*.504,p.y);
	vec2 edge = abs(at) - vec2(.066,1.277);
	if(length(max(edge,vec2(0.)))>.085) discard;
	vec2 s = p + vec2(sample_id*1.31,1.77);
	float fine = grain(s*vec2(80.,11.));
	float wide = grain(s*vec2(15.,3.));
	float brush = (fine*.47 + wide*.28 + .1*grain(s*vec2(10.,88.)));
	float polished = 1.-smoothstep(.022,.067,abs(at.x+.008*pin-.013*p.y));
	vec3 gold = mix(brass,polish,clamp(.63*brush+.32*polished,0.,1.));
	float film = 0.;
	float pits = 0.;
	if (exposed) {
		float cluster = grain(s*vec2(3.1,2.8))*.36 + grain(s*vec2(15.,17.))*.22 + grain(s*63.)*.17;
		float band = length(vec2((p.x-.07)/2.62,(p.y-.18*p.x-.08)/1.16));
		float age = clamp(1.0-band + cluster-.36,0.,1.);
		film = smoothstep(.14,.44,age)*(.85+.15*wide);
		float verdigris = grain(7.*s)+.56*grain(17.*s)+.25*grain(55.*s);
		pits = smoothstep(.90,1.24,verdigris+age*.18-fine*.21);
		float cut = smoothstep(.025,.033,abs(at.x-p.y*.019))*.28+.71;
		film *= cut;
		if (wipe_band.x <= wipe_band.y) {
			float nib = max(wipe_band.x-p.x,p.x-wipe_band.y);
			film *= smoothstep(.06,.24,nib);
		}
		vec3 dark = mix(residue,rim,grain(s*37.));
		vec3 rough = mix(dark,deposit*(.69+.61*fine),pits);
		gold = mix(gold,rough,film);
	}
	ALBEDO = gold;
	ROUGHNESS = clamp(.255+brush*.2+film*.37+film*pits*.08,.21,.95);
	METALLIC = .56*(1.-film*.8);
	SPECULAR = .54;
}
