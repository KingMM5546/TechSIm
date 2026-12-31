shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec4 photo = texture(TEXTURE,UV);
	float radius = length(UV - vec2(.5));
	vec3 backdrop = mix(vec3(.98,.81,.50),vec3(.93,.65,.34),UV.y);
	vec3 fill = mix(backdrop,photo.rgb,photo.a);
	vec3 ink = mix(fill,vec3(.99,.97,.89),smoothstep(.452,.468,radius));
	COLOR = vec4(ink,1. - smoothstep(.48,.499,radius));
}
