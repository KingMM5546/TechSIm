shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// The nacre is part of the casting. Its grain follows a leaf or crystal
// through its full rotation. Pigment determines how much light escapes.
varying vec3 object_position;
varying vec3 base_pigment;
varying vec3 chamber_point;
uniform vec4 return_light = vec4(0.);

void vertex(){
	object_position=VERTEX;
	base_pigment=COLOR.rgb;
	chamber_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float grit(vec3 p){
	return fract(sin(dot(p,vec3(157.53,73.51,47.93)))*471.3859);
}

float wavelet(vec3 p){
	vec3 a=floor(p);
	vec3 b=fract(p);
	b=b*b*(3.-2.*b);
	vec3 h=vec3(1.,0.,1.);
	return mix(mix(mix(grit(a),grit(a+h.xyy),b.x),mix(grit(a+h.yxy),grit(a+h.xxy),b.x),b.y),
		mix(mix(grit(a+h.yyx),grit(a+h.xyx),b.x),mix(grit(a+h.yxx),grit(a+h.xxx),b.x),b.y),b.z);
}

void fragment(){
	vec3 p=object_position;
	float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float value=dot(base_pigment,vec3(.237,.651,.112));
	float sheen=smoothstep(.12,.86,value);
	float grain=wavelet(p*vec3(14.8,8.,19.1))-.5;
	float drift=wavelet(p*vec3(.916,.677,1.24))-.5;
	float shell=sin(p.x*3.9+p.y*8.3+1.19*sin(p.z*1.87)+drift*5.7+grain*.4);
	float wave=dot(NORMAL,normalize(vec3(.51,.26,.85)))+drift*.28+p.y*.31+grain*.086;
	vec3 color_line=.5+.5*cos(vec3(1.36,3.7,5.8)+wave*10.28+6.7*edge+shell*.416);
	vec3 nacre=mix(base_pigment*.813,vec3(.28,.71,.81),.138)*color_line+base_pigment*.63;
	float opacity=clamp(.143+.157*sheen+.251*edge+.139*drift+.072*shell,.056,.607);
	ALBEDO=mix(base_pigment,nacre,opacity)*(.974+grain*.045+shell*.011);
	METALLIC=.27+.116*edge+.122*(1.-sheen);
	ROUGHNESS=.291+.031*shell+.074*grain;
	SPECULAR=.389;
	EMISSION=color_line*edge*edge*.118;
	// The optic illuminates only its own ceramic. Keep a single preloaded
	// material through the last input and the full reveal.
	if (return_light.w>0.){
		vec3 toward=mat3(VIEW_MATRIX)*(return_light.xyz-chamber_point);
		float dist=max(.001,length(toward));
		vec3 beam=toward/dist;
		float facing=max(0.,dot(NORMAL,beam));
		float scatter=clamp(1.-dist/11.193,0.,1.);
		float spec=pow(max(.0,dot(NORMAL,normalize(beam+VIEW))),54.);
		vec3 intensity=vec3(.42,.824,.981)*scatter*scatter*return_light.w;
		EMISSION+=intensity*(ALBEDO*(.391+.793*facing)+.937*spec);
	}
}
