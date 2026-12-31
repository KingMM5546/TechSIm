## Authoring helper. Run from project root, --headless -s garage/art/cook.gd
## -- --fixture Bungalow Block ...
## Reads only the staging bytes written by street_kit.py and packs real meshes.
extends SceneTree

const MATERIALS := {
	"metal":Vector2(.71,.39), "enamel":Vector2(.14,.39), "glass":Vector2(.18,.14),
	"brass":Vector2(.69,.31), "matte":Vector2(0,.81), "bulb":Vector2(0,.26),
	"rubber":Vector2(0,.91),"oak":Vector2(0,.47),"grain":Vector2(0,.54),
	"skin":Vector2(.01,.689),"stone":Vector2(.02,.74),"cloth":Vector2(0,.93)
}
const MAPS := ["brick","bark","cloth","enamel","grain","lawn","leather","metal","oak","plaster","rubber","soil","stone","floor","road"]
var _shared := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--fixture"):
		printerr("FAIL authoring requires --fixture")
		quit(1)
		return
	for key in args:
		if key.begins_with("--"): continue
		var result := _cook(key)
		if result != OK:
			printerr("FAIL ",key," ",result)
			quit(1)
			return
	quit(0)


func _surface(label: String, baked: bool) -> StandardMaterial3D:
	var k := label+str(baked)
	if _shared.has(k):
		return _shared[k]
	var mat := StandardMaterial3D.new()
	_shared[k] = mat
	mat.resource_name = label
	var finish: Vector2 = MATERIALS.get(label,Vector2(0.,.87))
	mat.metallic = finish.x
	mat.roughness = finish.y
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var source := "metal" if label=="brass" else label
	if source in MAPS:
		var path := "res://assets/environment/surface/"+source
		mat.albedo_texture = load(path+("_base.png" if source=="bark" else "_base.jpg"))
		if not baked:
			mat.normal_enabled = true
			mat.normal_texture = load(path+"_normal.jpg")
			mat.normal_scale = .42
	if baked:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if label=="glazing":
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.,1.,1.,.135)
		mat.metallic = .12
		mat.roughness = .128
	if label=="Oak twigs":
		mat.albedo_texture = preload("res://assets/environment/surface/oak_twigs_base.png")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = .583
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if label=="foliage":
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if label=="bulb":
		mat.emission_enabled = true
		mat.emission = Color("ffac45")
		mat.emission_energy_multiplier = .984
	if label=="flash":
		mat.emission_enabled = true
		mat.emission = Color("ffe7a6")
		mat.emission_energy_multiplier = 1.67
	if label=="skin":
		mat.metallic_specular = .21
	return mat


func _cook(key: String) -> Error:
	var file := FileAccess.open("res://garage/art/.scratch/"+key+".buf", FileAccess.READ)
	if not file: return FileAccess.get_open_error()
	if file.get_32()!=0x324D5354: return ERR_FILE_UNRECOGNIZED
	var baked := file.get_32()==1
	var pieces := file.get_32()
	var scene := Node3D.new()
	scene.name = key
	var surfaces := 0
	for i in pieces:
		var item := MeshInstance3D.new()
		item.name = file.get_pascal_string()
		scene.add_child(item)
		item.owner = scene
		var mesh := ArrayMesh.new()
		item.mesh = mesh
		var count := file.get_32()
		for j in count:
			var surface := file.get_pascal_string()
			var nv := file.get_32()
			var ni := file.get_32()
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(nv*12).to_vector3_array()
			arrays[Mesh.ARRAY_NORMAL] = file.get_buffer(nv*12).to_vector3_array()
			arrays[Mesh.ARRAY_TEX_UV] = file.get_buffer(nv*8).to_vector2_array()
			arrays[Mesh.ARRAY_COLOR] = file.get_buffer(nv*16).to_color_array()
			arrays[Mesh.ARRAY_INDEX] = file.get_buffer(ni*4).to_int32_array()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			mesh.surface_set_material(j,_surface(surface,baked))
			surfaces += 1
		if baked:
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mesh.regen_normal_maps()
	if file.get_position()!=file.get_length():
		scene.free()
		return ERR_FILE_CORRUPT
	var archive := PackedScene.new()
	var error := archive.pack(scene)
	scene.free()
	if error!=OK: return error
	var path := "res://garage/fittings/"+key+".scn"
	error = ResourceSaver.save(archive,path,ResourceSaver.FLAG_COMPRESS)
	print(key," ",pieces," pieces ",surfaces," surfaces ",FileAccess.get_file_as_bytes(path).size()," bytes")
	return error
