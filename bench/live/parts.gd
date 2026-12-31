extends RefCounted
## Bake independent sub-mesh resources only once for each manufactured control.
## Inputs remain read-only. No material, mesh or node from the bench is edited.
static var _library:Dictionary={}

static func split(source:MeshInstance3D,parent:Node3D,selector:Callable,key:String)->Dictionary:
	var asset:Mesh=source.mesh
	if not key in _library:
		var models:={}
		for s in asset.get_surface_count():
			_partition(models,asset,s,selector)
		_library[key]=models
	var result:={}
	for id in _library[key]:
		var node:=MeshInstance3D.new()
		node.name="Fixture"+str(id)
		node.mesh=_library[key][id]
		node.layers=source.layers
		node.material_override=source.material_override
		parent.add_child(node)
		result[id]=node
	source.visible=false
	return result

static func _partition(out:Dictionary,asset:Mesh,s:int,selector:Callable):
	var data:Array=asset.surface_get_arrays(s)
	var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX] if data[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	var partitions:={}
	var count:=indices.size() if indices else verts.size()
	for j in range(0,count,3):
		var a:=indices[j] if indices else j
		var b:=indices[j+1] if indices else j+1
		var c:=indices[j+2] if indices else j+2
		var id:String=selector.call((verts[a]+verts[b]+verts[c])/3.)
		if not id in partitions:partitions[id]=PackedInt32Array()
		partitions[id].append(a)
		partitions[id].append(b)
		partitions[id].append(c)
	for id in partitions:
		var packed:=_reindex(data,partitions[id])
		if not id in out:out[id]=ArrayMesh.new()
		var mesh:ArrayMesh=out[id]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,packed)
		mesh.surface_set_material(mesh.get_surface_count()-1,asset.surface_get_material(s))

static func _reindex(src:Array,faces:PackedInt32Array)->Array:
	var dst:=[]
	dst.resize(Mesh.ARRAY_MAX)
	var lookup:={}
	var unique:=PackedInt32Array()
	for i in faces.size():
		var index:=faces[i]
		if not index in lookup:
			lookup[index]=unique.size()
			unique.append(index)
		faces[i]=lookup[index]
	dst[Mesh.ARRAY_INDEX]=faces
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_TANGENT]:
		if src[channel]==null:continue
		var columns:=4 if channel==Mesh.ARRAY_TANGENT else 1
		var values=src[channel].slice(0,0)
		values.resize(unique.size()*columns)
		for j in unique.size():
			if columns==1:values[j]=src[channel][unique[j]]
			else:
				for k in 4:values[4*j+k]=src[channel][4*unique[j]+k]
		dst[channel]=values
	return dst
