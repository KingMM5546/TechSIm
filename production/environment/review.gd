## Render an isolated visual check from real room geometry, clock, props and
## skinned visitors. The output directory must already exist.
extends SceneTree

const Garage = preload("res://garage/garage.gd")
const OWNERS := ["Maya","Eli","Jo","Sam","Nina"]

var room := Garage.new()
var output := ""
var failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty() or not args[0].is_absolute_path() or not DirAccess.dir_exists_absolute(args[0]):
		printerr("Supply a display and an absolute output directory after --")
		quit(2)
		return
	output = args[0]
	_run.call_deferred()


func frame(id: String, eye := Vector3.ZERO, target := Vector3.ZERO, fov := 56.) -> void:
	if eye != Vector3.ZERO:
		room.camera.global_position = eye
		room.camera.look_at(target)
		room.camera.fov = fov
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := output.path_join(id+".png")
	if root.get_texture().get_image().save_png(path) != OK:
		failed = true
		printerr("Could not save ",path)
	else:
		print(path)


func _run() -> void:
	root.add_child(room)
	room.sync({"queue":OWNERS, "clock_minutes":540})
	room.set_active(true)
	await frame("01-opening")
	await frame("02-service",Vector3(-3.026,1.596,-.38),Vector3(-5.79,1.33,-.91),57.)
	# Show each storage state with the same five sample tickets.
	var jobs := {"day":2,"tickets":{},"tray_ids":[1,2,3,4,5],"bays":[],"clock_minutes":635}
	for i in 5:
		jobs.tickets[OWNERS[i]] = i+1
	room.sync(jobs)
	await frame("03-incoming",Vector3(-3.567,1.69,-2.089),Vector3(-4.947,.933,-2.212),51.)
	jobs.tray_ids.clear()
	for i in 5:
		jobs.bays.append("#%03d %s"%[i+1,"READY" if i==4 else OWNERS[i]])
	room.sync(jobs)
	await frame("04-storage",Vector3(-2.45,1.64,-1.649),Vector3(-2.45,1.375,-4.038),61.)
	await frame("05-workwall",Vector3(-1.741,1.499,1.11),Vector3(.344,1.391,-3.774),53.)
	await frame("06-instruments",Vector3(.21,1.655,-2.203),Vector3(.659,1.205,-3.998),49.)
	await frame("07-supply",Vector3(2.348,1.491,-2.02),Vector3(3.043,1.245,-3.888),52.)
	await frame("08-rest",Vector3(1.219,1.418,-.14),Vector3(4.865,1.251,1.576),55.)
	await frame("09-display",Vector3(3.278,1.271,1.481),Vector3(3.81,.983,4.077),51.)
	await frame("10-collection",Vector3(-.44,1.555,.325),Vector3(-.511,1.503,4.03),52.)
	for i in 5:
		var caption: String = jobs.bays[i]
		jobs.bays[i] = ""
		jobs.carried = i+1
		room.sync(jobs)
		await frame("%02d-carry-%s"%[11+i,OWNERS[i].to_lower()],Vector3(.445,1.63,-.59),Vector3(.565,1.262,-3.833),62.)
		jobs.bays[i] = caption
	quit(1 if failed else 0)
