## Surface setup for the 11 x 9 m garage and the exterior.
## The two static models use soft contact and bounce baked into vertex colours.
extends RefCounted


static func apply(root: Node) -> void:
	for item in root.find_children("*", "MeshInstance3D", true, false):
		var instance := item as MeshInstance3D
		for i in instance.mesh.get_surface_count():
			var mat := instance.mesh.surface_get_material(i) as StandardMaterial3D
			if not mat:
				continue
			var flags: int = (instance.mesh as ArrayMesh).surface_get_format(i)
			if flags & Mesh.ARRAY_FORMAT_COLOR:
				mat.vertex_color_use_as_albedo = true
				mat.vertex_color_is_srgb = true
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			match mat.resource_name:
				"Distant neighborhood":
					mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					mat.disable_fog = true
					instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				"stone", "road", "lawn":
					mat.metallic_specular = .17
					mat.roughness = .85
				"floor":
					mat.metallic_specular = .342
				"Opal 2700 K", "Warm enamel":
					# Room and close-up views share the same instrument resource.
					# Keep room exposure changes local to this instance.
					var opal := mat.duplicate() as StandardMaterial3D
					opal.emission_energy_multiplier *= .54
					instance.set_surface_override_material(i,opal)
				"bulb":
					mat.emission_enabled = true
					mat.emission = Color("ffb64d")
					mat.albedo_color = Color("ffe4b1")
					mat.emission_energy_multiplier = .875
				"foliage", "Oak twigs":
					mat.backlight_enabled = true
					mat.backlight = Color(.33, .312, .142)
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED


# The opening is 6.30 m across and 3.12 m high. Project the bounds of each
# static object back onto its plane across the day’s sunlight angles. An object
# entirely outside the aperture only receives baked and local practical light.
static func cull_shadow_casters(root: Node3D) -> void:
	for instance: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if instance.name in ["Plaster and joinery","Door jambs","Sectional door","Fir ceiling"]:
			continue
		var bounds: AABB = instance.global_transform * instance.get_aabb()
		var reach := bounds.position.x + 5.5
		if instance.name in ["Slab and runner","Street"] or (reach > 0. and (
				bounds.position.y + .205 * reach > 3.235 or bounds.position.z + .164 * reach > 3.31)):
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func light(root: Node3D, at: Vector3, color: String, radius: float, energy: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	root.add_child(lamp)
	lamp.position = at
	lamp.light_color = Color(color)
	lamp.light_energy = energy
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.32
	return lamp


static func lighting(root: Node3D) -> Environment:
	cull_shadow_casters(root)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var reflection := PanoramaSkyMaterial.new()
	reflection.panorama = load("res://assets/environment/atelier.hdr")
	reflection.energy_multiplier = .694
	sky.sky_material = reflection
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f2dfcb")
	env.ambient_light_energy = .516
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = .863
	env.fog_enabled = true
	env.fog_density = .0034
	env.fog_light_color = Color("fff1e0")
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.name = "West sun"
	sun.light_color = Color("ffdeb0")
	sun.light_energy = .648
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 19
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_normal_bias = 1.83
	sun.shadow_bias = .162
	sun.look_at(Vector3(1., -.423, -.506))
	# Static fittings use baked diffuse spill. These practicals also
	# illuminate the moving people, in-hand props and polished instrument faces.
	light(root, Vector3(-3.68, 2.37, -.295), "ffe3b3", 4.65, .825)
	light(root, Vector3(-.077, 1.429, -3.824), "ffcf87", 1.682, .682)
	var sconce := SpotLight3D.new()
	root.add_child(sconce)
	sconce.name = "Reading lamp"
	sconce.position = Vector3(5.034,2.021,1.13)
	sconce.light_color = Color("ffb15d")
	sconce.light_energy = 2.224
	sconce.spot_angle = 58.
	sconce.spot_angle_attenuation = .88
	sconce.spot_attenuation = 1.14
	sconce.spot_range = 2.34
	sconce.look_at(Vector3(5.385,1.129,1.13))
	light(root, Vector3(3.4, 1.45, 3.568), "ffba67", 2.532, .677)
	light(root, Vector3(-5.03, 2.21, -3.791), "ffac4c", 1.43, .822)
	light(root, Vector3(-5.03, 2.21, 3.791), "ffac4c", 1.43, .822)
	light(root, Vector3(3.713, 2.134, -1.18), "ffe5b1", 3.495, .591)
	return env
