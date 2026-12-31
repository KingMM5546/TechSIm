extends RefCounted
## A material instance per drink lets the morning and household mugs rest
## independently. Animation advances only with gameplay time.
const BREW=preload("res://garage/first_pour.gdshader")

static func _glaze(mug:MeshInstance3D) -> void:
	# The two tubular handle roots terminate inside the ceramic, between
	# the 49 and 54 mm radii. Moving their end rings preserves the grip.
	var source:=mug.mesh
	if source.get_surface_count()!=3 or source.surface_get_material(0).resource_name!="enamel":return
	var smooth:=source.surface_get_arrays(0)
	var v:PackedVector3Array=smooth[Mesh.ARRAY_VERTEX]
	if v.size()!=1304:return
	for first in [954,1290]:
		for i in range(first,first+14):
			var p:=v[i]
			if p.x<.046 or p.x>.048 or absf(p.z)>.0078:return
			v[i].x+=.0035
	smooth[Mesh.ARRAY_VERTEX]=v
	var finished:=ArrayMesh.new()
	for s in source.get_surface_count():
		finished.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,smooth if s==0 else source.surface_get_arrays(s))
		finished.surface_set_material(s,source.surface_get_material(s))
	mug.mesh=finished

static func fit(liquid:MeshInstance3D):
	_glaze(liquid.get_parent() as MeshInstance3D)
	var film:=ShaderMaterial.new()
	film.shader=BREW
	for i in liquid.mesh.get_surface_count():
		var original:Material=liquid.mesh.surface_get_material(i)
		if original.resource_name=="glass":
			liquid.set_surface_override_material(i,film)
		elif original.resource_name=="matte":
			# The painted ripple is now made by light on the liquid.
			var old_mark:=ShaderMaterial.new()
			old_mark.shader=BREW
			old_mark.set_shader_parameter("old_print",true)
			liquid.set_surface_override_material(i,old_mark)

static func move(liquid:MeshInstance3D,time:float,energy:float):
	var film:=liquid.get_surface_override_material(0) as ShaderMaterial
	if film:
		film.set_shader_parameter("seconds",time)
		film.set_shader_parameter("ripple",clampf(energy,0.,1.))

