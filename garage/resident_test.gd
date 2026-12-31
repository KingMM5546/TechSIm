## Render the real personas at the counter in the same pose and light.
extends SceneTree

const Garage = preload("res://garage/garage.gd")
const Customer = preload("res://garage/people/customer.gd")
const Resident = preload("res://garage/people/resident.gd")
const Devices = preload("res://shop/new_devices.gd")
var room := Garage.new()
var failed := false
var capture := OS.get_cmdline_user_args().has("--capture")
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",reason)
		failed = true


func _snap(label: String) -> void:
	if not capture: return
	await process_frame
	RenderingServer.force_draw()
	var file := ProjectSettings.globalize_path("res://build/two/garage_"+label+".png")
	_check(root.get_texture().get_image().save_png(file)==OK,"capture "+label)


func _run() -> void:
	root.add_child(room)
	room.set_active(true)
	room.sync({"day":1,"closed":false})
	await physics_frame
	room.set_process(false)
	room._clients.set_process(false)
	room.body.position = Vector3(-4.166,.002,-.947)
	room.body.rotation.y = PI*.5
	room.camera.rotation.x = -.125
	room.camera.fov = 42.
	if OS.get_cmdline_user_args().has("--line"):
		_line()
	else:
		await _cast()
	print("%s %d resident checks"%["FAIL" if failed else "PASS",checks])
	quit(int(failed))


func _cast() -> void:
	var count := 0
	var variants := OS.get_cmdline_user_args().has("--variants")
	for who: String in Resident.FACES:
		if not variants and who not in Resident.REGULARS:
			continue
		if count>16: break
		var c := Customer.new()
		var item: String = Devices.IDS[count%Devices.IDS.size()]
		if who in Resident.REGULARS: item = ""
		c.setup(who,false,0,Vector3(1.046,0.,.082),item)
		room._clients.add_child(c)
		for i in 12:
			c.take_place(c.walk.center.origin,true)
			c.step(.044,Vector3(.947,1.63,1.624))
		_check(c.owner_name==who,"wrong identity "+who)
		_check(c.motion.device_visible and c._device.visible,"missing prop "+who)
		_check(c.pose.grip_gap<.074,"grip "+who)
		print(who," ",c.motion.kind," max grip gap ",c.pose.grip_gap)
		await _snap("cast_%02d_%s"%[count,who])
		count += 1
		c.free()


func _line() -> void:
	var line := room._clients
	var batch := {
		"day":12,"closed":false,"tickets":{},"serials":{},"bays":["","","","",""],
		"queue":["Maya","Eli","Jo","Sam","Nina"],"tray_ids":[],"carried":0,
		"kinds":{"Maya":"pad","Eli":"mouse","Jo":"radio","Sam":"keyboard","Nina":"console"}
	}
	room.sync(batch)
	var first: Array = line._drop.duplicate()
	for i in first.size():
		var owner: String = batch.queue.pop_front()
		batch.tickets[owner] = i+1
		batch.tray_ids.append(i+1)
		batch.serials[owner] = i+1
	room.sync(batch)
	batch.tray_ids.clear()
	batch.bays = ["Maya","Eli","Jo","Sam","Nina"]
	room.sync(batch)
	for i in first.size():
		var prop: Node3D = room._staging._devices[i+1].node
		_check(prop.is_visible_in_tree(),"accepted bulk job %d not visible in storage"%(i+1))
		_check(not first[i]._device.visible,"accepted bulk job %d still in customer hands"%(i+1))
		_check(first[i]._slip.visible,"missing bulk claim %d"%(i+1))

	var d := {"day":2,"closed":false,"tickets":{"Rosa":1,"Arlo":2},"kinds":{"Rosa":"radio","Arlo":"laptop","Mei":"synth","Malik":"tablet"},
		"queue":[],"tray_ids":[],"bays":["Rosa","Arlo","","",""],"carried":0,
		"pickups":[{"name":"Rosa","id":1},{"name":"Arlo","id":2}],
		"drop_eta":[{"name":"Mei","eta":6.3},{"name":"Malik","eta":7.8}]}
	room.sync(d)
	_check(line._pickup.size()==2 and line._drop.size()==2,"two lanes")
	var actor: Customer = line._pickup.front()
	var second: Customer = line._pickup.back()
	var arriving: Customer = line._drop.front()
	var pos := arriving.position
	line._process(.3)
	_check(arriving.position==pos,"paused shop freezes approach")
	for i in 50:
		line.advance_clock(.05)
		line._process(.05)
	_check(arriving.position.z>pos.z,"visible approach")
	var middle := arriving.position
	d.carried = 1
	d.bays[0] = ""
	d.drop_eta[0].eta -= 2.5
	d.drop_eta[1].eta -= 2.5
	room.sync(d)
	d.carried = 0
	d.tickets.erase("Rosa")
	d.pickups.pop_front()
	room.sync(d)
	_check(is_instance_valid(actor) and actor.pending,"paid customer retained")
	_check(is_instance_valid(second) and line._pickup.back()==second,"next claimant retained")
	_check(is_instance_valid(arriving) and arriving.position==middle,"no resetting drop line")
	d.drop_eta.clear()
	d.queue = ["Mei","Malik"]
	room.sync(d)
	for i in 397: line._process(.025)
	_check(line.at_counter("Mei",false),"drop arrived")
	_check(line.at_counter("Arlo",true),"pickup advanced")
	_check(line._drop[0].motion.kind=="synth","current visible device")
	d.tickets.Mei = 1
	d.serials = {"Mei":18}
	d.tray_ids = [1]
	d.queue.pop_front()
	room.sync(d)
	_check(line._drop[0].serial==18,"serial follows the receipt")
	for i in 310: line._process(.033)
	_check(line.at_counter("Malik",false),"second drop")
	_check(room._staging._devices[1].kind=="synth","reused bay prop")
	_check(room._staging._devices[1].node.visible,"handoff release")
	for i in Devices.IDS.size():
		var who: String = Resident.FACES.keys()[i%15]
		d.kinds[who] = Devices.IDS[i]
		d.tickets = {who:1}
		d.bays = ["STAGED","","","",""]
		d.day += 1
		d.queue.clear()
		d.pickups.clear()
		d.tray_ids.clear()
		room.sync(d)
		_check(room._staging._devices[1].kind==Devices.IDS[i],"model "+Devices.IDS[i])
		d.carried = 1
		d.bays[0] = ""
		room.sync(d)
		_check(room.carried_anchor.get_child_count()==1,"held count "+Devices.IDS[i])
		for part: MeshInstance3D in room.carried_anchor.find_children("*","MeshInstance3D",true,false):
			var local := room.camera.global_transform.affine_inverse()*part.global_transform
			var aabb: AABB = part.get_aabb()
			for k in 8:
				var v := local*aabb.get_endpoint(k)
				_check(v.z<-.035 and v.length()<.278,"in capsule "+Devices.IDS[i])
		d.carried = 0
