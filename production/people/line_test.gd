## godot --headless --path . --script production/people/line_test.gd
## Uses the public Shop projection and the actual imported skins in driveway space.
extends SceneTree

const Visitors = preload("res://garage/visitors.gd")
const Cast = preload("res://garage/people/customer.gd")
const ALL := ["Maya","Eli","Jo","Sam","Nina"]
const DT := 1.0/40
var street := Visitors.new()
var failed := false
var shortest := INF
var at_time := 0.0
var max_plant := 0.0
var max_reach := 0.0
var max_wrist := 0.0
var nearest := ""
var check_rigs := true
var previous := {}
var checks := {}
var released := []
var received := []
const MODELS := ["gamepad","gamepad","console","pc","tv"]


func _initialize() -> void:
	exercise.call_deferred()


func check(ok: bool, problem: String) -> void:
	if not ok and not checks.has(problem):
		printerr("FAIL ",problem," @ ",at_time)
		checks[problem] = true
		failed = true


func fixture(data: Dictionary) -> void:
	var before := data.duplicate(true)
	street.sync(data)
	street.sync(data)
	check(data == before,"A visual update mutated a Shop snapshot")


func handoff(who: String, id: int, pickup: bool) -> void:
	check(not street.is_exchanging(id),"Stuck exchange")
	if pickup:
		received.append(id)
		return
	var actor: Cast = street._drop.front()
	var spot := actor.transform*actor._device.transform
	check(who==actor.owner_name,"Wrong owner released item")
	check(spot.origin.distance_to(Vector3(1.046,1.0655,.78)) < .0001,"Mat placement")
	check(spot.basis.is_equal_approx(Basis.IDENTITY),"Device spun on mat")
	released.append(id)


func sample(actor: Cast) -> void:
	var key := actor.owner_name
	var skeleton := actor.pose._rig
	check(skeleton.get_bone_count()==33,"Missing joints "+key)
	for i in [0,1]:
		var suffix := "_R" if i==0 else "_L"
		var foot := skeleton.find_bone("Foot"+suffix)
		var ankle := skeleton.get_bone_global_pose(foot)
		var sole := (actor.transform*ankle).origin
		sole.y -= skeleton.get_bone_global_rest(foot).origin.y
		if actor.walk.feet[i].origin.y < .0001:
			var error := sole.distance_to(actor.walk.feet[i].origin)
			max_plant = maxf(max_plant,error)
			check(error < .0012,"Lost sole contact "+key)
		var gap := actor.pose.grip_gap
		max_reach = maxf(max_reach,gap)
		check(gap < .015,"Hand unreachable "+key)
		var elbow := skeleton.get_bone_global_pose(skeleton.find_bone("Forearm"+suffix)).origin
		var wrist := skeleton.get_bone_global_pose(skeleton.find_bone("Hand"+suffix)).origin
		var knuckle := skeleton.get_bone_global_pose(skeleton.find_bone("Knuckle"+suffix)).origin
		var angle := rad_to_deg((wrist-elbow).angle_to(knuckle-wrist))
		max_wrist = maxf(max_wrist,angle)
		check(angle<85.0,"Wrist bent too far "+key)
		for b in ["Arm","Forearm","Hand","Foot","Shin","Thigh"]:
			var transform := skeleton.get_bone_global_pose(skeleton.find_bone(b+suffix))
			check(transform.is_finite() and absf(transform.basis.determinant()-1)<.002,"Invalid transform "+key)
			var label: String = str(actor.get_instance_id())+b+suffix
			if previous.has(label):
				var a: Quaternion = previous[label]
				var amount := a.angle_to(transform.basis.get_rotation_quaternion())
				check(amount < 1.0,"Snapped "+b+suffix+" "+key)
			previous[label] = transform.basis.get_rotation_quaternion()


func advance(seconds: float, clock := true) -> void:
	for frame in roundi(seconds/DT):
		if clock:
			street.advance_clock(DT)
		street._process(DT)
		at_time += DT
		var unique := {}
		for actor in street.get_children():
			if actor.is_queued_for_deletion():
				continue
			var name_id: String = actor.owner_name
			check(not unique.has(name_id),"Duplicate "+name_id)
			if check_rigs:
				sample(actor)
			for other in unique:
				var distance: float = actor.position.distance_to(unique[other])
				if distance<shortest:
					shortest=distance
					nearest="%s/%s %.2f"%[name_id+" "+str(actor.position),other+" "+str(unique[other]),at_time]
			unique[name_id]=actor.position
			check(absf(actor.position.x)<2.71 or actor.position.z <= -7.42,"Outside lane "+name_id)
			check(actor.position.z <= .09,"Crossed counter "+name_id)


func exercise() -> void:
	root.add_child(street)
	street.set_process(false)
	street.exchange_completed.connect(handoff)
	var begin_time := Time.get_ticks_msec()
	fixture({"queue":ALL})
	advance(.4)
	check(street._drop.size()==5 and street.get_child_count()==5,"Full shift")
	var first: Cast = street._drop[0]
	check(first._device.visible and not first._slip.visible,"Intake prop")
	fixture({"queue":ALL.slice(1),"tickets":{"Maya":8}})
	advance(.45)
	check(first.served and first._device.visible,"Offering a controller")
	advance(1.0)
	check(first._slip.visible and not first._device.visible and first._slip._number.text=="#008","Issued ticket")
	fixture({"queue":ALL.slice(2),"tickets":{"Maya":8,"Eli":4}})
	advance(7)
	check(street._drop.front().owner_name=="Jo","Second rapid handoff stalled")
	var job := {"name":"Eli","id":4,"eta":10.7}
	fixture({"queue":ALL.slice(2),"tickets":{"Maya":8,"Eli":4},"approaching":[job]})
	advance(1.6)
	check(street._pickup.is_empty(),"Started before sidewalk cue")
	advance(2.)
	var returner: Cast = street._pickup.front()
	var hold := returner.position
	advance(1.7,false)
	check(hold==returner.position,"Paused shop clock advanced an arrival")
	advance(7.1)
	check(returner.waiting(street._slot(1,0)),"Late arrival")
	fixture({"queue":ALL.slice(2),"tickets":{"Maya":8,"Eli":4},"pickups":[{"name":"Eli","id":4}]})
	advance(.2)
	check(returner._slip.visible and returner._slip._number.text=="#004","Returning customer ID")
	# Match the angularly scaled first-person prop without dropping a frame.
	var offered := Transform3D(Basis.from_euler(Vector3(.38,.131,-.043)).scaled(Vector3.ONE*.396), Vector3(-.65,1.502,1.65))
	street.begin_return(8,offered)
	check(not returner._device.visible,"Wrong ticket took the model")
	street.begin_return(4,offered)
	check(returner._device.visible and returner._device.global_transform.is_equal_approx(offered),"Missing player-hand match")
	fixture({"queue":ALL.slice(2),"tickets":{"Maya":8,"Eli":4}})
	advance(.43)
	check(returner._device.visible and returner._device.global_position.distance_to(offered.origin)>.1,"Missing carry to counter")
	advance(1.3)
	check(returner._device.visible and not returner._slip.visible,"Returned controller")
	advance(17.)
	check(street._exiting.is_empty(),"Departure refused to clear")
	fixture({"day":2,"queue":ALL.slice(2),"tickets":{"Maya":8,"Eli":4}})
	advance(.12)
	check(street.get_child_count()==3,"Overnight presence")
	fixture({"day":2,"closed":true,"tickets":{"Maya":8,"Eli":4}})
	advance(10)
	check(street._drop.is_empty(),"Unserved customers stayed after closing")
	check(released==[8,4] and received==[4],"Duplicate handover or tickets issued after closing")
	released.clear()
	received.clear()
	var order := ALL.duplicate()
	var issued := {}
	fixture({"day":3,"queue":order})
	advance(.14)
	for i in 5:
		var actor: Cast=street._drop[i]
		check(actor._device.scene_file_path.ends_with("/"+MODELS[i]+".glb"),"Model mismatch")
		issued[order.pop_front()]=i+1
		fixture({"day":3,"queue":order,"tickets":issued})
		advance(.08)
		check(street.is_exchanging(i+1),"Rapid intake missing transfer")
	advance(30)
	check(released==[1,2,3,4,5],"Out-of-sequence intake")
	var line := []
	for i in [1,0,3,4,2]:
		line.append({"id":i+1,"name":ALL[i]})
	fixture({"day":3,"tickets":issued,"pickups":line})
	advance(16)
	for i in 5:
		check(street._pickup[i].owner_name==line[i].name,"Return order")
		check(street._pickup[i]._slip._number.text=="#%03d"%line[i].id,"Claim number")
	for i in 5:
		line.pop_front()
		fixture({"day":3,"tickets":issued,"pickups":line})
		advance(.12)
	advance(36)
	check(received==[2,1,4,5,3],"Pickup order")
	check(street._drop.is_empty() and street._pickup.is_empty() and street._transfers.is_empty(),"Queue leaked")
	# Sam carries the widest PC load out as Maya reaches the curb from the left.
	var crossing := {"day":4,"tickets":{"Sam":4,"Maya":1},"pickups":[{"name":"Sam","id":4}],
			"approaching":[{"name":"Maya","id":1,"eta":20.55}]}
	fixture(crossing)
	crossing.pickups = []
	fixture(crossing)
	advance(15.)
	check(shortest>.555,"Bodies overlapped")
	print("Time sampled %.2fs, min spacing %.3fm %s, max sole error %.4fm, max hand error %.4fm"%
		[at_time,shortest,nearest,max_plant,max_reach])
	print("Max angle from forearm to knuckle %.2f degrees"%max_wrist)
	print("Check time %dms "%[Time.get_ticks_msec()-begin_time],"FAIL" if failed else "PASS")
	quit(1 if failed else 0)
