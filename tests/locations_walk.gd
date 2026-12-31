extends "res://tests/home3_view.gd"
## Full customer, prop and collision path at each address. Only the private
## scene fixture is instantiated. No player, profile or save files are opened.
const Plan=preload("res://locations/plan.gd")
var route:Plan
var walks:=0
var distance:=0.
var shots:=0
var folder:=""
var args:=OS.get_cmdline_user_args()

func face(target:Vector2,pitch:=-.111):
	room.body.rotation.y=atan2(room.body.position.x-target.x,room.body.position.z-target.y)
	room.camera.rotation.x=pitch

func set_at(pos:Vector2,height:=.004):
	room.body.position=Vector3(pos.x,height,pos.y)
	room.body.velocity=Vector3.ZERO
	room.body.reset_physics_interpolation()

func shot(name:String):
	if not capture:return
	await frames(3)
	await RenderingServer.frame_post_draw
	var out:=folder+str(room.site)+"-"+name+".jpg"
	check(root.get_texture().get_image().save_jpg(out,.961)==OK,"capture "+name)
	print("Captured ",out," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," primitives")
	shots+=1

func straight(to:Vector2,cutoff:=.055)->bool:
	var stuck:=0
	for frame in 480:
		var pos:=Vector2(room.body.position.x,room.body.position.z)
		var left:=pos.distance_to(to)
		if left<=cutoff:return true
		face(to)
		await physics_frame
		room._walk(Vector2.UP*minf(1.,left/(room.SPEED*room.body.get_physics_process_delta_time())))
		var step:=pos.distance_to(Vector2(room.body.position.x,room.body.position.z))
		distance+=step
		stuck=stuck+1 if step<.001 else 0
		if stuck>8:break
	return false

func travel_to(key:String):
	var dest:Vector2=route.anchors[key].at+route.shift
	var ok:=false
	var stuck:=0
	var start:Vector3=room.body.position
	for frame in 631:
		var pos:=Vector2(room.body.position.x,room.body.position.z)
		var next:=room.waypoint(key)
		face(next)
		if next.distance_to(dest)<.01 and pos.distance_to(dest)<1.28 and room.station()==key:
			ok=true
			break
		await physics_frame
		room._walk(Vector2.UP)
		var step:=pos.distance_to(Vector2(room.body.position.x,room.body.position.z))
		distance+=step
		stuck=stuck+1 if step<.002 else 0
		if stuck>12:break
	check(ok,str("reach ",room.site," ",key," from ",start," stopped at ",room.body.position," held ",room.station()," via ",room.waypoint(key)))
	if ok:walks+=1

func visit(site:int):
	data.career.site=site
	room.sync(data)
	check(room.site==site,"site")
	await physics_frame
	await physics_frame
	check(room._clients.position.distance_to(room._street.position)<.0001,"clients positioned")
	check(room._contacts.position==Vector3.ZERO,"private home contacts")
	check(room._street._shutter.visible==(site==0),"garage track")
	check(room.location_floor().bounds.has_point(Vector2(room.body.position.x,room.body.position.z)),"arrival inside")
	if site:route=room.locations.current.plan

func counter():
	var current:=room._clients
	var name3:="Maya"
	var point:=room.visitor_point(name3)
	check(point.x>0,"visible customer "+str(point))
	var at:=room._staging.to_global(room._staging.HANDOFF)
	check(at.distance_to(route.offset+room._staging.HANDOFF)<.002,"transfer plane follows bay")
	data.tickets={name3:1}
	data.jobs=[{"name":name3,"id":1,"kind":"pad","serial":24}]
	data.tray_ids=[1]
	data.tray=1
	data.queue=[]
	room.sync(data)
	var entry:Dictionary=room._staging._devices[1]
	var model:Node3D=entry.node
	var reached:=false
	for i in 160:
		await physics_frame
		if model.visible:
			reached=true
			var pt:=model.global_position-route.offset
			check(pt.x>-5.628 and pt.x< -4.203 and pt.z> -2.983 and pt.z<-.711,"no inter-address handoff "+str(pt))
			if current._transfers.is_empty() and not entry.move:break
	check(reached,"incoming item")
	data.tray=0
	data.tray_ids=[]
	data.bays[0]="#24 MAYA"
	room.sync(data)
	check(model.get_parent()==room._bays[0].part,"assigned bay")
	check(absf((model.global_position-route.offset).z-route.shelf.y)<.184,"correct cabinet")
	data.carried=1
	data.bays[0]=""
	room.sync(data)
	check(model.get_parent()==room.carried_anchor,"in hand")
	var site:int=room.site
	for dest in ([0,2,1] if site==1 else [1,0,2]):
		await visit(dest)
		check(entry.node==model and model.get_parent()==room.carried_anchor,"one carried prop across travel")
		check(room.camera.global_position.distance_to(model.global_position)<.34,"hand pose")
	data.carried=0
	data.bays[0]="#24 READY"
	room.sync(data)
	check(model.get_parent()==room._bays[0].part,"restaged after travel")
	data.day+=1
	data.bays[0]=""
	data.jobs=[]
	data.tickets={}
	data.queue=[name3]
	room.sync(data)

func check_aim():
	for key in route.anchors:
		if not room.station_enabled(key):continue
		var anchor:Dictionary=route.anchors[key]
		var pos:Vector2=anchor.approach+route.shift
		set_at(pos)
		face(anchor.at+route.shift)
		check(room.station()==key,str("aim ",key," got ",room.station()))
		check(room.guidance(key).begins_with("Ahead"),"bearing "+key)
		check(room.location_floor().stations[key]==route.shift+anchor.at,"plan "+key)
		room.body.rotation.y+=PI
		check(room.station()!=key,"face away "+key)
		face(anchor.at+route.shift,-.144)
		await shot(key)

func loft():
	var start:=route.shift+Vector2(Plan.STEP_X-.731,Plan.STEP_Z)
	set_at(start)
	await physics_frame
	var ok:=await straight(route.shift+Vector2(Plan.STEP_END+.74,Plan.STEP_Z))
	check(ok and absf(room.body.position.y-Plan.DECK)<.05,"climb steps "+str(room.body.position))
	await shot("stairs")
	ok=await straight(route.shift+Vector2(6.11,5.246))
	check(ok and room.body.position.y>3.16,"reach loft "+str(room.body.position))
	face(route.shift+Vector2(9.417,-1.317),-.492)
	await shot("loft")
	ok=await straight(route.shift+Vector2(15.982,5.934))
	check(ok and room.body.position.y>3.16,"walk full gallery "+str(room.body.position))
	await travel_to("intake")
	check(absf(room.body.position.y)<.05,"descend to intake")

func walk_round():
	set_at(route.anchors.career.approach+route.shift)
	await physics_frame
	for key in ["door","intake","shelf","bench","phone","specialist","automation","upgrades","radio","pickup","career"]:
		await travel_to(key)
		if room.site==1 and key=="intake":await travel_to("biscuits")
		if room.site==2 and key=="specialist":
			await travel_to("lab_photo")
			await travel_to("sky_map")
	if room.site==2:await loft()

func run():
	if not OS.has_feature("editor") or "--fixture" not in args:quit(2);return
	var revision:="LocationWalk"
	for arg in args:
		if arg.begins_with("--revision="):revision=arg.trim_prefix("--revision=")
	if not revision.is_valid_identifier() or (capture and DisplayServer.get_name()=="headless"):quit(2);return
	folder="res://build/four/art/"+revision+"/"
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	data.queue=["Maya"]
	data.kinds={"Maya":"pad"}
	data.career={"site":0,"deeds":2,"optics":4,"auto":true,"cycles":12,"load":.423,"machines":5,"today":2,"lot":{"id":"pad","tier":0}}
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	room.sync(data)
	await frames(4)
	if "--survey" in args:
		for environment in [room.locations.frontage,room._street.block]:
			for geo:MeshInstance3D in environment.find_children("*","MeshInstance3D",true,false):
				var bounds:=geo.global_transform*geo.get_aabb()
				if bounds.end.x> -13.991 and absf(bounds.get_center().z)<11.:
					print("Street ",geo.name," ",bounds.position," ",bounds.end," ",geo.layers," ",geo.visible)
	set_at(Vector2(3.524,-2.461))
	face(room.STATIONS.career,.109)
	check(room.station()=="career","home route card "+room.station())
	await shot("career")
	for site in [1,2]:
		await visit(site)
		check(room.station_enabled("biscuits")==(site==1) and room.station_enabled("lab_photo")==(site==2),"address-specific keepsakes")
		await shot("entry")
		for motion in [false,true]:
			room.set_motion(motion)
			data.closed=not motion
			room.sync(data)
			room._process(2.)
			check(bool(room.locations.current.sashes[0].visible)!=motion,"operating window")
		data.rent=true
		data.delivery=true
		room.sync(data)
		check(room.station_enabled("delivery") and not room.station_enabled("rent"),"shared delivery bay")
		var house=room.locations.current
		house.advance(1.86)
		check(not house.hatches[0].visible and not house.hatches[1].visible,"open courier hatch")
		for key in ["delivery","intake","pickup","door","career"]:
			for offset in [-.348,0.,.348]:
				var token:Dictionary=route.anchors[key]
				set_at(token.approach+route.shift+token.normal.orthogonal()*offset)
				face(token.at+route.shift,-.125)
				check(room.station()==key,str("active aim ",site," ",key," got ",room.station()))
		if site==1:
			set_at(Vector2(-3.708,-1.722)+route.shift)
			face(route.anchors.biscuits.at+route.shift,-.497)
			check(room.station()=="biscuits","jar with delivery available")
		data.delivery=false
		room.sync(data)
		check(room.station_enabled("rent"),"rent returns")
		data.rent=false
		room.sync(data)
		house.advance(1.86)
		check(house.hatches[0].visible and house.hatches[1].visible,"latched courier hatch")
		data.closed=true
		room.sync(data)
		for tick in 62:
			house.advance(1./30.)
			for rail in house.sashes:
				var top:float=rail.position.y+rail.mesh.get_aabb().end.y
				check(top>.0 and top<2.436,"no overhead collision")
			check(house.sashes[2].position.y-house.sashes[0].position.y<.706,"nested service leaves")
		data.closed=false
		room.sync(data)
		house.advance(2.)
		for spot in ["career","door"]:
			var wall:Rect2=route.records["switch_wall" if spot=="door" else "route_mount"]
			var token:Dictionary=route.anchors[spot]
			var normal:Vector2=token.normal
			var near:=wall.get_center()+normal*(.281+.5*absf(wall.size.dot(normal)))
			set_at(near+route.shift)
			face(token.at+route.shift)
			check(room.station()==spot,"close range "+spot)
		await check_aim()
		if "--deep" in args:
			await walk_round()
			set_at(route.anchors.intake.approach+route.shift)
			face(route.anchors.intake.at+route.shift)
			await counter()
		await visit(0)
		check(room.station()=="career","restore garage pose")
		check(room._bays[0].part.position.distance_to(Vector3(-3.208,1.356,-4.058))<.002,"home shelf restore")
		check(room._staging.position==Vector3.ZERO,"home projection restored")
	check(room.locations.rooms.size()==2,"lazy cached interiors")
	room.queue_free()
	await frames(5)
	print("PASS" if not errors else "FAIL"," locations ",checks," checks ",walks," stations walked ",distance," m, ",shots," captures ",errors," errors")
	quit(int(errors>0))
