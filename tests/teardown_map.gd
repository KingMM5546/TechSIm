extends SceneTree
## Offline helper used with teardown_map.py. Capture the importer’s triangle
## order so the original GLB data and materials can be used without edits.
func _initialize():
	if "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	for kind in ["console","pc","tv"]:
		var item:Node=load("res://assets/device/"+kind+"_inside.glb").instantiate()
		for name_id in (["Inside","Fan"] if kind=="console" else ["Inside"]):
			var mesh:Mesh=item.find_child(name_id,true,false).mesh
			var file:=FileAccess.open("res://build/three/"+kind+"_"+name_id+".bin",FileAccess.WRITE)
			file.store_32(mesh.get_surface_count())
			for i in mesh.get_surface_count():
				var a:=mesh.surface_get_arrays(i)
				var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
				var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
				var source:=vertices.to_byte_array()
				file.store_32(source.size())
				file.store_buffer(source)
				file.store_32(indices.size()*4)
				file.store_buffer(indices.to_byte_array())
			print(kind," ",name_id," surfaces ",mesh.get_surface_count())
			file.close()
		item.free()
	quit()
