## Isolated live visitor timeline and all job models. No economy changes.
extends SceneTree

const Garage = preload("garage.gd")
const OWNERS := ["Maya", "Eli", "Jo", "Sam", "Nina"]
var garage := Garage.new()
var failed := false
var events := []
var contact_errors := []
var fixture := {
	"queue":OWNERS.duplicate(),"tickets":{},"tray_ids":[],"bays":["","","","",""],
	"pickups":[],"day":1,"carried":0
}


func _initialize():
	_run.call_deferred()


func check(value: bool, reason: String):
	if not value:
		printerr("FAIL ",reason)
		failed = true


func handoff(owner: String, id: int, pickup: bool):
	events.append(id if not pickup else -id)
	if pickup:
		return
	var device: Node3D = garage._staging._devices[id].node
	if device.get_parent() == garage.tray_anchor:
		var actor = garage._clients._drop[0]
		var difference := device.global_position.distance_to(actor._device.global_position)
		contact_errors.append(difference)
		check(difference < .008,"handoff over 8 mm, %s %.5f m"%[owner,difference])
		check(device.visible and not actor._device.visible,"unbroken single device transfer")


func _run():
	root.add_child(garage)
	garage.set_clock(795.)
	check(garage._clock._minute.transform.basis.y.distance_to(Vector3.RIGHT)<.001,"clock minute hand")
	check(garage._clock._hour.transform.basis.y.distance_to(Vector3.UP.rotated(Vector3.BACK,-TAU*1.25/12.))<.001,"clock hour hand")
	garage.set_clock(-1.)
	check(garage._clock._hour.transform.basis.y.distance_to(Vector3.LEFT)<.001,"opening time")
	garage._clients.exchange_completed.connect(handoff)
	garage.sync(fixture)
	garage._clients.set_process(false)
	# Each lane is exercised at a deterministic 60 Hz, manual time only.
	for j in range(5):
		var owner: String = fixture.queue.pop_front()
		var id := j+1
		fixture.tickets[owner]=id
		fixture.tray_ids.append(id)
		garage.sync(fixture)
		check(garage._clients.is_exchanging(id),"transfers track "+owner)
		check(not garage._staging._devices[id].node.visible,"no early device for "+owner)
		for i in 460:
			garage._clients._process(1./60.)
			if events.has(id):break
		check(events.has(id),"handoff event "+owner)
		check(not garage._clients.is_exchanging(id),"intake done "+owner)
		check(garage._staging._devices[id].node.visible,"receipt appeared "+owner)
		var track: Tween = garage._staging._devices[id].move
		if track:track.custom_step(1.)
		check(garage._staging._devices[id].node.position.distance_to(garage._staging.TRAY_POS[owner])<.001,"tray docking "+owner)
		for i in 130:garage._clients._process(1./60.)
	fixture.tray_ids.clear()
	for i in 5:fixture.bays[i]="#%03d %s"%[i+1,OWNERS[i]]
	garage.sync(fixture)
	for i in 5:
		var id := i+1
		check(garage._bays[i].part.get_child_count()==1,"slot missing "+str(id))
		check(garage._bays[i].label.text==fixture.bays[i],"slot caption "+str(id))
		check(garage._bays[i].indicator.emission_enabled,"live slot "+str(id))
		fixture.pickups.append({"name":OWNERS[i],"id":id})
	garage.sync(fixture)
	for i in 1200:garage._clients._process(1./60.)
	garage.body.position = Vector3(-3.14,.002,.92)
	garage.body.rotation.y = PI*.5
	garage.camera.rotation.x = -.32
	for i in 5:
		var id := i+1
		fixture.carried=id
		fixture.bays[i]=""
		garage.sync(fixture)
		check(garage.carried_anchor.get_child_count()==1,"in hand "+str(id))
		check(not garage._bays[i].indicator.emission_enabled,"vacated slot "+str(id))
		check(garage._bays[i].part.get_child_count()==0,"no duplicate after transfer "+str(id))
		for step in 360:
			var actor = garage._clients._pickup.front()
			if actor.ticket == id and actor.waiting(garage._clients._slot(1,0)):
				break
			garage._clients._process(1./60.)
		var customer = garage._clients._pickup.front()
		check(customer.ticket==id,"foremost pickup "+str(id))
		var before: Transform3D = garage.carried_anchor.get_child(0).global_transform
		fixture.carried=0
		fixture.pickups.pop_front()
		garage.sync(fixture)
		check(garage.carried_anchor.get_child_count()==0,"hand emptied "+str(id))
		check(customer._device.visible,"in-flight pickup model "+str(id))
		var after: Transform3D = customer._device.global_transform
		check(before.is_equal_approx(after),"seamless hand-to-counter pose "+str(id))
		for k in 520:
			garage._clients._process(1./60.)
			if events.has(-id):break
		check(events.has(-id),"pickup handoff "+str(id))
	check(garage._staging._devices.is_empty(),"no paid stock")
	print("Events ",events," handoff deltas (m) ",contact_errors)
	# The user can store the tray before a neighbour finishes passing a device.
	fixture.day=2
	fixture.tickets={}
	fixture.queue=["Maya"]
	garage.sync(fixture)
	fixture.queue.clear()
	fixture.tickets={"Maya":1}
	fixture.tray_ids=[1]
	garage.sync(fixture)
	fixture.tray_ids.clear()
	fixture.bays[0]="#001 Maya"
	garage.sync(fixture)
	check(not garage._staging._devices[1].node.visible,"rapid store duplicate")
	for i in 180:garage._clients._process(1./60.)
	check(garage._staging._devices[1].node.visible,"rapid store release")
	print("FAIL" if failed else "PASS 10 live exchanges, 5 storage homes, fast batch, paid cleanup")
	quit(1 if failed else 0)
