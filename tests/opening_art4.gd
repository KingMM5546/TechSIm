extends "res://tests/build2.gd"
## Match the intact first-person take to the skip and reduced-motion paths.
## The fixture runs in the isolated editor profile, at 30 simulated fps.
var beats:Array[String]=[]

func _surface(mesh:Mesh,id:String) -> Array:
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i).resource_name==id:return mesh.surface_get_arrays(i)
	return []

# Test both edge directions in millimetres. Rejecting by the arm's bounds
# first keeps the test independent of a particular vertex order or renderer.
func _triangles(surface:Array) -> Array:
	var tris:=[]
	var p:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var faces:PackedInt32Array=surface[Mesh.ARRAY_INDEX]
	var area:=AABB(Vector3(4370,250,-550),Vector3(725,850,880))
	for i in range(0,faces.size(),3):
		var a:=p[faces[i]]*1000.
		var b:=p[faces[i+1]]*1000.
		var c:=p[faces[i+2]]*1000.
		var box:=AABB(a,Vector3.ZERO).expand(b).expand(c).grow(.001)
		if area.intersects(box):tris.append([a,b,c,box])
	return tris

func _pierced(t:Array,s:Array) -> bool:
	for i in 3:
		if Geometry3D.segment_intersects_triangle(t[i],t[(i+1)%3],s[0],s[1],s[2])!=null:return true
	return false

func _holes(mesh:Mesh,seat:Array) -> int:
	var holes:=0
	for tri in _triangles(_surface(mesh,"Throw")):
		var box:AABB=tri[3]
		for cushion in seat:
			if box.intersects(cushion[3]) and (_pierced(tri,cushion) or _pierced(cushion,tri)):
				holes+=1
				break
	return holes

func _valid(surface:Array) -> bool:
	if surface.is_empty():return false
	var v:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=surface[Mesh.ARRAY_NORMAL]
	if v.size()!=n.size():return false
	for i in v.size():
		if not v[i].is_finite() or not n[i].is_finite() or absf(n[i].length()-1.)>.001:return false
	for i in surface[Mesh.ARRAY_INDEX]:
		if i<0 or i>=v.size():return false
	return true

func _fit(room) -> void:
	var original=preload("res://garage/fittings/lounge.glb").instantiate()
	var source:Mesh=original.get_node("Reading corner").mesh
	var actual:Mesh=room.lounge._model.get_node("Reading corner").mesh
	var seat:=_triangles(_surface(actual,"Corduroy"))
	var prior:=_holes(source,seat)
	var after:=_holes(actual,seat)
	expect(prior>100 and not after,"piercing control and intact throw")
	expect(_valid(_surface(actual,"Throw")),"drape normals and indices")
	print("Armrest penetrations in throw triangles ",prior," -> ",after)
	var pieces=preload("res://garage/pieces.gd")
	var bare:Mesh=pieces.attach(original,"Before",Vector3.ZERO,room.fit.KIT).mesh
	var wall:Mesh=room.fit.parts.Before.mesh
	expect(wall!=bare and wall.get_surface_count()==bare.get_surface_count()+1,"wear local to Before instance")
	expect(_valid(_surface(wall,"Worn plaster")),"plaster normals and indices")
	var removed:int=_surface(bare,"matte")[Mesh.ARRAY_INDEX].size()-_surface(wall,"matte")[Mesh.ARRAY_INDEX].size()
	expect(removed==7*1518,"seven patches replaced")
	for i in bare.get_surface_count():
		if bare.surface_get_material(i).resource_name=="matte":continue
		expect(bare.surface_get_arrays(i)[Mesh.ARRAY_INDEX]==wall.surface_get_arrays(i)[Mesh.ARRAY_INDEX],"preserve adjacent surfaces")
	var stock:Mesh=pieces.attach(original,"Hand").mesh
	var hand:Mesh=room._morning._hand.mesh
	var a:=_surface(stock,"skin")
	var b:=_surface(hand,"skin")
	expect(hand!=stock and _valid(b),"local hand skin and indices")
	var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var q:PackedVector3Array=b[Mesh.ARRAY_VERTEX]
	expect(p.slice(0,1214)==q.slice(0,1214) and p.slice(1892)==q.slice(1892),"wrist, palm, four grips preserved")
	expect(p.slice(1772,1892)!=q.slice(1772,1892),"thumbnail conforms to thumb")
	original.free()

func still(id:String):
	if capture:
		await RenderingServer.frame_post_draw
		expect(root.get_texture().get_image().save_png(folder+id+".png")==OK,"saved "+id)
	print("OPENING ",id," t=",snappedf(game.garage._morning._time,.001)," ",game.mode)

func run():
	var revision:="Review"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--revision="):revision=arg.trim_prefix("--revision=")
	if not revision.is_valid_identifier():
		quit(2)
		return
	folder="res://build/four/opening/"+revision+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	expect(game.shop.save_path==SAVE and game.mode=="title","private save")
	if errors:return
	var room=game.garage
	room.morning_beat.connect(func(id):beats.append(id))
	await button("Start Engineering")
	expect(game.mode=="intro","start through Play")
	if errors:return
	_fit(room)
	if errors:return
	var morning=room._morning
	var samples:={"01-hello":.17,"02-lift":1.23,"03-sip":1.94,"04-swing":3.099,"05-tray":4.078,
		"06-down":4.438,"07-release":4.679,"08-rise":5.644}
	for name_id in samples:
		while morning.active and morning._time<samples[name_id]:await process_frame
		expect(morning.active and morning._hand.visible==(morning._time<4.99),"hand visibility "+name_id)
		expect(morning._hand.global_transform.is_finite() and morning._sleeve.global_transform.is_finite(),"finite hand "+name_id)
		if morning._time<=4.38:expect(morning._hand.global_transform.is_equal_approx(morning._cup.global_transform),"grip "+name_id)
		await still(name_id)
	while morning.active:await process_frame
	await frames(3)
	expect(beats==["coffee","sip","set_down","stand"],"intact beat order")
	expect(game.mode=="walk" and room.station()=="door" and game.d.story,"arrival at switch")
	await still("09-switch")
	var pose:Transform3D=room.camera.global_transform
	game.morning()
	await frames(3)
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and room.camera.global_transform.is_equal_approx(pose),"Esc returns to same pose")
	expect(not morning._hand.visible and not morning._sleeve.visible,"no stray geometry on skip")
	await still("10-skip")
	var checkpoint:=beats.size()
	room.set_motion(false)
	game.morning()
	await frames(2)
	expect(game.mode=="walk" and not morning.active and beats.size()==checkpoint,"reduced motion goes directly to walk")
	expect(not morning._hand.visible and room.camera.global_transform.is_equal_approx(pose),"same landing with motion off")
	room.set_motion(true)
	room.fit._apply_tier(1)
	await frames(3)
	expect(not room.fit.parts.Before.visible and room.fit.parts.NewWall.visible,"restored tier")
	await still("11-restored")
	room.fit._apply_tier(0)
	await frames(2)
	expect(room.fit.parts.Before.visible,"original wall restored")
	await key(KEY_E)
	expect(game.d.phase=="open","switch responds")
	print("FAIL" if errors else "PASS"," opening ",count," checks ",errors," errors ",folder)
	quit(1 if errors else 0)
