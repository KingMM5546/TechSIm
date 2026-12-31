extends "res://tests/home3_input.gd"
## Brief final inspection. Verify the actual UI targets first, then seek the
## display tiers on a detached copy of the room state, keeping saved money intact.

func image_at(id:String,eye:Vector3,target:Vector3):
	if not capture: return
	var delta:=eye-target
	room.body.position=eye-Vector3.UP*1.63
	room.body.rotation.y=atan2(delta.x,delta.z)
	room.camera.rotation.x=-atan2(delta.y,Vector2(delta.x,delta.z).length())
	await frames(1)
	await snap(id)


func run():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	clean()
	game=Scene.instantiate()
	if not game.has_method("start"):
		game.free()
		quit(2)
		return
	root.add_child(game)
	game.shop.save_path=PATH
	room=game.garage
	life=room.living
	props=life.props
	game.start(false)
	room.skip_morning()
	await frames(3)
	check(room.station()=="door","morning")
	check(props.things.size()==16,"belongings")
	for id in ["case_l","case_r","record_l","record_r"]:
		check(props.passage(id).is_empty(),"initial sweep "+id)
	var spot:=Vector3(-.564,1.632,-2.619)
	var wires:=Vector3(-.682,1.101,-4.083)
	await approach(spot,wires,"local:salvage")
	check(game.mode=="panel","open bin notes")
	await inspect("salvage-card")
	await key(KEY_ESCAPE)
	await approach(Vector3(3.406,1.632,-1.951),Vector3(5.394,2.076,-1.761),"local:ledger")
	check(game.mode=="board","house ledger")
	game.walk()
	await approach(Vector3(3.746,1.632,2.436),Vector3(4.626,.756,3.591),"switch:case_l")
	check(Home.enabled(game.d.home,"case_l"),"display door")
	room.fit.advance(.55)
	check(props.accessible("compact"),"lift exhibit")
	game.life.interact("switch:case_l")
	room.fit.advance(.55)
	check(not props.accessible("compact"),"close display")
	check(not game.save_error,"fixture")
	check(Journal.valid(game.d),"sensible saved state")
	game.set_process(false)
	game.ui.hide()
	room.set_active(true)
	var view:Dictionary=room._last.duplicate(true)
	view.closed=false
	view.playing=true
	view.station_name="Sunpatch"
	view.sleeve="lofi"
	room.sync(view)
	room._process(2.51)
	var frame_1:=Vector3(.037,1.632,2.947)
	var frame_2:=Vector3(-.329,1.632,-2.367)
	var full:=Vector3(-.158,1.489,-3.681)
	var back:=Vector3(.013,1.485,4.082)
	for level in 4:
		view.home.tier=level
		view.automation=level>1
		view.machine_label="REPAIR   #017" if level>1 else "STANDBY"
		view.machine_percent=64.
		view.sleeve=["lofi","country","hiphop","lofi"][level]
		room.sync(view)
		room._process(1.19)
		check(room.fit.parts.Before.visible==(level==0),"retire wear "+str(level))
		check(room.fit.salvage_box.collision_layer==(8 if level==0 else 0),"remove crate collider "+str(level))
		check(room.fit.lamps.restored.visible==(level>0),"repair pendant "+str(level))
		if level==1:
			await aim(spot,wires)
			check(room.station()!="local:salvage","remove bin prompt")
		if level>=2:
			check(room.fit.service_meter.text.ends_with("64%"),"machine progress")
			check(room.fit.service_screen.text==view.machine_label,"live job")
		if level in [0,1,3]:
			await image_at("work"+str(level),frame_1,full)
			await image_at("wall"+str(level),frame_2,back)
		if level==0:
			await image_at("salvage",Vector3(-.854,1.632,-.301),Vector3(.155,1.179,-4.053))
			await image_at("office-art",Vector3(2.055,1.632,-1.446),Vector3(5.46,1.436,-1.625))
			await image_at("lounge-art",Vector3(.041,1.632,.561),Vector3(4.63,1.502,.844))
			await image_at("switch-art",Vector3(3.617,1.632,2.308),Vector3(5.41,1.421,2.635))
		await image_at("cell"+str(level),Vector3(-1.414,1.632,1.193),Vector3(-1.64,1.466,4.044))
		if level<3:
			await image_at("cover"+str(level),Vector3(.525,1.632,1.711),Vector3(1.069,1.33,4.059))
	room.set_motion(false)
	check(not room.fit.scan.visible or not room.fit.parts.Bridge.visible,"motion disabled")
	print(checks," final room checks, ",errors," errors")
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(3)
	clean()
	quit(int(errors>0))
