## godot --headless --path . --script garage/traverse.gd
## For staged frame captures, omit --headless and append -- --capture
extends SceneTree

const Garage = preload("garage.gd")
var garage = Garage.new()
var failed := false
var frame_counts := {}
var capture := OS.get_cmdline_user_args().has("--capture")

func _initialize():
	_run.call_deferred()

func _check(cond: bool, reason: String):
	if not cond:
		printerr("FAIL • ", reason)
		failed = true

func _snap(caption: String):
	if not capture:
		return
	frame_counts[caption] = frame_counts.get(caption,0) + 1
	if frame_counts[caption] > 1:
		caption += "-return"
	await process_frame
	RenderingServer.force_draw()
	var file := OS.get_user_data_dir()+"/"+caption+".png"
	_check(root.get_texture().get_image().save_png(file) == OK, "Saving "+caption)
	print(file)

func _walk_to(id: String, stop: Vector2):
	var p: CharacterBody3D = garage.body
	var from := p.position
	var goal := Vector3(stop.x,0,stop.y)
	var dist := 0.0
	for i in range(200):
		var delta := goal-p.position
		delta.y = 0
		if delta.length() < 0.05:
			break
		p.rotation.y = atan2(-delta.x,-delta.z)
		var prev := p.position
		await physics_frame
		garage._walk(Vector2.UP)
		dist += p.position.distance_to(prev)
	_check(p.position.distance_to(goal) < .06, id+" obstacle")
	_check(dist < 10, id+" walk exceeds 10 m")
	var target: Vector2 = Garage.STATIONS[id]
	p.rotation.y = atan2(p.position.x-target.x,p.position.z-target.y)
	garage.camera.rotation.x = -.28
	print("%s • %s to %s • %.2f m • station %s" % [id,from,p.position,dist,garage.station()])
	_check(garage.station()==id,id+" aim toward")
	_check(garage.guidance(id).begins_with("Ahead"),id+" forward prompt")
	p.rotation.y += PI*.5
	_check(garage.guidance(id).begins_with("Right"),id+" right prompt")
	p.rotation.y -= PI
	_check(garage.guidance(id).begins_with("Left"),id+" left prompt")
	p.rotation.y += PI*.5
	var pose: Transform3D = garage.camera.global_transform
	_check(garage.station()==id and garage.camera.global_transform == pose,id+" pose")
	p.rotation.y += PI
	_check(garage.station()!=id,id+" turn away")
	_check(garage.guidance(id).begins_with("Turn around"),id+" behind prompt")
	p.rotation.y -= PI
	await _snap(id)

func _first_steps():
	for i in range(56):
		await physics_frame
		garage._walk(Vector2.UP)
		if i >= 28:
			_check(garage.station()=="intake","straight approach to intake %d"%i)
	print("Forward step to counter ",garage.body.position," • ",garage.station())

func _run():
	root.add_child(garage)
	garage.sync({"queue":["Maya","Eli","Jo","Sam","Nina"]})
	await physics_frame
	await physics_frame
	_check(garage.station().is_empty(),"spawn unexpectedly in reach")
	_check(garage.guidance("intake").begins_with("Ahead"),"spawn aim")
	_check(garage.guidance("").is_empty(),"no destination")
	_check(garage._clients._drop.size()==5,"five visible visitors")
	for visitor in garage._clients._drop:
		_check(garage.camera.is_position_in_frustum(visitor.global_position+Vector3.UP*1.4),"visible queue "+visitor.owner_name)
	await _snap("start")
	await _first_steps()
	await _walk_to("intake",Vector2(-3.13,-.94))
	var jobs := {"queue":["Jo","Sam","Nina"],"tickets":{"Maya":1,"Eli":2},"bays":["#001 Maya","#002 Eli"]}
	garage.sync(jobs)
	await _walk_to("shelf",Vector2(-2.45,-2.02))
	await _walk_to("bench",Vector2(.64,-1.59))
	jobs.pickups = [{"id":2,"name":"Eli"}]
	jobs.bays[1] = "#002 READY"
	garage.sync(jobs)
	await _walk_to("shelf",Vector2(-2.45,-2.02))
	await _walk_to("pickup",Vector2(-3.13,.94))
	await _walk_to("phone",Vector2(3.07,-1.98))
	await _walk_to("sofa",Vector2(2.47,1.13))
	await _walk_to("intake",Vector2(-3.13,-.94))
	for i in range(36):
		await physics_frame
		garage._walk(Vector2.UP)
	_check(garage.body.position.x > -4.21 and garage.body.position.x < -4.18,"west counter")
	print("Counter x %.3f" % garage.body.position.x)
	if capture:
		var plan := Camera3D.new()
		garage.add_child(plan)
		plan.position.y = 11
		plan.near = 8.39
		plan.rotation.x = -PI*.5
		plan.projection = Camera3D.PROJECTION_ORTHOGONAL
		plan.size = 10
		plan.current = true
		await _snap("plan")
	quit(1 if failed else 0)
