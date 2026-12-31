extends "res://tests/home3_view.gd"
const Life=preload("res://ui/garage_life.gd")
var life
var props
var seen:=[]


func controls():
	for tag in ["door","shelf","bench","intake","pickup","phone","sofa","radio","upgrades","coffee"]:
		var face:Vector2=room.STATIONS[tag]
		var at:=Vector3(face.x,1.632,face.y)
		var pose:=at+Vector3.BACK*1.33
		if tag in ["intake","pickup"]: pose=at+Vector3.RIGHT*1.33
		if tag in ["sofa","door"]: pose=at+Vector3.LEFT*1.67
		if tag in ["radio","upgrades","coffee"]: pose=at+Vector3.FORWARD*1.33
		if tag=="coffee": pose.x-=.74
		await aim(pose,at+Vector3.DOWN*.274)
		check(room.station()==tag,"primary "+tag+" returned "+room.station())
	for t in life.targets:
		var at:Vector3=t.bounds.get_center()
		if t.anchor: at=t.anchor.global_transform*at
		var pose:=Vector3(at.x,1.632,at.z-signf(at.z)*1.418)
		if absf(at.x)>4. and absf(at.z)<3.: pose=Vector3(at.x-signf(at.x)*1.38,1.632,at.z)
		if t.id=="coffee": pose.x=3.827
		if t.id=="switch:rug": pose=Vector3(at.x,1.632,at.z-.657)
		if t.id=="switch:ceiling": pose=Vector3(at.x,1.632,at.z-.646)
		if t.id=="switch:sconce" or at.x>5.22: pose=Vector3(3.72,1.632,at.z)
		if t.id=="switch:ceiling" and at.x>5.22: pose=Vector3(3.686,1.632,-2.438)
		pose.x=clampf(pose.x,-4.153,3.924)
		if t.id=="flower:porch": pose=Vector3(-3.934,1.632,-2.62)
		if t.id=="switch:porch": pose=Vector3(-4.518,1.632,signf(at.z)*2.916)
		if t.id=="flower:window": pose=Vector3(-4.153,1.632,2.579)
		if t.id=="local:cart": pose.z=1.786
		if t.id=="radio" and at.y<.5:
			at.x=.567
			pose=Vector3(.558,1.632,2.047)
		if t.id=="upgrades": pose.z=1.814
		await aim(pose,at)
		if room.station()!=t.id: check(false,t.id+" from "+str(pose)+" got "+room.station())
		else: seen.append(t.id)
	print("Targeted ",seen.size()," / ",life.targets.size()," fixtures")


func survey():
	var space:=room.get_world_3d().direct_space_state
	for id in props.things:
		var piece:Dictionary=props.things[id]
		var node:RigidBody3D=piece.body
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=piece.collider.shape
		query.transform=node.transform
		query.margin=.001
		query.collision_mask=9
		query.exclude=[node.get_rid()]
		var obstacles:=space.intersect_shape(query,8)
		var ids:=[]
		for obstacle in obstacles:
			var obj:Node3D=obstacle.collider
			ids.append(str(obj.name)+" "+str(obj.global_position))
		var pos:=node.position
		query.motion=Vector3.DOWN*.5
		var dist:=space.cast_motion(query)
		var drop:=dist[0]*.5
		check(drop<.012 and ids.is_empty(),id+" gap %.4f"%drop+" obstructions "+str(ids))
		var bay:="case_l" if pos.x>3.81 else "case_r"
		if not props.accessible(id):
			Home.toggle(s,bay)
			room.sync(data)
			room.fit.advance(.58)
			room.fit.advance(.58)
		var pose:=Vector3(pos.x,1.632,pos.z-1.236)
		if id=="mug": pose=Vector3(3.682,1.632,2.179)
		if pos.x>3.876 and id!="mug": pose=Vector3(3.851,1.632,2.787)
		if pos.y>1.882: pose.z=2.459
		if id=="can": pose.x=-3.316
		if id=="circuit": pose.x=3.79
		await aim(pose,pos)
		if room.station()!="thing:"+id: check(false,id+" from "+str(pose)+" got "+room.station())
		else: seen.append("thing:"+id)
	for id in ["case_l","case_r"]:
		if Home.enabled(s,id): Home.toggle(s,id)
	room.sync(data)
	room.fit.advance(.58)
	check(seen.size()==life.targets.size()+props.things.size(),"every control has a reachable spot")
	print("Total ",seen.size()," / ",life.targets.size()+props.things.size()," controls")


func physics():
	check(Home.valid(s),"fresh")
	await aim(Vector3(3.582,1.632,2.133),props.things.mug.body.position)
	var original:Transform3D=props.things.mug.body.transform
	check(not props.take("mug"),"lift mug")
	check(props.held=="mug","mug held")
	check(not props.take("can").is_empty(),"one at a time")
	await aim(Vector3(0.,1.632,.224),Vector3(.207,.101,-1.198))
	check(props.legal,"hover safe")
	props.twist(1)
	check(not props.release(),"place")
	await frames(80)
	check(not props.dropping,"settled")
	check(s.places.has("mug"),"tracked mug")
	var obj:RigidBody3D=props.things.mug.body
	check(obj.position.y<.11 and obj.position.y>.001,"resting on floor "+str(obj.position))
	check(not obj.transform.is_equal_approx(original),"moved")
	check(Home.valid(s),"saved legal pose")
	var dropped:=obj.transform
	var recovered:Dictionary=bytes_to_var(var_to_bytes(s))
	check(Home.valid(recovered),"recovery")
	recovered.tier=1
	var temp:=data.duplicate(true)
	temp.home=recovered
	room.sync(temp)
	check(obj.transform.is_equal_approx(dropped),"respawn")
	room.sync(data)
	await aim(Vector3(obj.position.x,1.632,obj.position.z+.76),obj.position)
	check(room.station()=="thing:mug","find moved item")
	check(not props.take("mug"),"lift again")
	await frames(3)
	room.set_active(false)
	check(not props.held and obj.transform.is_equal_approx(dropped),"cancel")
	room.set_active(true)
	props.restore("mug")
	check(obj.transform.is_equal_approx(original),"return to shelf")
	room.begin_morning()
	check(not obj.visible and room._morning._cup.visible,"single cup intro")
	room.skip_morning()
	check(obj.visible and not room._morning._cup.visible,"single cup walk")
	check(room.station()=="door","morning approach")
	room.set_motion(false)
	check(not Home.water(s,"leaf",1),"daily drink")
	room.sync(data)
	life.activity.start("water","leaf")
	check(not life.busy() and room.fit.flowers.leaf.visible,"reduced watering")
	check(Home.water(s,"leaf",1)!="","moist")
	check(Home.water(s,"leaf",2)=="","new day")
	check(Home.brew(s)!="","guard brew")
	check(Home.sip(s)=="","sip first cup")
	check(Home.sip(s)!="","empty")
	check(Home.brew(s)=="","brew")
	life.activity.start("brew")
	check(s.coffee==3 and s.places.has("mug"),"new pot")
	check(obj.position.distance_to(room.fit.CUP_AT)<.092,"under brewer")
	room.set_motion(true)
	Home.sip(s)
	life.activity.start("sip")
	check(life.busy(),"motion")
	room.set_active(false)
	check(not life.busy() and obj.transform.is_equal_approx(s.places.mug),"interrupt sip")
	room.set_active(true)
	for id in Home.SWITCH:
		check(not Home.toggle(s,id),"switch "+id)
		room.sync(data)
		await frames(2)
		check(room.fit._switches[id]==Home.enabled(s,id),"fit "+id)
	check(Home.valid(s),"changed a little of everything")


func changed_supports():
	var basic:=Home.fresh()
	var view:={"home":basic,"day":1}
	var cup:Dictionary=props.things.mug
	var tin:Dictionary=props.things.tin1
	var box_top:=Vector3(-.682,1.218,-4.067)
	var atop:=Transform3D(Basis.IDENTITY,box_top+Vector3.UP*cup.size.y*.5)
	basic.places.mug=atop
	room.sync(view)
	await frames(4)
	check(not props.dropping and cup.body.transform==atop,"coffee on the old box")
	check(not props._clear("tin1",cup.spawn),"coaster clear for tomorrow")
	basic.tier=1
	room.sync(view)
	await frames(76)
	var floor_y:float=cup.body.position.y-.5*cup.size.y
	check(not props.dropping and absf(floor_y-.92)<.01,"retired box, mug now on bench "+str(floor_y))
	check(basic.places.mug==cup.body.transform,"mug saved after renovation")
	var old_center:=Vector3(.763,.001,.231)
	basic.places.mug=Transform3D(Basis.IDENTITY,old_center+Vector3.UP*cup.size.y*.5)
	basic.places.tin1=Transform3D(Basis.IDENTITY,old_center+Vector3.UP*(cup.size.y+tin.size.y*.5))
	room.sync(view)
	await frames(2)
	check(props.is_stacked("mug"),"tin above mug")
	Home.morning(basic)
	view.day=2
	room.sync(view)
	await frames(74)
	check(not props.dropping,"stack settled")
	check(cup.body.transform==cup.spawn,"next morning coffee")
	check(absf(tin.body.position.y-.5*tin.size.y)<.009,"tin is on the floor")
	check(Home.valid(basic),"fresh valid room after rebuild")
	for t in [1,2,3,0]:
		basic.tier=t
		room.sync(view)
		await aim(Vector3(-.05,1.632,-2.597),Vector3(-.05,3.103,-4.101))
		var target:="local:stock" if t in [1,2] else "switch:ceiling"
		check(room.station()==target,"new upper fixtures after tier "+str(t)+" returned "+room.station())
		if t==3:
			await aim(Vector3(-.05,1.632,2.547),Vector3(-.05,3.089,3.912))
			check(room.station()=="switch:ceiling","rear light rail")
		Home.toggle(basic,"ceiling")
		room.sync(view)
		check(not room.fit.lamps.restored.visible and not room.fit.lamps.overhead.visible,"outer switch off")
		Home.toggle(basic,"ceiling")
		room.sync(view)
		check(room.fit.lamps.restored.visible==(t>0) and room.fit.lamps.overhead.visible==(t>1),"lights recovered")


func run():
	room=Garage.new()
	root.add_child(room)
	room.set_active(true)
	room.sync(data)
	life=room.living
	props=life.props
	await frames(6)
	await controls()
	await survey()
	await physics()
	await changed_supports()
	print(checks," home checks, ",errors," errors")
	room.queue_free()
	await frames(3)
	quit(int(errors>0))
