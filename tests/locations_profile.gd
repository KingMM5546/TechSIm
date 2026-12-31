extends "res://tests/locations_walk.gd"
## CPU estimate for triage only. Actual submissions are recorded in the
## captured suite. Keep this independent of the GL implementation.
var costs:={}
var inventory:={}
var draw:={}
var triangles:={}
var rows:={}

func complexity(mesh:Mesh)->int:
	if costs.has(mesh):return costs[mesh]
	var n:=0
	for k in mesh.get_surface_count():
		var stream:Array=mesh.surface_get_arrays(k)
		if stream[Mesh.ARRAY_INDEX]:n+=stream[Mesh.ARRAY_INDEX].size()/3
		else:n+=stream[Mesh.ARRAY_VERTEX].size()/3
	costs[mesh]=n
	return n

func make_list():
	inventory.clear()
	for node in room.find_children("*","MeshInstance3D",true,false):
		if not node.mesh:continue
		var top:Node=node
		var key:="Other"
		while top:
			if top.get_parent()==room.locations.current:
				key=str(top.name)
				break
			if top==room._street.block:
				key="Street houses"
				break
			if top==room.locations.frontage:
				key="Street trees"
				break
			if top==room._clients:
				key="Customers"
				break
			if top==room:
				key="Home props"
				break
			top=top.get_parent()
		inventory[node]=[key,complexity(node.mesh),node.mesh.get_surface_count()]

func rank(x:String,y:String)->bool:
	return triangles[x]>triangles[y]

func camera(label:String,eye:Vector3,target:Vector3):
	await aim(eye+route.offset,target+route.offset)
	room.locations.portal.update(room)
	var frustum:=room.camera.get_frustum()
	draw.clear()
	triangles.clear()
	rows.clear()
	var total_mesh:=0
	var total_draw:=0
	var total_faces:=0
	for node:MeshInstance3D in inventory:
		if not is_instance_valid(node) or not node.is_visible_in_tree() or not node.layers:continue
		var b:=node.global_transform*node.get_aabb()
		var clip:=false
		for plane:Plane in frustum:
			if plane.distance_to(b.get_support(-plane.normal))>.0:
				clip=true
				break
		if clip:continue
		var info:Array=inventory[node]
		var key:String=info[0]
		total_faces+=info[1]
		total_draw+=info[2]
		total_mesh+=1
		draw[key]=draw.get(key,0)+info[2]
		triangles[key]=triangles.get(key,0)+info[1]
		rows[key]=rows.get(key,0)+1
	print("Frame ",label," estimated ",total_draw," draws ",total_faces," triangles ",total_mesh," meshes. Street ",room.locations.portal.kept,"/",room._street.block._parts.size())
	var keys:=draw.keys()
	keys.sort_custom(rank)
	for k in mini(keys.size(),17):
		var key:String=keys[k]
		print("%6d tris %4d calls %4d meshes  "%[triangles[key],draw[key],rows[key]],key)

func run():
	if not OS.has_feature("editor") or "--fixture" not in args:
		quit(2)
		return
	data.queue=["Maya","Nina","Eli"]
	data.kinds={"Maya":"pad","Nina":"tv","Eli":"keyboard"}
	data.tickets={"Ren":1,"Jo":2,"Sam":4}
	data.jobs=[{"name":"Ren","id":1,"serial":38,"kind":"laptop"},{"name":"Jo","id":2,"serial":39,"kind":"console"},{"name":"Sam","id":4,"serial":40,"kind":"pc"}]
	data.bays=["#38 READY","#39 JO","","#40 SAM",""]
	data.career={"site":0,"deeds":2,"optics":4,"auto":true,"cycles":219,"load":.228,"machines":5,"today":2,"lot":{"id":"pad","tier":0}}
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	room.sync(data)
	await frames(3)
	for site in [1,2]:
		var start:=Time.get_ticks_usec()
		await visit(site)
		print("Cold visit to ",site," in ",.001*(Time.get_ticks_usec()-start)," ms.")
		make_list()
		if site==1:
			await camera("Shop",Vector3(-2.916,1.635,2.434),Vector3(.07,1.498,-3.866))
			await camera("Outside",Vector3(-.219,1.631,.136),Vector3(-5.467,1.61,-.264))
		else:
			await camera("Works",Vector3(-2.925,1.63,1.864),Vector3(7.744,1.565,.12))
			await camera("Loft",Vector3(13.826,4.844,5.175),Vector3(2.883,1.797,1.101))
			await camera("Arm",Vector3(6.457,1.633,.644),Vector3(5.746,1.519,-1.048))
			await camera("Offices",Vector3(7.314,4.84,5.044),Vector3(7.073,4.615,6.772))
	room.queue_free()
	await frames(5)
	print("PASS" if not errors else "FAIL"," profile ",checks," checks ",errors," errors")
	quit(int(errors>0))

