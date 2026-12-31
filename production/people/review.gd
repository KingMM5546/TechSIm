## Author capture. Frame-accurate silent footage of the normal garage projection.
## godot --fixed-fps 24 --path . --script production/people/review.gd -- C:/path/to/empty/folder [--proof]
## --proof samples the same motion at selected frames for lighting and pose review.
extends SceneTree

const Garage = preload("res://garage/garage.gd")
const CAST := ["Maya","Eli","Jo","Sam","Nina"]
const FPS := 24
const DT := 1./FPS
var scene := Garage.new()
var clients
var folder: String
var proof := false
var serial := 0
var events := []
var started: Tween
var state := {"queue":CAST.duplicate(),"tickets":{},"tray_ids":[],"bays":["","","","",""],
		"pickups":[],"day":1,"carried":0,"clock_minutes":548.0}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		printerr("Provide a capture directory after --")
		quit(2)
		return
	folder = args[0]
	proof = args.has("--proof")
	run.call_deferred()


func _event(who: String, id: int, pickup: bool) -> void:
	var label := "collected" if pickup else "deposited"
	events.append("%d   %.3f s   %s   %s   %03d"%[serial,serial/float(FPS),who,label,id])
	if not pickup:
		var tween: Tween = scene._staging._devices[id].move
		if tween:
			tween.pause()
			started = tween


func _step() -> void:
	clients.advance_clock(DT)
	clients._process(DT)
	for entry in scene._staging._devices.values():
		var tween: Tween = entry.move
		if tween and tween != started and tween.is_valid():
			tween.custom_step(DT)
	started = null


func _frame(tag: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var out := folder.path_join("%05d"%serial)
	if proof:
		out += "-"+tag+".png"
	else:
		out += ".jpg"
	if FileAccess.file_exists(out):
		printerr("Frame already exists ",out)
		quit(2)
		return
	var err := image.save_png(out) if proof else image.save_jpg(out,.978)
	if err!=OK:
		printerr("Frame capture failed ",err)
		quit(2)


func _view(eye: Vector3, at: Vector3, fov: float) -> void:
	scene.camera.global_position = eye
	scene.camera.look_at(at)
	scene.camera.fov = fov


func _shot(label: String, frames: int, eye: Vector3, look: Vector3, end_eye: Vector3, end_look: Vector3, fov: float, issue_at := -1) -> void:
	print("Shot ",label," at ",serial)
	for frame in frames:
		var t := float(frame)/frames
		var eased := .59*smoothstep(0.,1.,t)+.41*t
		_view(eye.lerp(end_eye,eased),look.lerp(end_look,eased),fov)
		if frame==issue_at:
			if label=="return":
				state.carried=0
				state.pickups.pop_front()
			else:
				var who: String = state.queue.pop_front()
				var id: int = state.tickets.size()+1
				state.tickets[who]=id
				state.tray_ids.append(id)
			scene.sync(state)
		_step()
		if not proof or frame in [0,frames-1,issue_at+19,issue_at+41] or (label=="return" and frame in [issue_at,issue_at+7,issue_at+13,issue_at+28]):
			await _frame(label)
		serial += 1


func _advance_to_counter() -> void:
	# Omit stretches between successive customers without changing playback speed.
	for i in 206:
		_step()
		if not clients._drop.is_empty() and clients._drop.front()._service and not clients._drop.front().served:
			break


func run() -> void:
	root.add_child(scene)
	clients = scene._clients
	clients.set_process(false)
	clients.exchange_completed.connect(_event)
	scene.sync(state)
	scene.set_active(true)
	_view(Vector3(-1.126,1.56,1.05),Vector3(-5.05,1.29,-.47),51.)
	for i in 31:
		_step()
	# Opening move through the workshop.
	await _shot("open",46,Vector3(-1.126,1.56,1.05),Vector3(-5.05,1.29,-.47),
			Vector3(-1.67,1.54,.712),Vector3(-5.22,1.311,-.65),51.)
	# First visit and printed number. The second customer steps forward.
	_view(Vector3(-4.084,1.571,-.87), Vector3(-5.74,1.311,-1.05),43.)
	for i in 11:
		_step()
	await _shot("Maya",76,Vector3(-4.084,1.571,-.87),Vector3(-5.74,1.311,-1.05),
			Vector3(-4.13,1.591,-1.173),Vector3(-5.616,1.249,-1.117),43.,17)
	await _shot("walk",44,Vector3(-3.515,1.566,-1.65),Vector3(-5.813,1.236,-1.34),
			Vector3(-3.42,1.644,-1.728),Vector3(-5.65,1.227,-1.36),55.)
	_advance_to_counter()
	await _shot("Eli",63,Vector3(-4.018,1.921,-1.761),Vector3(-5.566,1.309,-1.02),
			Vector3(-4.091,1.887,-1.453),Vector3(-5.493,1.283,-1.052),44.,14)
	_advance_to_counter()
	await _shot("Jo",73,Vector3(-4.1,1.65,-.51),Vector3(-5.551,1.327,-1.04),
			Vector3(-4.108,1.534,-.788),Vector3(-5.449,1.26,-1.066),42.,14)
	_advance_to_counter()
	await _shot("Sam",75,Vector3(-4.039,1.609,-1.382),Vector3(-5.702,1.319,-1.026),
			Vector3(-4.128,1.634,-1.03),Vector3(-5.499,1.255,-1.076),45.,16)
	_advance_to_counter()
	await _shot("Nina",88,Vector3(-4.086,1.533,-.894),Vector3(-5.511,1.301,-1.051),
			Vector3(-3.303,1.689,-1.545),Vector3(-5.19,1.22,-1.582),47.,18)
	for i in 66:
		_step()
	# Once stored, every physical device reappears in its own labelled home.
	state.tray_ids=[]
	for i in 5:
		state.bays[i]="#%03d %s"%[i+1,CAST[i]]
	scene.sync(state)
	await _shot("shelf",49,Vector3(-3.232,1.707,-1.851),Vector3(-2.36,1.204,-4.009),
			Vector3(-2.751,1.68,-1.888),Vector3(-2.432,1.204,-4.03),46.)
	for i in 387:
		_step()
	# Later, the original owner returns with the number on their stub.
	state.clock_minutes=814.0
	state.bays[0]="#001 READY"
	state.pickups=[{"name":"Maya","id":1}]
	scene.sync(state)
	for i in 94:
		_step()
	await _shot("pickup",64,Vector3(-3.41,1.607,.321),Vector3(-6.253,1.236,.823),
			Vector3(-3.721,1.621,.524),Vector3(-5.971,1.267,.829),49.)
	for i in 23:
		_step()
	state.carried=1
	state.bays[0]=""
	scene.sync(state)
	await _shot("return",93,Vector3(-3.9,1.622,.64),Vector3(-5.69,1.225,.791),
			Vector3(-4.035,1.586,.906),Vector3(-5.511,1.211,.916),57.,31)
	var log := FileAccess.open(folder.path_join("frames.txt"),FileAccess.WRITE)
	for event in events:
		log.store_line(event)
	log.store_line("%d frames at %d fps"%[serial,FPS])
	log.close()
	print(events)
	print("Finished ",serial)
	quit(0 if events.size()==6 else 1)
