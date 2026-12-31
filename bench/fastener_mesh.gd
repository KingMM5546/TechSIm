extends RefCounted
## Preserve the imported driver recess and clamping flange. Vary only the
## shaft length and helix pitch on cached copies of the approved ARC screw.
const Fit=preload("res://bench/fasteners.gd")
const LENGTH={"S":.48,"M":.68,"L":.94}
const PITCH={"F":.068,"C":.118}
static var variants:Dictionary={}

static func for_socket(source:Mesh,r:Dictionary,hole:int)->Mesh:
	var id:=Fit.code(r,hole)
	if not id: return source
	if variants.has(id): return variants[id]
	var helix_a:float=LENGTH[id[0]]/PITCH[id[1]]
	var length_scale:float=LENGTH[id[0]]/.9365
	var variant_mesh:=ArrayMesh.new()
	for i in source.get_surface_count():
		var arrays:=source.surface_get_arrays(i)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var tangent:PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT]
		for n in vertices.size():
			var p:=vertices[n]
			if p.y>=-.1305: continue
			var depth:float=-p.y-.13
			p.y=-.13-depth*length_scale
			if i==2:
				var angle:float=(helix_a-10.78)*TAU*depth/.9365
				p=p.rotated(Vector3.UP,-angle)
				normals[n]=normals[n].rotated(Vector3.UP,-angle)
				if not tangent.is_empty():
					var base:=n*4
					var dir:=Vector3(tangent[base],tangent[base+1],tangent[base+2]).rotated(Vector3.UP,-angle)
					for k in 3: tangent[base+k]=dir[k]
			vertices[n]=p
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normals
		if not tangent.is_empty(): arrays[Mesh.ARRAY_TANGENT]=tangent
		variant_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		variant_mesh.surface_set_material(i,source.surface_get_material(i))
	variants[id]=variant_mesh
	return variant_mesh

static func part(builder,parent:Node3D,i:int,point:=Vector3.ZERO)->MeshInstance3D:
	var mesh:MeshInstance3D=builder.part(parent,"Fastener",point)
	mesh.mesh=for_socket(builder.library["Fastener"],builder.r,i)
	return mesh
