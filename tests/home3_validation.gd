extends "res://tests/home3_view.gd"
const Decor=preload("res://garage/decor.gd")

func changes():
	var state:=Home.fresh()
	check(Home.valid(state),"home accepted")
	for key in ["tier","coffee","brews","sips","blend","watered","switches","places"]:
		var bad:=state.duplicate(true)
		bad.erase(key)
		check(not Home.valid(bad),"missing "+key)
	for key in ["tier","coffee","blend"]:
		var bad:=state.duplicate(true)
		bad[key]=4
		check(not Home.valid(bad),"bad number "+key)
	for key in ["car","alien","carried"]:
		var bad:=state.duplicate(true)
		bad.places[key]=Transform3D.IDENTITY
		check(not Home.valid(bad),"forged "+key)
	for pose in [Transform3D(Basis.IDENTITY,Vector3.INF),Transform3D(Basis.IDENTITY,Vector3.UP*6.),
			Transform3D(Basis.from_scale(Vector3(-1.,1.,1.)),Vector3.ZERO)]:
		var bad:=state.duplicate(true)
		bad.places.mug=pose
		check(not Home.valid(bad),"unsafe transform "+str(pose))
	check(Home.valid(state),"baseline unchanged")
	var dark:=state.duplicate(true)
	dark.switches.case_l=true
	dark.switches.case_r=true
	check(not Home.valid(dark),"two doors cannot occupy one track")
	state.places.mug=Transform3D(Basis.IDENTITY,Vector3(1.,.09,.09))
	state.coffee=0
	Home.morning(state)
	check(state.coffee==1 and not state.places.has("mug"),"morning resets cup")
	var original:Dictionary=state.decor.places.duplicate()
	for id in ["lamp","chest","plant"]:
		for slot in ["vinyl","lounge"]:
			check(Decor.move_item(state.decor,id,slot,Decor.PADS[slot])!="","blocks character")
			check(state.decor.places==original,"failed move atomic")
			var before:Dictionary=state.decor.places
			check(not Decor.move_item(state.decor,id,slot,Vector2.ZERO),"valid move "+id+" "+slot)
			check(not room.living.props.can_move(before,state.decor.places),"no collision "+slot)
			check(Home.valid(state),"new decor valid")
			var temp:=data.duplicate(true)
			temp.home=state
			room.sync(temp)
			var node:Node3D=room.lounge.pieces[id]
			var pos:Vector2=Decor.PADS[slot]
			check(node.position.is_equal_approx(Vector3(pos.x,0,pos.y)),"moved "+id)
			check(not Decor.undo(state.decor,Vector2.ZERO),"undo")
			check(state.decor.places==original and not state.decor.prior,"undo atomic")
			room.sync(temp)
	room.sync(data)


func gear():
	var controller=room.fit
	for tier in [0,1,2,3,0,3,1,2]:
		s.tier=tier
		data.automation=false
		data.machine_percent=0.
		data.machine_label="STANDBY"
		room.sync(data)
		var levels:=int(controller.parts.Scavenged.visible)+int(controller.parts.Restored.visible)+int(controller.parts.Base.visible)
		check(levels==1 and controller.tier==tier,"one kit "+str(tier))
		check(controller.parts.Bridge.visible==(tier==2),"bridge")
		check(controller.parts.Port.visible==(tier==3),"port")
		if tier<2: continue
		controller.advance(1.)
		check(not controller.power,"idle")
		data.automation=true
		data.machine_label="CLOSING   #011"
		room.sync(data)
		controller.advance(1.)
		room.update_machine(46.38,"CLOSING   #011")
		check(controller.service_meter.text.ends_with("46%"),"progress")
		check(controller.service_screen.text=="CLOSING   #011","job label")
		var min_head:=2.
		for i in 320:
			controller.advance(1./60.)
			if tier==2:
				var clearance:float=controller.parts.Bridge.position.y-.295-1.15
				min_head=minf(min_head,clearance)
			else:
				for arm in controller.booths:
					var gap:float=arm.base.position.y+arm.Gripper.position.y-.249-1.15
					min_head=minf(min_head,gap)
					var uv:Vector3=arm.Upper.transform*Vector3(0,.65,0)
					var wrist:Vector3=arm.Lower.transform*Vector3(0,.644,0)
					if uv.distance_to(arm.Lower.position)>.001 or wrist.distance_to(arm.Gripper.position)>.001:
						check(false,"joint continuity")
		check(min_head>.009,"gantry and wrist clearance "+str(min_head))
		room.set_motion(false)
		var before:Transform3D=controller.parts.Pallet.global_transform
		controller.advance(4.)
		check(controller.parts.Pallet.global_transform.is_equal_approx(before),"still")
		room.set_motion(true)
	s.tier=0
	data.automation=false
	room.sync(data)
	for sleeve in ["lofi","country","hiphop"]:
		data.sleeve=sleeve
		room.sync(data)
		check(room.living.props.genre==sleeve,"correct artwork")
		if ResourceLoader.exists("res://assets/plates/"+sleeve+".png"):
			check(room.living.props.sleeve_art.visible,"visible "+sleeve)


func stress():
	var pieces=room.living.props
	var placed:=[]
	pieces.committed.connect(func(_cue,msg): placed.append(msg))
	var index:=0
	for id in pieces.things:
		var obj:RigidBody3D=pieces.things[id].body
		var at:=Vector3((index%4-1.5)*1.07,.621+(index%7)*.165,(index/4-1.5)*1.083)
		var rotation:=Basis.from_euler(Vector3(.016,index*.341,.0))
		pieces.freeze(id,Transform3D(rotation,at))
		pieces._fall(id)
		index+=1
	for i in 150:
		await process_frame
		if pieces.dropping.is_empty(): break
	await frames(3)
	print("Settled ",s.places.size()," of ",pieces.things.size()," notices ",placed)
	for id in pieces.things:
		var item:Dictionary=pieces.things[id]
		check(s.places.has(id),"missing settle "+id)
		if not s.places.has(id): continue
		var pose:Transform3D=s.places[id]
		check(pose.origin.y<item.size.length(),"supported "+id)
		check(item.body.freeze and item.body.collision_layer==8,"frozen after support")
	check(Home.valid(s),"valid places")
	pieces.reset()
	check(s.places.is_empty() and not pieces.dropping,"reset")
	await frames(2)
	for id in pieces.things:
		check(pieces.things[id].body.transform.is_equal_approx(pieces.things[id].spawn),"identity reset "+id)
	check(pieces.contact.visible_instance_count>=14,"contact shadows "+str(pieces.contact.visible_instance_count))


func run():
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	room.sync(data)
	await frames(5)
	changes()
	gear()
	await stress()
	print(checks," room checks, ",errors," errors")
	room.queue_free()
	await frames(3)
	quit(int(errors>0))
