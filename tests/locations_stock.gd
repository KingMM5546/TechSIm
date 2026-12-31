extends SceneTree
## Authoring check for the local cabinet and machine stock. Every texture
## dependency must resolve in the actual Godot importer before use.
const Stock=preload("res://locations/stock.gd")
var cut:=Stock.new()
var count:=0
var errors:=0
var checked:=0

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func verify(value:bool,detail:String):
	checked+=1
	if not value:
		errors+=1
		if errors<8:printerr("FAIL ",detail)

func proof():
	for i in Stock.STOCK.size():
		cut.box(i*.124,.3,.412,.096,.246,.201,"ebddcb",i,.0025)
		cut.post(i*.124,.49,.41,.042,.051,"b39354",i,16)
		cut.ring(i*.124,.635,.41,.049,.006,.031,"7c645c",i,24)
	cut.hose([Vector3.ZERO,Vector3(.31,.25,.1),Vector3(.9,.2,.31)],.003,"343b3c")
	cut.beam(Vector3(-.003,.11,.56),Vector3(.204,.415,.423),.03,.02,"455756",cut.METAL,.001)

func run():
	var sample:=cut.install(root_view(),"Stock inspection",proof)
	verify(sample.mesh.get_surface_count()==Stock.STOCK.size(),"surfaces")
	for i in sample.mesh.get_surface_count():
		var m:=sample.mesh.surface_get_material(i)
		verify(m!=null,str("surface ",i))
		if m is StandardMaterial3D:
			if m.normal_enabled:verify(m.normal_texture and m.albedo_texture,"PBR")
		var a:=sample.mesh.surface_get_arrays(i)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var t:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		for j in range(0,t.size(),3):
			var x:=v[t[j]]
			var y:=v[t[j+1]]
			var z:=v[t[j+2]]
			var geometric:=(z-x).cross(y-x).normalized()
			var measure:=geometric.dot(n[t[j]])
			verify(geometric.is_finite() and measure>.45,str("winding ",i," ",j," dot ",measure))
			count+=1
	await process_frame
	print("PASS" if not errors else "FAIL"," stock ",count," triangles ",checked," checks ",errors," errors")
	quit(int(errors>0))

func root_view()->Node3D:
	var studio:=Node3D.new()
	root.add_child(studio)
	return studio
