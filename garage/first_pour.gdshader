// The cup, meniscus and foam use the original hand-built mesh. All lookups
// follow the physical surface. The moving wave settles as the cup comes down.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool old_print=false;
uniform float seconds=0.0;
uniform float ripple=0.0;
varying vec2 position_in_cup;

void vertex() {
	position_in_cup=VERTEX.xz/.0472;
	if(old_print) VERTEX.y-=.006;
}

float fleck(vec2 cell) {
	vec3 f=fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
	f+=dot(f,f.yzx+33.33);
	return fract((f.x+f.y)*f.z);
}

float field(vec2 p) {
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	vec2 a=floor(p);
	return mix(mix(fleck(a),fleck(a+vec2(1.,0.)),f.x),mix(fleck(a+vec2(0.,1.)),fleck(a+vec2(1.)),f.x),f.y);
}

void fragment() {
	if(old_print) discard;
	vec2 p=position_in_cup;
	float r=length(p);
	vec2 away=p/max(r,.001);
	float flow=seconds*1.53;
	float t=flow*.226;
	float wave=(sin(p.x*6.7-flow)*.62+sin(p.y*9.4+flow)*.44)*ripple;
	vec2 drift=p+vec2(sin(t),cos(t))*.062+away*.043*wave;
	float shift=field(drift*3.6);
	float lightness=field(drift*10.8+shift*1.87);
	float spots=field(p*48.);
	float bead=smoothstep(.91,.995,r);
	float angle=1.-pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float lip=r+.082*shift+.02*wave+.032*lightness;
	float cream=smoothstep(.877,.989,lip-.184*lightness)*(.485+.251*spots);
	float sip=sin((r-.012*wave)*24.6-flow*3.)*.0138*ripple*(1.-bead);
	float cap=smoothstep(.752,.957,r+.031*wave)*smoothstep(.67,.821,spots);
	vec3 broth=mix(vec3(.146,.064,.029),vec3(.308,.127,.053),.125+.42*shift+.271*lightness);
	vec3 coffee=mix(broth,vec3(.708,.38,.137),clamp(cream+.82*cap,0.,1.));
	vec3 delta=vec3(away.x,0.,away.y)*(bead*.31+sip);
	delta+=vec3(.035*sin(9.*p.x+flow),0.,.023*cos(10.*p.y-flow))*ripple;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*delta);
	ALBEDO=coffee*(.815+.185*angle);
	ROUGHNESS=.132+.348*cream;
	SPECULAR=.48;
	METALLIC=.025;
}

