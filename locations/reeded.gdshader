shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;

// Glass dimensions are in local metres. The rolled backing is strongest at
// the edges and weakens with distance to prevent moire in the far windows.
uniform float ribs = 0.0;
uniform float fogging = 0.0;
varying vec3 point;
varying vec3 facing;

void vertex(){
	point=VERTEX;
	facing=NORMAL;
}

void fragment(){
	if (!FRONT_FACING) { NORMAL=-NORMAL; }
	float u=mix(point.x,point.z,step(0.5,abs(facing.x)));
	float gain=1.0-smoothstep(0.003,0.013,fwidth(u));
	float line=sin(6.2831853*u*31.0);
	float facet=gain*ribs;
	float edge=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.);
	vec3 right=normalize(cross(NORMAL,normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz)));
	NORMAL=normalize(NORMAL+right*(0.29*facet*line));
	float skim=smoothstep(.955,.999,sin(u*4.45+point.y*.88));
	float crest=pow(.5+.5*line,4.);
	ALBEDO=COLOR.rgb*vec3(.74,.86,.932)+vec3(.096*crest*facet);
	ROUGHNESS=.093+fogging*.216;
	SPECULAR=.66;
	ALPHA=.084+.43*edge+.17*ribs+facet*crest*.202+.087*skim+fogging*.154;
}
