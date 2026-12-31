extends "res://tests/live4.gd"
## Exercise the printed power symbol on the customer's controller. A working
## link still needs the 20 real contact/axis/motor checks. A dead link cannot
## receive any of them. Only Record may write the measured result.
const Receipt=preload("res://ui/meters/sample_log.gd")

func _trial(v:int):
	await setup("pad",maxi(0,v),v<0)
	context="Receiver "+str(v)
	var original:Transform3D=b.model.models.power.transform
	for id in ["connect","response"]:await Route.press(self,id)
	if errors:return
	var m=dock.instruments.meter
	var driver=dock.instruments.deck.driver
	var button:Node3D=driver._wake_button
	var pos:=Route.point(self,"wake")
	var center:Vector2=b.camera.unproject_position(button.global_position)
	expect(center.distance_to(pos)<.36*Route.span(self,"wake").x,"button touch follows the physical cap")
	var up:=button.position.y
	motion(pos)
	mouse(pos,true)
	await frames()
	expect(m.pressed=="wake" and button.position.y<up-.04,"button depresses")
	expect(not dock.available("record") and not m._attempts.has("wake"),"no credit until release")
	if v==0:await snap("wake_check")
	await key(KEY_ESCAPE)
	mouse(pos,false)
	await frames(4)
	expect(not dock.available("record") and not m._attempts.has("wake"),"cancelled contact")
	expect(button.position.y==up,"cancel returns cap")
	await Route.press(self,"wake")
	var dark:=v in [0,2,3,5]
	expect(m._attempts.wake==(not dark) and dock.available("record")==dark,"paired receiver")
	expect(b.r.casefile.after.is_empty() and (v<0 or b.r.casefile.before.is_empty()),"unsaved sample")
	if errors:return
	if v in [0,7]:await snap("wake_link_"+str(v))
	if dark:
		expect(m.note=="Wake attempted" and m.detail.contains("dark"),"power light status")
		expect(m._banks.values().count(0)==4 and m.seen==0,"no imaginary contacts")
		expect(Receipt.take(m)=="Power pressed   ·   No light or receiver link","only recorded observation")
		await Route.press(self,"record")
		var c:Dictionary=b.r.casefile
		expect(c.trials.before.contains("No light") and c.before=={"response":true},"one failed wireless link on file")
		expect(not Diagnosis.ready(b.r),"wake alone cannot diagnose")
		await Route.press(self,"visual")
		await Route.measure(self,"visual")
		await Route.press(self,"record")
		expect(not Diagnosis.ready(b.r) and Diagnosis.proof_needed(b.r).contains("electrical"),"a look alone cannot identify a dead circuit")
		await Route.press(self,"supply")
		await Route.measure(self,"supply")
		await Route.press(self,"record")
		expect(not Diagnosis.proof_needed(b.r),"actual electrical test corroborates lost link")
		if not Diagnosis.ready(b.r):
			await Route.press(self,"path")
			await Route.measure(self,"path")
			await Route.press(self,"record")
		expect(Diagnosis.ready(b.r),"all dead receiver routes solvable")
	else:
		expect(m.note=="Receiver linked" and is_zero_approx(m.progress),"link credits no inputs")
		await Route.press(self,"wake")
		await Route.press(self,"right")
		expect(not dock.available("record") and m.detail.begins_with("1 / 20"),"wake does not perform input test")
		await Route.response(self)
		expect(dock.available("record") and m.detail.begins_with("20 / 20"),"require actual coverage")
		expect(not "No light" in Receipt.take(m),"full return recorded")
		if v<0:await snap("wake_retested")
		await Route.press(self,"record")
		var phase:="after" if v<0 else "before"
		expect(b.r.casefile[phase].response==(v>=0),"genuine verdict")
	expect(b.model.models.power.transform==original,"original model preserved")

func run():
	path="res://build/four/wireless_"
	for v in [0,7,-1,2,3,4,5,6,1]:
		if capture and v not in [0,7,-1]:continue
		await _trial(v)
		if errors:return
	ui.free()
	b.free()
	await frames(4)
	print("PASS ARC wireless ",count," checks, ",captures," images")
	quit()
