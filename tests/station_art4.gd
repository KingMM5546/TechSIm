extends "res://tests/home3_view.gd"
## In-room inspection of the precision bench and the twin service station.
## Uses the same preloaded assets, motion controller and camera as play.
var folder:=""
var fit
var shots:=0

func check(ok:bool,what:String):
	checks+=1
	if ok:return
	if errors<18:printerr("FAIL ",what)
	errors+=1

func photo(label:String,at:Vector3,target:Vector3):
	if not capture:return
	await aim(at,target)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(folder+label+".jpg",.98)==OK,"save "+label)
	print("Cell ",label," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws")
	shots+=1

func inspect_bounds(node:MeshInstance3D):
	print("Volume ",node.name," ",node.get_aabb())
	for i in node.mesh.get_surface_count():
		var mat:Material=node.mesh.surface_get_material(i)
		var points:PackedVector3Array=node.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var box:=AABB(points[0],Vector3.ZERO)
		for p in points:box=box.expand(p)
		print(" ",mat.resource_name," ",box)

func check_mesh(node:MeshInstance3D):
	var mesh:=node.mesh
	check(mesh.get_surface_count()>0,"empty "+str(node.name))
	for i in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(i)
		check(mesh.surface_get_material(i)!=null,str(node.name," missing finish"))
		var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var tri:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		check(n.size()==p.size() and p.size()>2 and tri.size()%3==0,"mesh "+str(node.name))
		for j in range(0,p.size(),7):
			check(p[j].is_finite() and absf(n[j].length_squared()-1.)<.005,"normal "+str(node.name))

func check_nest(tier:int):
	const Catalog=preload("res://shop/catalog.gd")
	var kit=fit.parts.Detail
	room.set_motion(false)
	var serial:=17
	for kind in Catalog.MODEL:
		var mode:="REPAIR" if tier==3 else "OPEN"
		state(tier,mode,kind,serial)
		check(kit.selected==kind and is_instance_valid(kit.tool),"right insert "+kind)
		var adapter:MeshInstance3D=kit.tool
		var box:AABB=adapter.get_aabb()
		check_mesh(adapter)
		check(box.position.y>=2.94 and box.end.y<=6.38,"height "+kind)
		check(maxf(-box.position.x,box.end.x)<=kit.opening+.001,"clamp contact "+kind)
		check(maxf(-box.position.z,box.end.z)<15.52,"insert depth "+kind)
		check(kit.telltales.POWER.visible and kit.telltales.RUN.visible and kit.telltales[mode].visible,"live "+kind)
		var q:Transform3D=fit.parts.Pallet.global_transform
		var grip:Transform3D=fit.booths[1].Gripper.global_transform
		fit.advance(.51)
		check(fit.parts.Pallet.global_transform.is_equal_approx(q) and fit.booths[1].Gripper.global_transform.is_equal_approx(grip),"reduced motion "+kind)
		state(tier,"PAUSED",kind,serial)
		check(kit.tool==adapter and kit.telltales.HOLD.visible and not kit.telltales.RUN.visible,"hold "+kind)
		state(tier,"SEAT",kind,serial)
		check(kit.tool==adapter and kit.telltales.SEAT.visible and not kit.telltales.HOLD.visible,"seat "+kind)
		serial+=1
	data.jobs=[]
	fit.sync(data)
	check(kit.selected=="" and not kit.tool,"no stale insert after missing serial")
	state(tier,"STANDBY","pad")
	check(kit.selected=="" and not kit.tool,"idle carriage")
	room.set_motion(true)

func check_sweep(tier:int):
	var kit=fit.parts.Detail
	var min_clear:=100.
	var max_x:=0.
	var max_y:=-1.
	var min_y:=10.
	var min_z:=10.
	var max_z:=-10.
	var entries:=[]
	var plate_hits:=0
	if tier==3:
		# Test the original links and the fitted caps in the local frame of
		# each raised instrument panel. Broad-phase overlap is only a hint.
		for arm in fit.booths:
			var x:float=arm.side*1.023
			var box:=AABB(Vector3(x-.216,1.762,-.136),Vector3(.432,.44,.038))
			for link in [arm.Upper,arm.Lower,arm.Gripper]:
				for item in [link]+link.find_children("*","MeshInstance3D",true,false):
					var pts:=PackedVector3Array()
					for i in item.mesh.get_surface_count():
						pts.append_array(item.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
					entries.append([item,box,pts])
	state(tier,"REPAIR" if tier==3 else "SEAT","tv")
	var inv:Transform3D=fit.parts.Base.global_transform.affine_inverse()
	var can:Dictionary=room.living.props.things.can
	var center:Vector3=inv*can.body.global_position
	var can_radius:float=can.collider.shape.radius
	var can_half_height:float=can.collider.shape.height*.5
	var can_clearance:=10.
	var matrix:=792 if "--deep" in OS.get_cmdline_user_args() else 0
	for frame in 480+matrix:
		if frame==164:state(tier,"PAUSED","tv")
		if frame==221:state(tier,"OPEN","tv")
		if frame==417:state(tier,"STANDBY","tv")
		if frame<480:fit.advance(1./60.)
		else:
			# A complete cycle at 11 amounts of arm extension, including
			# interrupted passes which a normal opening would not sample.
			if frame==480:state(tier,"SEAT","phone")
			fit.seconds=TAU*((frame-480)%72)/(1.83*72.)
			fit.power=floori((frame-480)/72.)*.1
			fit.advance(0.)
		var top:float=fit.parts.Pallet.position.y+.0645
		check(kit.opening>=kit.jaw_target-.001 and kit.opening<=28.17,"carriage stroke")
		for jaw in kit.jaws:
			var box:AABB=jaw.transform*jaw.get_aabb()
			check(maxf(-box.position.x,box.end.x)<.33 and box.end.y<=.0645,"jaw travel")
		if tier==2:
			min_clear=minf(min_clear,fit.parts.Bridge.position.y-.295-top)
			check(not fit.scan.visible or fit.active,"active scan only")
			continue
		for arm in fit.booths:
			min_clear=minf(min_clear,arm.base.position.y+arm.Gripper.position.y-.249-top)
			var elbow:Vector3=arm.Upper.transform*Vector3(0.,.65,0.)
			var wrist:Vector3=arm.Lower.transform*Vector3(0.,.644,0.)
			check(elbow.distance_to(arm.Lower.position)<.001 and wrist.distance_to(arm.Gripper.position)<.001,"articulation")
		for entry in entries:
			var item:MeshInstance3D=entry[0]
			var t:Transform3D=inv*item.global_transform
			var box:AABB=entry[1]
			if (t*item.get_aabb()).intersects(box):
				for p:Vector3 in entry[2]:
					if box.has_point(t*p):
						plate_hits+=1
						if plate_hits==1:print("Panel contact ",item.name," ",t*p)
						break
		for i in kit.loom.instance_count:
			var tr:Transform3D=kit.loom.get_instance_transform(i)
			check(tr.is_finite() and tr.basis.determinant()>.00000001,"continuous loom")
			for v in [-.5,0.,.5]:
				var p:Vector3=tr.origin+v*tr.basis.y
				var gap:=Vector2(maxf(0.,absf(p.y-center.y)-can_half_height),maxf(0.,Vector2(p.x-center.x,p.z-center.z).length()-can_radius))
				can_clearance=minf(can_clearance,gap.length()-tr.basis.x.length())
				min_y=minf(p.y,min_y)
				max_y=maxf(p.y,max_y)
				max_x=maxf(absf(p.x),max_x)
				min_z=minf(p.z,min_z)
				max_z=maxf(p.z,max_z)
	check(min_clear>.015,"guarded bit clearance")
	if tier==3:
		check(min_y>1.177 and max_y<2.33 and max_x<1.46,"loom clears header and carriage")
		check(min_z>-.08 and max_z<.313,"loom clears screen and rail")
		check(can_clearance>.008,str("harness to spawned can ",can_clearance))
		print("Loom to can clearance ",can_clearance," m")
		check(plate_hits==0,"arm and pilot interference "+str(plate_hits))
		print("Loom reach ",max_x," height ",min_y," to ",max_y," depth ",min_z," to ",max_z)
	print("Clearance tier ",tier," ",min_clear," m")

func state(tier:int,mode:String,kind:String,serial:=26):
	s.tier=tier
	data.machine_label=mode+"   #%03d"%serial if mode!="STANDBY" else mode
	data.machine_percent=0. if mode=="STANDBY" else 43.
	data.jobs=[{"serial":serial,"kind":kind,"id":1,"name":"Ren"}]
	data.automation=mode not in ["STANDBY","PAUSED"]
	room.sync(data)

func run():
	var args:=OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or not "--fixture" in args or (capture and DisplayServer.get_name()=="headless"):
		quit(2)
		return
	var revision:="CellStudio"
	for arg in args:
		if arg.begins_with("--revision="):revision=arg.trim_prefix("--revision=")
	if not revision.is_valid_identifier():
		quit(2)
		return
	folder="res://build/four/art/"+revision+"/"
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	room.sync(data)
	await frames(6)
	room.set_process(false)
	fit=room.fit
	room.set_motion(true)
	if "--inspect" in args:
		for piece in ["Base","Pallet","Bridge","Reader","Port","Upper","Lower","Gripper"]:
			inspect_bounds(fit.parts[piece])
	for tier in [2,3]:
		var name3:="Twin" if tier==3 else "Precision"
		state(tier,"STANDBY","pad")
		if "--validate" in args:
			check_nest(tier)
			check_sweep(tier)
			for mesh in fit.parts.Base.find_children("station_*","MeshInstance3D",true,false):check_mesh(mesh)
			state(tier,"STANDBY","pad")
			fit.seconds=.0
		fit.advance(.74)
		await photo(name3+"-standby",Vector3(-1.64,1.632,2.032),Vector3(-1.64,1.528,4.04))
		await photo(name3+"-detail",Vector3(-1.438,1.632,2.921),Vector3(-1.641,1.631,4.04))
		state(tier,"REPAIR" if tier==3 else "OPEN","pad")
		fit.advance(1.19)
		await photo(name3+"-active",Vector3(-1.64,1.632,2.528),Vector3(-1.64,1.531,4.04))
		if capture:
			check(room.station()=="upgrades",name3+" station reachable")
			for p in [fit.parts.Pallet.global_position,fit.service_screen.global_position]:
				check(room.camera.is_position_in_frustum(p),name3+" target in view")
		await photo(name3+"-clamps",Vector3(-1.758,1.632,3.08),Vector3(-1.704,1.137,4.04))
		await photo(name3+"-right",Vector3(-2.699,1.632,2.909),Vector3(-2.329,1.45,4.04))
		await photo(name3+"-left",Vector3(-.473,1.632,2.891),Vector3(-.917,1.613,4.04))
		room.set_motion(false)
		state(tier,"PAUSED","pad")
		await photo(name3+"-paused",Vector3(-1.156,1.632,1.574),Vector3(-1.656,1.385,4.04))
		room.set_motion(true)
		if tier==3:
			await photo("Room",Vector3(-.329,1.632,-2.367),Vector3(.013,1.485,4.082))
			if "--variants" in args:
				for item in ["mouse","pc","laptop","phone","gpu","handheld"]:
					state(tier,"SEAT",item,117)
					fit.advance(.589)
					await photo("Jig-"+item,Vector3(-1.64,1.632,3.102),Vector3(-1.64,1.167,4.014))
	room.queue_free()
	await frames(4)
	print("PASS" if not errors else "FAIL"," station ",checks," checks ",shots," images ",errors," errors")
	quit(int(errors>0))
