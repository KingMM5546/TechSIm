shader_type canvas_item;
render_mode unshaded;

// L1 under the bench optic. Signed distances are in the design viewport's
// pixels. Both ends read independent, persisted joint and heat states.
uniform vec2 joint;
uniform vec2 wet;
uniform vec2 hot;
uniform vec2 wear;
uniform vec2 burned;
uniform float part;
uniform bool grounded;
uniform float feed_pad;
uniform float clock_s;

float random_cell(vec2 p) {
	vec3 k = fract(vec3(p.xyx) * vec3(0.11369,0.13787,0.0973));
	k += dot(k,k.yzx+23.13);
	return fract((k.x+k.y)*k.z);
}
float cov(float d) {
	return 1.0 - smoothstep(-0.75,0.75,d);
}
float rounded(vec2 p, vec2 half_size, float rad) {
	vec2 d = abs(p)-half_size+rad;
	return length(max(d,vec2(0.0)))+min(max(d.x,d.y),0.0)-rad;
}
float bands(float value, float step_size) {
	return abs(mod(value+step_size*0.5,step_size)-step_size*0.5);
}
vec3 via(vec3 base, vec2 p, float radius) {
	float f=length(p);
	float k=clamp(0.47-dot(p,vec2(0.37,0.60))/radius,0.0,1.0);
	base=mix(base,vec3(0.022,0.072,0.069),cov(f-radius-2.1));
	base=mix(base,mix(vec3(0.58,0.29,0.09),vec3(0.98,0.84,0.51),k),cov(f-radius));
	base=mix(base,vec3(0.065,0.105,0.092),cov(f-radius*0.68));
	return mix(base,vec3(0.011,0.039,0.042),cov(length(p-vec2(0.,1.35))-radius*0.54));
}
vec3 smd(vec3 base, vec2 p, float grain) {
	float box=rounded(p,vec2(32.,14.),3.);
	base=mix(base,vec3(0.83,0.77,0.59),cov(abs(box-4.2)-0.8));
	base*=1.-0.58*cov(rounded(p-vec2(2.,3.),vec2(32.,14.),2.)-1.);
	vec3 finish=mix(vec3(0.25,0.31,0.32),vec3(0.97,0.91,0.72),0.6+0.3*cos(p.y*0.38+1.7));
	vec3 insulator=vec3(0.075,0.11,0.105)+0.031*grain;
	insulator+=0.17*cov(abs(p.y+10.)-0.8);
	insulator+=0.08*cov(abs(abs(p.x)-19.)-0.65);
	return mix(base,mix(insulator,finish,smoothstep(20.,21.,abs(p.x))),cov(box));
}
vec3 pad_finish(vec2 p,float noise_sample,float use_count,float flux,float scorched) {
	float shine=clamp(0.54-dot(p,vec2(.006,.0025))+0.1*sin(.06*p.x-.07*p.y),0.,1.);
	vec3 metal=mix(vec3(.48,.24,.095),vec3(.98,.76,.41),shine);
	metal+=.016*sin(p.y*2.4)+.035*noise_sample;
	float hair=bands(p.x+sin(p.y*.056)*4.+p.y*0.49,37.);
	metal-=.065*min(1.,use_count*.1)*cov(hair-.8);
	metal=mix(metal,vec3(.61,.32,.039),.39*flux);
	float stain=clamp(scorched*.51,0.,.83);
	metal*=1.-stain*smoothstep(25.,60.,length(p*vec2(1.,.82))+noise_sample*9.);
	return metal;
}
vec3 meniscus(vec3 base,vec2 pos,float condition,float temp,float noise_sample,float seconds,bool feeding) {
	bool dull=condition>1.5 && condition<2.5;
	bool spill=condition>3.5;
	float molten=smoothstep(.36,.62,temp);
	float show_part=condition<.5 ? (feeding?smoothstep(.14,.54,temp):0.) : 1.;
	float movement=molten*(.9+.8*sin(seconds*7.6));
	vec2 q=(pos-vec2(12.,0.))/vec2(27.+movement,43.+movement*.42);
	if (dull) q*=vec2(1.13,1.18);
	// A wet fillet follows the flat endcap instead of forming a sphere.
	vec2 exponent=vec2(2.9-molten*.6,4.0-molten*.9);
	float shape=pow(pow(abs(q.x),exponent.x)+pow(abs(q.y),exponent.y),.29);
	shape+=.015*sin(q.y*7.+q.x*3.)+.011*cos(q.x*6.-q.y*4.);
	if (spill) shape=min(shape,length((pos-vec2(10.,48.))/vec2(16.,34.)));
	if (dull) shape+=noise_sample*.061;
	float d=(shape-show_part)*32.;
	float rim=smoothstep(.34,1.,shape);
	float z=sqrt(max(.04,1.-dot(q,q)*.52));
	vec3 n=normalize(vec3(q.x-.3,.44*q.y+.21*q.y*q.y*q.y,z));
	float reflection=.55+.32*n.x-.39*n.y+.29*z;
	float glint=pow(max(0.,dot(n,normalize(vec3(-.4,-.52,.8)))),18.);
	float warm=pow(max(0.,dot(n,normalize(vec3(.5,.42,.65)))),13.);
	vec3 alloy=mix(vec3(.14,.21,.22),vec3(.82,.85,.80),clamp(reflection,0.,1.));
	alloy+=vec3(.58,.64,.57)*glint+vec3(.62,.42,.15)*warm;
	alloy-=.31*rim;
	alloy-=.29*exp(-abs(n.y+n.x*.29-.11)*11.)*(1.-rim);
	alloy+=vec3(.31,.35,.35)*exp(-abs(n.y+n.x*.37+.36)*31.);
	alloy+=.033*noise_sample;
	alloy+=.27*exp(-abs(q.x+.52+.075*sin(q.y*2.))*31.);
	alloy-=.18*smoothstep(.35,.9,q.x);
	if (dull) alloy=mix(alloy,vec3(.41,.45,.42)+.17*noise_sample,.80);
	alloy+=molten*vec3(.31,.18,.067);
	alloy+=.38*molten*exp(-abs(shape-.81)*39.);
	float alpha=smoothstep(.05,.23,show_part);
	base*=1.-.46*alpha*cov(d-3.1);
	return mix(base,alloy,cov(d)*alpha);
}
void fragment() {
	vec2 p=(UV-vec2(.5))*vec2(842.,472.);
	vec2 a=abs(p);
	float grain=random_cell(floor(p*1.33))-.5;
	float satin=random_cell(floor(vec2(p.x*.33,p.y*.49)))-.5;
	float light=exp(-dot((p+vec2(73.,75.))/443.,(p+vec2(73.,75.))/443.));
	vec3 board=mix(vec3(.033,.124,.117),vec3(.072,.285,.239),light);
	float weave=sin(p.x*2.71)*sin(p.y*2.51);
	board+=.029*grain+.014*satin+.005*weave;
	// Buried angled traces under translucent solder mask.
	float dogleg=clamp(a.x-165.,0.,67.);
	float mid=p.y+(p.x<0.?-1.:1.)*dogleg;
	float tracks=cov(bands(mid+8.,16.)-2.8)*smoothstep(150.,210.,a.x);
	float contour=cov(abs(bands(mid+8.,16.)-3.9)-.64)*smoothstep(150.,210.,a.x);
	board+=tracks*vec3(.035,.066,.018)-.039*contour;
	float crossband=a.y-clamp(a.x-45.,0.,75.);
	float b=cov(bands(crossband,14.)-2.4)*smoothstep(93.,150.,a.y);
	board+=b*vec3(.022,.062,.042);
	// Keep-out outline and low-contrast silkscreen printing.
	float label_line=rounded(p,vec2(200.,97.),16.);
	board=mix(board,vec3(.69,.71,.56),.52*cov(abs(label_line)-1.2));
	float graphic=rounded(vec2(a.x-110.,a.y-177.),vec2(85.,24.),4.);
	board=mix(board,vec3(.68,.78,.66),.42*cov(abs(graphic)-.95));
	// Traces run to independent plated pads at opposite ends of L1.
	float flow_y=p.y+(p.x<0.?1.:-1.)*clamp(a.x-235.,0.,47.);
	float line_dist=max(abs(flow_y)-12.,160.-a.x);
	float copper_light=.55+.21*sin(p.x*.016)+.09*sin(p.y*.15)+.09*grain;
	vec3 copper=mix(vec3(.48,.20,.054),vec3(1.,.77,.38),copper_light);
	board=mix(board,vec3(.052,.092,.077),cov(line_dist-4.));
	board=mix(board,copper,cov(line_dist));
	board+=vec3(.15,.11,.04)*cov(abs(line_dist+1.5)-.7);
	// ENIG through-holes, resistor pairs and peripheral logic package.
	if (a.y>133. && a.y<207. && a.x<211.) {
		vec2 v=vec2(mod(a.x-20.,35.)-17.5,a.y-177.);
		if (a.x>26. && a.x<195.) board=via(board,v,8.);
	}
	if (a.x>212. && a.x<305.) {
		if (abs(a.y-98.)<26.) board=smd(board,vec2(a.x-254.,a.y-98.),grain);
		if (abs(a.y-151.)<26.) board=smd(board,vec2(a.x-254.,a.y-151.),grain);
	}
	if (a.x>287. && a.y<196.) {
		vec2 point=vec2(a.x-325.,abs(p.y+(p.x<0.?47.:-47.))-51.);
		board=via(board,point,10.);
	}
	if (a.x>339. && a.y<192.) {
		float finger=bands(p.y,26.);
		vec3 metal=vec3(.68,.64,.48)+.21*cos(.24*p.x)+.04*grain;
		float pin=max(finger-5.,356.-a.x);
		board=mix(board,vec3(.03,.08,.08),cov(pin-2.));
		board=mix(board,metal,cov(pin));
		float chip=rounded(vec2(a.x-442.,p.y),vec2(54.,183.),8.);
		board*=1.-.48*cov(chip-4.);
		board=mix(board,vec3(.105,.122,.123)+grain*.041,cov(chip));
		board+=.13*cov(abs(chip+2.)-.85);
	}
	float idx=step(0.,p.x);
	float type=mix(joint.x,joint.y,idx);
	float temp=mix(hot.x,hot.y,idx);
	float flux=mix(wet.x,wet.y,idx);
	float age=mix(wear.x,wear.y,idx);
	float scars=mix(burned.x,burned.y,idx);
	vec2 q=vec2(a.x-124.,p.y);
	// Nearby return eyes make a spill into a short physically legible.
	if (p.y>70. && abs(q.x-10.)<20.) {
		float trace=max(abs(q.x-10.)-3.2,84.-p.y);
		board=mix(board,vec3(.17,.38,.29),cov(trace));
		float contact=rounded(q-vec2(10.,84.),vec2(11.,9.),4.);
		board=mix(board,vec3(.041,.085,.08),cov(contact-2.));
		board=mix(board,copper,cov(contact));
		if (type>3.5) board+=vec3(.43,.087,.014)*cov(contact);
		board=via(board,q-vec2(10.,129.),7.);
	}
	float pad=rounded(q,vec2(53.,66.),12.);
	float dark=smoothstep(.05,.8,scars);
	board*=1.-.67*dark*cov(pad-11.-grain*13.);
	board=mix(board,vec3(.071,.12,.096),cov(pad-4.4));
	board=mix(board,pad_finish(q,grain,age,flux,scars),cov(pad));
	board+=vec3(.21,.18,.12)*cov(abs(pad+1.8)-.74);
	if (flux>0.) {
		float drop=length(q*vec2(.98,.87)) + 1.7*sin(q.y*.22)+1.9*cos(q.x*.33);
		board=mix(board,vec3(.95,.44,.048),.59*cov(drop-47.));
		board+=vec3(.31,.25,.09)*cov(abs(drop-47.)-1.3);
		board+=.53*cov(length(q-vec2(-17.,-42.))-4.);
	}
	if (part>.5) {
		float body=rounded(p,vec2(126.,38.),6.);
		float shade=rounded(p-vec2(0.,7.),vec2(130.,40.),7.);
		board*=1.-.63*cov(shade-1.);
		vec3 ceramic=vec3(.063,.088,.098)+grain*.047+.007*sin(p.x*1.47);
		ceramic+=vec3(.09,.09,.086)*smoothstep(24.,36.,-p.y);
		ceramic+=.16*cov(abs(p.y+34.)-1.);
		ceramic-=.043*cov(abs(p.y-31.)-4.);
		ceramic=mix(ceramic,vec3(.43,.45,.39),.34*cov(abs(a.x-66.)-2.));
		if (part<1.5) {
			float crack=abs(p.x+28.+.31*p.y+.6*abs(mod(p.y,13.)-6.5));
			ceramic*=1.-.88*cov(crack-2.);
			ceramic+=.16*cov(abs(crack-3.2)-.6);
		}
		float strip=smoothstep(91.,92.,a.x);
		vec3 endcap=vec3(.69,.71,.65)+.13*cos(p.y*.08)+grain*.058;
		endcap+=.27*cov(abs(p.y+32.)-2.);
		board=mix(board,mix(ceramic,endcap,strip),cov(body));
		board+=.063*cov(abs(body+1.8)-1.);
	}
	if (abs(q.x)<63. && abs(q.y)<96.) {
		board=meniscus(board,q,type,temp,grain,clock_s,abs(idx-feed_pad)<.25);
	}
	if (temp>.002) {
		float spot=exp(-dot(q,q)/4400.);
		board+=vec3(.71,.23,.029)*spot*smoothstep(.16,1.,temp);
	}
	float edge=length((UV-.5)*vec2(1.1,1.35));
	board*=1.-.52*smoothstep(.35,.87,edge);
	if (!grounded) board*=vec3(.82,.86,.89);
	COLOR=vec4(board,1.);
}
