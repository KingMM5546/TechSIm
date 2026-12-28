extends RefCounted

# Keep surface detail tied to real distances across long shelves and small cabinets.
static func grain(freq:float,dark:String,light:String,warp:float)->NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 381
	noise.frequency = freq
	noise.fractal_octaves = 4
	noise.domain_warp_enabled = warp > 0.0
	noise.domain_warp_amplitude = warp
	noise.domain_warp_frequency = .012
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.noise = noise
	tex.seamless = true
	tex.color_ramp = Gradient.new()
	tex.color_ramp.set_color(0,Color(dark))
	tex.color_ramp.set_color(1,Color(light))
	return tex

static func finish(m:StandardMaterial3D,tex:Texture2D,scale:Vector3,roughness:float):
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = scale
	m.albedo_texture = tex
	m.roughness = roughness

static func apply(materials:Dictionary):
	var oak := grain(.037,"8a5f43","fff9ea",6)
	var stone := grain(.02,"e4dfd6","ffffff",1)
	var enamel := grain(.27,"9c9d96","ffffff",0)
	var cloth := grain(.21,"7f6659","fffaf1",0)
	for key in materials:
		var m:StandardMaterial3D = materials[key]
		match key:
			"b36c36","db9653","67402c","8b5a38","a96a38","b5946b":
				finish(m,oak,Vector3(.22,3.45,2.34),.5)
			"204840","356257","232d33","a44024","ffac1c":
				finish(m,enamel,Vector3.ONE*1.5,.37)
				m.metallic = .14
			"a09381","9e9080","998c7a","efd5ae":
				finish(m,stone,Vector3.ONE*.68,.86)
			"903b2c","aa5c3c","6f3123","7c3229","cd6231","b74b26","be5026","c5582a":
				finish(m,cloth,Vector3.ONE*1.25,.97)
