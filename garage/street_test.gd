## Build 2. Presence, staging and route checks run with the real garage.
## Gameplay state snapshots only, no player saves and no paid services.
extends SceneTree

const Garage = preload("garage.gd")
var room = Garage.new()
var checks := 0
var failed := false
var state := {"closed":true,"day":1,"tickets":{},"bays":["","","","",""]}
var capture := OS.get_cmdline_user_args().has("--capture")
var intro_beats := []
var finishes := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",reason)
		failed = true


func _snap(label: String) -> void:
	if not capture:
		return
	await process_frame
	RenderingServer.force_draw()
	var file := ProjectSettings.globalize_path("res://build/two/garage_"+label+".png")
	_check(root.get_texture().get_image().save_png(file)==OK,"capture "+label)


func _view(pos: Vector3, target: Vector3, label: String) -> void:
	var flat := Vector2(pos.x-target.x,pos.z-target.z)
	room.body.position = pos-Vector3.UP*1.63
	room.body.rotation.y = atan2(flat.x,flat.y)
	room.camera.rotation.x = atan2(target.y-pos.y,flat.length())
	await _snap(label)


func _walk(id: String, destination: Vector2) -> void:
	var p: CharacterBody3D = room.body
	var goal := Vector3(destination.x,0,destination.y)
	var length := 0.
	for i in range(210):
		var gap := (goal-p.position)*Vector3(1,0,1)
		if gap.length()<.04:
			break
		p.rotation.y = atan2(-gap.x,-gap.z)
		var before := p.position
		await physics_frame
		room._walk(Vector2.UP)
		length += before.distance_to(p.position)
	_check(p.position.distance_to(goal)<.058,"obstruction at "+id)
	_check(length<10.,id+" exceeds 10 m")
	var stop: Vector2 = room.STATIONS[id]
	p.rotation.y = atan2(p.position.x-stop.x,p.position.z-stop.y)
	room.camera.rotation.x = -.16
	print("%s • %.2f m • %s"%[id,length,str(room.station())])
	_check(room.station()==id,"approach "+id)
	_check(room.guidance(id).begins_with("Ahead"),"approach direction "+id)
	await _snap(id)


func _run() -> void:
	root.add_child(room)
	room.set_active(true)
	room.sync(state)
	await physics_frame
	await physics_frame
	for id in ["door","delivery","rent"]:
		_check(room.STATIONS.has(id),"missing station "+id)
	_check(not room.lounge.pieces.arcade.visible,"arcade on at first launch")
	for mesh: MeshInstance3D in room.find_children("*","MeshInstance3D",true,false):
		if mesh.visible and mesh.is_visible_in_tree():
			for i in mesh.mesh.get_surface_count():
				var mat := mesh.mesh.surface_get_material(i)
				_check(not mat or mat.resource_name!="Distant neighborhood","image pretending to be a street")
	_check(room.has_method("begin_morning"),"missing morning")
	_check(room.has_method("delivery_ready"),"missing delivery")
	_check(room.has_method("visitor_point"),"missing world dialogue target")
	if failed:
		quit(1)
		return
	if OS.get_cmdline_user_args().has("--promenade"):
		await _promenade()
	elif OS.get_cmdline_user_args().has("--delivery"):
		await _delivery()
	elif OS.get_cmdline_user_args().has("--block"):
		await _block()
	elif OS.get_cmdline_user_args().has("--angles"):
		await _angles()
	elif OS.get_cmdline_user_args().has("--views"):
		await _views()
	else:
		await _story()
		await _drive()
	print("%s %d street checks"%["FAIL" if failed else "PASS",checks])
	quit(int(failed))


func _delivery() -> void:
	room.set_process(false)
	var route := room._street.visits as Node3D
	var events := []
	room.delivery_arrived.connect(func(): events.append("order"))
	state.delivery = true
	room.sync(state)
	room.body.position = Vector3(-3.973,.002,-2.224)
	room.body.rotation.y = PI*.5
	room.camera.rotation.x = -.117
	_check(not room.delivery_ready(),"parcel cannot appear before van")
	for i in range(310):
		room._process(1./30.)
		if i in [17,42,69,121,154,203,229,247,261,295]:
			await _snap("delivery_%03d"%i)
	_check(room.delivery_ready(),"parcel arrives")
	_check(route.parcel.visible and not route._packet.visible,"one parcel")
	_check(route.kit.visible and route.van.van.visible,"Kit and van at counter")
	_check(route.kit.position.distance_to(route.BAY)<.05,"Kit arrives at the delivery step")
	_check(room.visitor_point("Kit").x>0,"Kit tracked")
	room.set_active(false)
	room.speak("Kit",2.4)
	room._process(.26)
	_check(route.kit.pose._voice_left>2.,"Kit responds in dialogue")
	room.set_active(true)
	state.delivery = false
	room.sync(state)
	for i in range(325): room._process(1./30.)
	_check(not route.kit.visible and not route.van.van.visible,"safe departure")
	_check(not room.delivery_ready() and not route.parcel.visible,"order collected")
	state.closed = false
	state.rent = true
	room.sync(state)
	for i in range(65): room._process(1./30.)
	_check(room.visitor_point("Rosa").x>0,"Rosa tracked")
	_check(route.rosa.visible,"Rosa greeting")
	await _snap("delivery_330")
	state.delivery = true
	room.sync(state)
	for i in range(301):
		room._process(1./30.)
		if i in [45,111,242,281]: await _snap("delivery_%03d"%(400+i))
	_check(room.delivery_ready() and route.kit.visible,"rush order")
	_check(route.kit.position.distance_to(route.rosa.position)>.85,"private window priority")
	state.delivery = false
	room.sync(state)
	for i in range(84): room._process(1./30.)
	await _snap("delivery_730")
	_check(route.rosa.position.distance_to(route.BAY)<.05,"Rosa returns after parcel")
	state.rent = false
	room.sync(state)
	for i in range(490): room._process(1./30.)
	_check(not route.rosa.visible,"Rosa leaves after rent")
	room.set_motion(false)
	state.delivery = true
	room.sync(state)
	await process_frame
	_check(room.delivery_ready() and route.kit.visible,"instant reduced delivery")
	_check(events.size()==3,"one signal per order")


func _block() -> void:
	room.set_process(false)
	await _view(Vector3(-3.36,1.63,2.47),Vector3(-5.79,1.293,2.47),"block_00")
	state.closed = false
	room.sync(state)
	room._street.advance(.93)
	await _snap("block_01")
	room._street.advance(1.51)
	await _snap("block_02")
	await _view(Vector3(-2.45,1.63,.19),Vector3(-6.,1.44,0),"block_03")
	await _view(Vector3(-4.08,1.63,1.99),Vector3(-12.,1.59,-7.58),"block_04")
	await _view(Vector3(-4.08,1.63,-1.99),Vector3(-12.,1.59,7.58),"block_05")
	await _view(Vector3(-5.12,1.63,2.61),Vector3(-7.11,1.51,-7.92),"block_06")
	await _view(Vector3(-5.12,1.63,-2.61),Vector3(-7.11,1.51,7.92),"block_07")
	await _view(Vector3(-5.13,1.63,2.24),Vector3(-11.821,1.704,.819),"block_08")
	await _view(Vector3(-4.12,1.63,-.778),Vector3(-19.,1.053,-1.076),"block_09")
	await _view(Vector3(-3.743,1.63,.93),Vector3(-18.,5.521,.924),"block_10")
	await _view(Vector3(-1.22,1.632,.39),Vector3(-5.79,1.077,-.94),"block_11")
	print("Draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))


func _angles() -> void:
	room.set_process(false)
	await _view(Vector3(1.08,1.53,3.31),Vector3(3.54,1.04,-.36),"hero_a")
	await _view(Vector3(-.56,1.57,3.55),Vector3(2.93,1.08,-.57),"hero_b")
	await _view(Vector3(1.24,1.28,-2.974),Vector3(3.92,.953,1.15),"hero_c")
	await _view(Vector3(3.52,1.702,-2.934),Vector3(3.2,.897,1.062),"hero_d")
	await _view(Vector3(-1.53,1.46,3.418),Vector3(2.577,1.032,-.313),"hero_e")
	await _view(Vector3(-2.51,1.333,.226),Vector3(3.81,.964,-.43),"hero_f")
	await _view(Vector3(1.08,1.132,2.76),Vector3(3.703,.879,.653),"hero_g")
	room.begin_morning()
	await _snap("hero_cup")


func _views() -> void:
	room.set_process(false)
	room.begin_morning()
	for t in [0.,.9,1.7,2.18,2.89,3.52,3.95,4.34,4.82,5.32,6.32,6.84]:
		room._morning._frame(t)
		room.lounge._snack._seconds = t
		room.lounge.update(.001)
		await _snap("take_%03d"%roundi(t*100))


func _story() -> void:
	room.morning_beat.connect(func(key): intro_beats.append(key))
	room.morning_finished.connect(func(): finishes += 1)
	room.begin_morning()
	await _snap("coffee")
	for i in 300:
		room._process(1./30.)
		if finishes: break
		if i in [44,64,80,114,142]:
			await _snap("coffee_%03d"%i)
	_check(finishes==1,"one morning finish")
	_check(intro_beats==["coffee","sip","set_down","stand"],"morning cue order")
	await _snap("stand")
	room.skip_morning()
	_check(finishes==1,"skip idempotent")
	room.set_motion(false)
	room.begin_morning()
	_check(finishes==2,"reduced motion resolves immediately")
	room.set_motion(true)
	room.begin_morning()
	room.skip_morning()
	_check(finishes==3,"manual skip")
	await _walk("door",Vector2(3.776,2.80))
	room.watch_shutter()
	state.closed = false
	room.sync(state)
	for i in range(80):
		room._process(1./30.)
	await _snap("door_up")
	await _walk("intake",Vector2(-3.13,-.94))
	await _walk("shelf",Vector2(-2.45,-2.02))
	await _walk("bench",Vector2(.64,-1.59))
	await _walk("phone",Vector2(3.07,-1.98))
	await _walk("sofa",Vector2(2.48,1.13))
	await _walk("door",Vector2(3.776,2.80))
	room.watch_shutter()
	state.closed = true
	room.sync(state)
	for i in range(80):
		room._process(1./30.)
	await _snap("door_down")


func _drive() -> void:
	state.day = 2
	state.delivery = true
	room.sync(state)
	for i in range(420):
		room._process(1./30.)
	_check(room.delivery_ready(),"morning parcel ready before opening")
	await _walk("delivery",Vector2(-3.16,-2.25))
	state.delivery = false
	state.rent = true
	room.sync(state)
	for i in range(300):
		room._process(1./30.)
	await _walk("rent",Vector2(-3.12,-2.22))
	state.rent = false
	state.closed = false
	room.sync(state)
	for i in range(100):
		room._process(1./30.)
	await _view(Vector3(-2.45,1.63,.19),Vector3(-6.,1.44,0),"cross")
	await _view(Vector3(-4.08,1.63,1.99),Vector3(-12.,1.59,-7.58),"right")
	await _view(Vector3(-4.08,1.63,-1.99),Vector3(-12.,1.59,7.58),"left")
	await _view(Vector3(-5.12,1.63,2.61),Vector3(-7.11,1.51,-7.92),"inside_corner")
	await _view(Vector3(2.71,1.56,-1.17),Vector3(4.73,.91,1.23),"home")


func _promenade() -> void:
	room.set_process(false)
	room.body.position = Vector3(-4.08,.0,.02)
	room.body.rotation.y = PI*.5
	room.camera.rotation.x = -.057
	var street := room._street as Node3D
	var crowd := street.neighbors as Node3D
	_check(not crowd.visible,"lazy loading")
	state.closed = false
	room.sync(state)
	var longest := 0.
	var nearest := 10.
	var visits := [false,false,false,false]
	var max_flight := 0.
	for i in range(1260):
		street.advance(1./30.)
		for pair in [crowd.near,crowd.far]:
			if not pair.visible: continue
			var hand: Vector3 = pair.neighbor.transform*pair.neighbor.pose.hand_point()
			var collar: Vector3 = pair.dog.transform*pair.dog.collar
			longest = maxf(longest,hand.distance_to(collar))
			nearest = minf(nearest,pair.neighbor.position.distance_to(pair.dog.position))
			if absf(pair.dog.position.x)<.62:
				visits[0 if pair==crowd.near else 1] = true
		for robin in crowd.birds:
			max_flight = maxf(max_flight,robin.position.y)
		if crowd.walker and absf(crowd.walker.position.x)<.54: visits[2] = true
		if crowd.near._flair>.87: visits[3] = true
		if i in [52,83,113,145,177,208,258,314,350,389,436,681,905,1001,1144]:
			await _snap("walk_%04d"%i)
			if i==177:
				print("Draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					" triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
				room.camera.fov = 24.
				await _snap("walk_near")
				room.camera.fov = 69.
	print("Visits ",visits," longest lead ",longest," dog to leash ",nearest," flight ",max_flight)
	_check(longest<1.524,"leash length")
	_check(nearest>.58,"dog and walker separation")
	_check(max_flight>1.53 and max_flight<2.1,"birds fly across forecourt")
	_check(not visits.has(false),"both walkers and a jogger cross")
	room.set_motion(false)
	_check(not crowd.visible,"motion preference honored")
	room.set_motion(true)
	room.set_process(false)
	street.advance(1./30.)
	_check(crowd.visible,"motion resumes")

