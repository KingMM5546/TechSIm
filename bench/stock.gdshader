// Local centimetre coordinates keep brushed lines on the machined part,
// even when that part is removed, turned over or put on a test fixture.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 coating; // metalness, roughness, grain height, reflectance
uniform vec3 grain; // repeat / cm, value change, microsurface roughness
uniform vec3 tint;
varying vec3 location;
varying vec3 local_normal;

void vertex() {
	location = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 n = normalize(local_normal);
	vec3 weight = n*n;
	weight *= weight;
	weight /= max(dot(weight, vec3(1.0)), .0001);
	vec3 p = location * grain.x;
	vec4 a = texture(relief, p.zy)-.5;
	vec4 b = texture(relief, p.xz)-.5;
	vec4 c = texture(relief, p.xy)-.5;
	vec2 wear = a.ba*weight.x + b.ba*weight.y + c.ba*weight.z;
	vec3 slope = vec3(.0, a.g, a.r)*weight.x + vec3(b.r, .0, b.g)*weight.y + vec3(c.r, c.g, .0)*weight.z;
	// A second, wider exposure gives large, smooth panels the uneven sheen of
	// real stock while preserving the same pigment on both sides of a bevel.
	vec2 brushed = texture(relief, (p.xz+.5*p.y)*.271 + vec2(.63,.27)).ba-.5;
	float tone = (wear.x + .47*brushed.x)*grain.y;
	vec3 bend = mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * (slope-dot(slope,n)*n);
	NORMAL = normalize(NORMAL + bend * coating.z);
	ALBEDO = clamp(COLOR.rgb*tint*(1.+tone),vec3(.001),vec3(1.));
	ROUGHNESS = clamp(coating.y + grain.z*(wear.y+.59*brushed.y),.075,.96);
	METALLIC = coating.x;
	SPECULAR = coating.w;
}
