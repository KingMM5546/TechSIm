extends "res://tests/live4.gd"
## Camera reference hand-off, compare and release. Run --quit-pending as
## its own short batch to exercise a complete application exit mid-request.
const Still=preload("res://bench/live/reference.gd")

class GlobalKeys extends Node:
	var presses:=[]
	func _input(e:InputEvent):
		if e is InputEventKey and e.pressed and not e.echo:presses.append(e.keycode)

func await_image(ref):
	var limit:=Time.get_ticks_msec()+15000
	while ref.pending and Time.get_ticks_msec()<limit:
		await process_frame
	expect(not ref.pending and ref.picture!=null,"approved reference arrived")

func run():
	var abandoned:=Still.new()
	abandoned.start(self)
	expect(abandoned.pending,"asynchronous request")
	if errors:return
	if "--quit-pending" in OS.get_cmdline_user_args():
		print("PASS app closes during pending camera request")
		quit()
		return
	var abandoned_ref:WeakRef=weakref(abandoned)
	abandoned.release()
	var fresh:=Still.new()
	fresh.start(self)
	await await_image(fresh)
	if errors:return
	await frames(3)
	expect(abandoned_ref.get_ref()==null,"detached request drained and removed")
	var test_texture:WeakRef=weakref(fresh.picture)
	var second_job:WeakRef=weakref(fresh)
	fresh.release()
	await frames(4)
	expect(second_job.get_ref()==null,"scene owner released")
	expect(test_texture.get_ref()==null,"preview texture released")
	if errors:return
	var keys:=GlobalKeys.new()
	root.add_child(keys)
	await setup("camera",7)
	await Route.press(self,"connect")
	var first_job=dock.instruments.reference
	expect(is_instance_valid(first_job),"camera session requested")
	var live_ticket:Dictionary=b.r.duplicate(true)
	var started:=Time.get_ticks_usec()
	await Route.press(self,"response")
	print("Camera instrument activation including two frame waits us ",Time.get_ticks_usec()-started)
	if errors:return
	await Route.press(self,"review")
	await await_image(first_job)
	if errors:return
	await frames(3)
	expect(dock.instruments.deck.driver._known==first_job.picture,"stored image on LCD")
	expect(live_ticket==b.r,"image arrival made no case changes")
	await snap("camera_still")
	await Route.press(self,"list")
	await Route.press(self,"response")
	expect(dock.instruments.reference==first_job and dock.instruments.deck.driver._known==first_job.picture,"camera reuses the same image")
	await Route.measure(self,"response")
	expect(dock.available("record"),"live and playback controls")
	await Route.press(self,"record")
	expect("response" in b.r.casefile.before,"saved observation")
	var job_ref:WeakRef=weakref(first_job)
	var image_ref:WeakRef=weakref(first_job.picture)
	await setup("keyboard",7)
	await frames(4)
	expect(job_ref.get_ref()==null and image_ref.get_ref()==null,"old ticket holds no image")
	expect(dock.instruments.reference==null,"keyboard has no photo job")
	await Route.press(self,"connect")
	await Route.press(self,"response")
	keys.presses.clear()
	for code in [KEY_F3,KEY_F1,KEY_F11,KEY_M]:await key(code)
	expect(keys.presses==[KEY_F3,KEY_F1,KEY_F11,KEY_M],"global shortcuts outside typing")
	keys.presses.clear()
	await Route.press(self,"type")
	for code in [KEY_F3,KEY_F1,KEY_F11,KEY_M]:await key(code)
	expect(keys.presses==[KEY_F3,KEY_F1,KEY_F11],"global shortcuts in typing")
	expect(dock.instruments.meter._visited_keys.has("keyM"),"M remains typeable")
	if errors:return
	ui.free()
	b.free()
	keys.free()
	await frames()
	print("PASS camera resources and global shortcuts ",count," captures ",captures," errors ",errors)
	quit()
