## Face, clothing and accessories stay tied to a name between visits. Each
## variant keeps the weight painting and facial animation of an approved rig.
extends RefCounted

const Pieces = preload("res://garage/pieces.gd")
const WARDROBE := preload("res://garage/fittings/Wardrobe.scn")
const StreetLOD := preload("res://garage/people/street_lod.gd")
const FABRIC := preload("res://garage/people/fabric.gdshader")
const REGULARS := ["Maya","Eli","Jo","Sam","Nina"]
const FACES := {
	"Maya":"Maya", "Eli":"Eli", "Jo":"Jo", "Sam":"Sam", "Nina":"Nina",
	"Tess":"Nina", "Noah":"Sam", "June":"Maya", "Diego":"Eli", "Mei":"Jo",
	"Lena":"Jo", "Arlo":"Eli", "Eva":"Maya", "Malik":"Sam", "Ren":"Nina",
	"Rosa":"Nina", "Kit":"Eli", "Sky":"Jo", "Fern":"Maya", "Pat":"Sam",
	"Mo":"Eli", "Frida":"Nina"
}
const LOOKS := {
	"Tess":["b9495c","243f63","a12f38",0.,["Beret","Hoops"]],
	"Noah":["2b556d","60503f","20333e",0.,["Sun"]],
	"June":["e0a34c","34473f","864e2c",0.,["Brass","Flower"]],
	"Diego":["9f4936","274b61","945439",0.,["Audio"]],
	"Mei":["295f54","633f37","443344",0.,["Brass","Flower"]],
	"Lena":["b64a46","24384b","e8cc6b",0.,["Hoops","Audio"]],
	"Arlo":["3a6661","603628","c64f29",0.,["Knit"]],
	"Eva":["645491","48598c","483245",0.,["Sun","Hoops"]],
	"Malik":["c98a38","2f433b","596f4d",0.,["Brass","Teal"]],
	"Ren":["4898a4","302e4d","58627e",0.,["Straw"]],
	"Rosa":["95404c","314b51","613925",.84,["Flower","Hoops","Rose"]],
	"Kit":["276052","c28c55","397367",0.,["Team"]],
	"Sky":["7562a6","334530","436052",0.,["Audio"]],
	"Fern":["649568","4b492a","dbc161",0.,["Brass"]],
	"Pat":["76434e","396259","453a43",0.,["Sun"]],
	"Mo":["947140","375570","343243",0.,["Knit"]],
	"Frida":["5780a9","663331","b1793c",0.,["Beret"]]
}
# Bind-space collar line, sleeve cut, cap or hair line, base fabric luminance.
const CUT := {
	"Maya":[1.339,.363,1.547,.279,.173,.354],
	"Eli":[1.487,.517,1.697,.228,.419,.426],
	"Jo":[1.251,.297,1.483,.513,.219,.382],
	"Sam":[1.475,.485,1.686,.309,.16,.422],
	"Nina":[1.416,.521,1.541,.594,.558,.359]
}
static var _meshes := {}
static var _materials := {}


static func face(who: String) -> String:
	return FACES.get(who,REGULARS[who.hash()%REGULARS.size()])


static func _fit(source: Mesh, base: String) -> ArrayMesh:
	if _meshes.has(base): return _meshes[base]
	var result := ArrayMesh.new()
	var shape: Array = CUT[base]
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors := PackedColorArray()
		colors.resize(vertices.size())
		for j in vertices.size():
			var p := vertices[j]
			var x := absf(p.x)
			var sleeve := smoothstep(shape[1]+.013,shape[1]-.027,x)
			var neck := smoothstep(shape[0]+.061,shape[0]-.034,p.y)
			if x>.084 and p.y<shape[0]+.092:
				neck = 1.
			var garment := sleeve*neck*smoothstep(.743,.863,p.y)
			var legs := smoothstep(.081,.183,p.y)*smoothstep(.854,.748,p.y)
			var hair := smoothstep(shape[2]-.03,shape[2]+.011,p.y)
			if p.z<.025 and p.y>1.37:
				hair = maxf(hair,smoothstep(1.39,1.527,p.y))
			var hat := hair if base in ["Sam","Maya"] else 0.
			colors[j] = Color(garment,legs,hat,hair)
		arrays[Mesh.ARRAY_COLOR] = colors
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_meshes[base] = result
	return result


static func _fabric(source: StandardMaterial3D, who: String, base: String) -> ShaderMaterial:
	if _materials.has(who): return _materials[who]
	var outfit: Array = LOOKS[who]
	var cut: Array = CUT[base]
	var mat := ShaderMaterial.new()
	mat.shader = FABRIC
	mat.set_shader_parameter("base",source.albedo_texture)
	mat.set_shader_parameter("surface",source.roughness_texture)
	mat.set_shader_parameter("fabric_normal",source.normal_texture)
	mat.set_shader_parameter("coat",Color(outfit[0]))
	mat.set_shader_parameter("trouser",Color(outfit[1]))
	mat.set_shader_parameter("cap",Color(outfit[2]))
	mat.set_shader_parameter("silver",outfit[3])
	mat.set_shader_parameter("garment_value",cut[3])
	mat.set_shader_parameter("trouser_value",cut[4])
	mat.set_shader_parameter("cap_value",cut[5])
	mat.set_shader_parameter("style",REGULARS.find(base))
	_materials[who] = mat
	return mat


static func _details(rig: Skeleton3D, who: String) -> void:
	var face_mount := BoneAttachment3D.new()
	rig.add_child(face_mount)
	face_mount.bone_name = &"Head"
	var chin := rig.get_bone_global_rest(rig.find_bone("Head")).origin
	var eye := rig.get_bone_global_rest(rig.find_bone("Lids")).origin - chin
	for key in LOOKS[who][4]:
		var mount := face_mount
		if key in ["Rose","Teal"]:
			mount = BoneAttachment3D.new()
			rig.add_child(mount)
			mount.bone_name = &"Neck"
		var prop := Pieces.attach(mount,key,eye,WARDROBE)
		match key:
			"Hoops":
				prop.position += Vector3(0.,.001,-.008)
				prop.scale = Vector3(.751,.784,.946)
			"Brass","Sun":
				prop.position += Vector3(0.,.001,.027)
				if face(who)=="Jo":
					prop.scale = Vector3(.786,.813,.885)
					prop.position.z -= .007
				if face(who)=="Sam":
					prop.scale = Vector3(.989,.951,1.087)
					prop.position.z += .018
			"Team":
				prop.position += Vector3(0.,.081,-.087)
				prop.rotation.x = -.053
				prop.scale = Vector3(.828,.785,.939)
			"Audio":
				prop.position.z -= .048 if face(who)=="Eli" else .023
				prop.scale = Vector3(.821 if face(who)=="Eli" else .69,.926,.91)
			"Knit":
				prop.position += Vector3(0.,.079,-.087)
				prop.rotation.z = -.074
				prop.scale = Vector3(.842,.597,.934)
			"Beret":
				prop.position += Vector3(0.,.046,-.073)
				prop.rotation.z = -.143
				prop.scale = Vector3(.694,.782,.845)
			"Straw":
				prop.position += Vector3(0.,.076,-.081)
				prop.rotation.z = .066
				prop.scale = Vector3(.767,.748,.801)
			"Flower":
				prop.position += Vector3(-.091,.068,-.026)
				prop.rotation.y = -.416
			"Rose","Teal":
				prop.position = Vector3(0.,-.019,.013)
				prop.scale = Vector3(.763,.492,.846)
				if face(who)=="Sam": prop.scale = Vector3(1.061,.715,1.189)


static func actor(who: String) -> Node3D:
	var base := face(who)
	var source: PackedScene = load("res://assets/people/"+base.to_lower()+".glb")
	var body := source.instantiate() as Node3D
	if not LOOKS.has(who):
		return body
	var part := body.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var mat := part.mesh.surface_get_material(0) as StandardMaterial3D
	var dressed := _fit(part.mesh,base)
	part.mesh = StreetLOD.choose(who,part.mesh as ArrayMesh,dressed)
	part.material_override = _fabric(mat,who,base)
	var rig := body.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	_details(rig,who)
	return body
