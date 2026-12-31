extends "res://tests/home3_view.gd"
## Matched walking-camera views of the actual counter, order rails and job props.
## The garage owns all interaction regions and the switch, ticket and bay state.
## Use --fixture with --capture for the visual pass and --controls for real input.

var folder:String

func pose(id:String,eye:Vector3,target:Vector3,station:=""):
	await aim(eye,target)
	var selected:=room.station()
	print(id," -> ",selected)
	if not station.is_empty():check(selected==station,id+" selects "+station)
	if not capture:return
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	check(frame.save_png(folder+id+".png")==OK,"saved "+id)
	var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var faces:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	print("  draws ",calls," primitives ",faces)
	if id in ["shelf","orders","off"]:
		# Sample the original central label from the same player view.
		var lo:Vector2i=room.camera.unproject_position(Vector3(-2.70,1.366,-3.733))
		var hi:Vector2i=room.camera.unproject_position(Vector3(-2.20,1.294,-3.733))
		var n:=0
		var white:=0
		var ink:=0
		var mean:=0.
		for y in range(lo.y,hi.y):
			for x in range(lo.x,hi.x):
				var l:=frame.get_pixel(x,y).get_luminance()
				n+=1
				mean+=l
				if l>.95:white+=1
				if l<.43:ink+=1
		print("  bay 2 near-white ",white,"/",n," dark ",ink," mean ",snappedf(mean/maxi(n,1),.001))
		check(n>0 and white<n*.12 and ink>n*.065,"paper and type at "+id)
	if id in ["shelf","late"]:
		var samples:=PackedFloat32Array()
		for bay in room._bays:
			var at:Vector3=bay.label.global_position+Vector3(.212,0.,0.)
			var point:Vector2i=room.camera.unproject_position(at)
			var l:=frame.get_pixelv(point).get_luminance()
			samples.append(snappedf(l,.001))
			check(l>.49 and l<.96,"readable right margin at "+id+" "+str(point))
		print("  paper margins ",samples)

func slots():
	for i in 5:
		var bay:Dictionary=room._bays[i]
		var caption:String=data.bays[i]
		check(bay.label.text==("BAY 0%d"%(i+1) if caption.is_empty() else caption),"paper "+str(i))
		check(bay.part.visible!=caption.is_empty(),"job "+str(i))
		check(bay.indicator.emission_enabled!=caption.is_empty(),"light "+str(i))
		if not caption.is_empty():
			check(bay.indicator.emission==Color("54e7a1" if caption.ends_with("READY") else "ffb33c"),"ready "+str(i))

func inspect():
	var pieces:=0
	var tris:=0
	for key in ["Cash desk fittings","Tray hardware","Order rails"]:
		var item:=room.get_node(key) as MeshInstance3D
		check(item.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,key+" no shadow passes")
		check(not item.is_processing() and not item.is_physics_processing(),key+" static")
		check(item.get_child_count()==0,key+" no physics or labels")
		var surfaces:=item.mesh.get_surface_count()
		for i in surfaces:
			tris+=item.mesh.surface_get_array_index_len(i)/3
		pieces+=surfaces
		var bounds:=item.global_transform*item.get_aabb()
		if key=="Order rails":
			check(bounds.end.z<room._bays[0].label.global_position.z,"live lettering stays in front")
		else:
			check(bounds.end.x< -4.43,"all desk parts inside counter footprint")
	for pair in [["Intake and pickup","leather"],["Tagged storage","matte"]]:
		var model:=room._original.find_child(pair[0],true,false) as MeshInstance3D
		var found:=false
		for i in model.mesh.get_surface_count():
			var mat:=model.mesh.surface_get_material(i) as StandardMaterial3D
			if mat and mat.resource_name==pair[1]:
				found=true
				check(model.get_active_material(i)!=mat,"local finish "+pair[1])
		check(found,pair[1]+" present")
	print("  total surfaces ",pieces," triangles ",tris)
	check(pieces<=8 and tris<31000,"bounded render cost")

func press(code:int):
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		root.push_input(event,true)

func controls():
	# Use the real main scene and viewport keyboard route. Exercise the
	# same-tick state and cue dispatch, not physical audio or display latency.
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(9)
	check(game.fixture,"private controls")
	game.shop.save_path=folder+"counter.save"
	game.start(false)
	await frames(4)
	if game.mode=="intro":press(KEY_ESCAPE)
	await frames(3)
	room=game.garage
	check(game.mode=="walk","intro complete")
	var at_bell:=Vector3(-4.067,1.632,-.327)
	var bell:=Vector3(-4.672,1.119,-.316)
	var count:=int(game.cues.played.get("bell",0))
	await aim(Vector3(-1.42,1.632,-.327),bell)
	check(room.station().is_empty(),"far target")
	press(KEY_E)
	check(game.cues.played.get("bell",0)==count,"no distant ring")
	await aim(at_bell,bell)
	check(room.station()=="local:bell","reticle over clapper")
	press(KEY_E)
	check(game.cues.played.get("bell",0)==count+1,"bell cue on input frame")
	await aim(Vector3(-4.066,1.632,.344),Vector3(-4.86,1.164,.118))
	check(room.station()=="local:printer","reticle over printer")
	press(KEY_E)
	check(game.ui.note.visible and "first receipt" in game.ui.result.text,"printer prompt on input frame")
	await aim(Vector3(-2.45,1.632,-2.24),Vector3(-2.312,2.294,-3.764))
	for on in [false,true]:
		check(room.station()=="switch:bay","reticle over shelf lamp")
		press(KEY_E)
		check(Home.enabled(game.d.home,"bay")==on and room.fit.lamps.bay.visible==on,"switch on input frame")
		await frames(2)
	await aim(Vector3(-3.05,1.632,-2.405),Vector3(-4.7,.727,-2.29))
	check(room.station()=="local:orders","reticle over tray")
	press(KEY_E)
	check(game.mode=="phone","opened orders on input frame")
	check(game.save_error.is_empty(),"fixture save")
	game.queue_free()
	await frames(4)

func run():
	if not OS.has_feature("editor") or (capture and DisplayServer.get_name()=="headless"):
		quit(2)
		return
	folder="res://build/four/counter_trim/"+str(OS.get_process_id())+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	room=Garage.new()
	root.add_child(room)
	room.set_motion(false)
	room.set_active(true)
	data.clock_minutes=540.
	data.queue=["Maya"]
	room.sync(data)
	await frames(7)
	print("TEST ",folder)
	inspect()
	var count:=room.living.targets.size()
	var shelf:=Vector3(-2.45,1.632,-2.24)
	var label:=Vector3(-2.45,1.32,-3.73)
	await pose("wide",Vector3(-1.15,1.632,.75),Vector3(-4.98,1.1,-.55))
	await pose("counter",Vector3(-3.07,1.632,-.94),Vector3(-4.47,1.365,-.94),"intake")
	await pose("bell",Vector3(-4.067,1.632,-.327),Vector3(-4.672,1.119,-.316),"local:bell")
	await pose("till",Vector3(-4.066,1.632,.344),Vector3(-4.86,1.164,.118),"local:printer")
	await pose("pad",Vector3(-3.83,1.632,.735),Vector3(-4.875,1.06,.79),"pickup")
	await pose("tray",Vector3(-3.05,1.632,-2.405),Vector3(-4.7,.727,-2.29),"local:orders")
	for key in ["rent","delivery"]:
		data[key]=true
		room.sync(data)
		check(room.station()==key,"station overrides sleeping tray "+key)
	data.erase("rent")
	data.erase("delivery")
	room.sync(data)
	await pose("shelf",shelf,label,"shelf")
	slots()
	data.queue=[]
	data.kinds={"Maya":"gamepad","Eli":"gamepad","Sam":"pc"}
	data.bays=["#001 READY","#002 Eli","","#004 Sam",""]
	data.tickets={"Maya":1,"Eli":2,"Sam":4}
	room.sync(data)
	slots()
	for i in [0,1,3]:
		var anchor:Node3D=room._bays[i].part
		check(anchor.get_child_count()==1 and anchor.get_child(0).is_visible_in_tree(),"shelved prop "+str(i+1))
	await pose("orders",shelf,label,"shelf")
	await pose("rail",Vector3(-2.734,1.632,-3.07),Vector3(-2.34,1.29,-3.73),"shelf")
	s.switches.bay=false
	room.sync(data)
	check(not room.fit.lamps.bay.visible,"off")
	await pose("off",shelf,label,"shelf")
	var lamp:=Vector3(-2.312,2.294,-3.764)
	await aim(shelf,lamp)
	check(room.station()=="switch:bay","still reachable")
	s.switches.bay=true
	data.bays.fill("")
	data.tickets={}
	data.clock_minutes=1030.
	room.sync(data)
	slots()
	check(room.fit.lamps.bay.visible,"on")
	await pose("late",Vector3(-2.14,1.632,-1.784),Vector3(-2.45,1.29,-3.84),"shelf")
	check(count==room.living.targets.size(),"stable regions")
	data.day=2
	data.clock_minutes=608.
	data.bays[0]="#01 READY"
	data.tickets={"Maya":1}
	data.pickups=[{"id":1,"name":"Maya"}]
	room.sync(data)
	await pose("return",Vector3(-3.07,1.632,.94),Vector3(-4.47,1.365,.94),"pickup")
	room.queue_free()
	await frames(4)
	if OS.get_cmdline_user_args().has("--controls"):await controls()
	print("COUNTER TRIM ",checks," checks ",errors," errors")
	quit(int(errors>0))
