// Wardrobe variation for the five approved skinned bases. Mesh->COLOR was
// authored in the original bind space so raised arms retain their own color.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D surface : filter_linear_mipmap;
uniform sampler2D fabric_normal : hint_normal, filter_linear_mipmap;
uniform vec4 coat : source_color;
uniform vec4 trouser : source_color;
uniform vec4 cap : source_color;
uniform float garment_value = 0.45;
uniform float trouser_value = 0.31;
uniform float cap_value = 0.4;
uniform float silver = 0.0;
uniform int style = 0;

void fragment() {
	vec3 fabric = texture(base, UV).rgb;
	vec3 response = texture(surface,UV).rgb;
	float value = dot(fabric,vec3(.29,.59,.12));
	float mask = COLOR.r;
	float skin = smoothstep(.11,.31,fabric.r-fabric.b) * smoothstep(.045,.12,fabric.r-fabric.g);
	if (style == 0) {
		// Red shirt, teal cap. Restrict dye to the sleeve's red fabric.
		mask *= smoothstep(.071,.222,fabric.r-fabric.g);
	} else if (style == 1) {
		// Indigo jacket over a bone-white tee.
		mask *= smoothstep(-.006,.035,fabric.b-fabric.r);
		mask *= 1.0 - skin;
	} else if (style == 2) {
		// Woven denim bib, golden sleeves.
		mask *= 1.0-smoothstep(.018,.163,fabric.r-fabric.b);
	} else if (style == 3) {
		// Green cotton.
		mask *= smoothstep(-.028,.055,fabric.g-fabric.r);
	} else {
		// Mustard top.
		mask *= smoothstep(.011,.081,fabric.g-fabric.b);
	}
	vec3 dye = coat.rgb*clamp(value/garment_value,.13,1.47);
	vec3 jeans = trouser.rgb*clamp(value/trouser_value,.14,1.62);
	vec3 hat = cap.rgb*clamp(value/cap_value,.14,1.47);
	vec3 print_color = mix(fabric,dye,mask*.979);
	print_color = mix(print_color,jeans,COLOR.g*.946);
	print_color = mix(print_color,hat,COLOR.b*.962);
	float strands = smoothstep(.04,.37,value);
	vec3 hair = vec3(.21,.196,.174) + vec3(.591,.582,.56)*strands;
	print_color = mix(print_color,hair,silver*(1.0-skin)*COLOR.a*(1.0-COLOR.b));
	ALBEDO = print_color;
	ROUGHNESS = max(.49,response.g);
	METALLIC = response.b*.45;
	AO = response.r;
	NORMAL_MAP = texture(fabric_normal,UV).xyz;
	NORMAL_MAP_DEPTH = .69;
}
