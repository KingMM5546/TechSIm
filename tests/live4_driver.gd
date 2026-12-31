extends RefCounted
## Live device fixture driver. Uses physical viewport gestures, public screen regions
## and the printed load rating. Does not change measurements or job state.
static func point(t,id:String)->Vector2:
	var dock=t.game.dock
	var targets:Dictionary=dock.targets()
	t.expect(id in targets,"expected tester control '"+id+"' among "+str(targets.keys()))
	return dock.position+targets[id].get_center() if id in targets else Vector2.ZERO

static func settle(t):
	for i in 36:
		if t.errors or not t.game.dock.bench.dock_open or t.game.dock.phase>=1.:return
		await t.frames(1)

static func press(t,id:String,delay:=0.):
	if t.errors:return
	await settle(t)
	var p:=point(t,id)
	if t.errors:return
	t.motion(p)
	if delay:await t.frames(maxi(1,roundi(30.*delay)))
	t.mouse(p,true)
	if delay:await t.frames(maxi(1,roundi(8.*delay)))
	t.mouse(p,false)
	await t.frames(2)

static func path(t,pts:Array,delay:=0.):
	if t.errors:return
	var prev:Vector2=pts[0]
	t.motion(prev)
	t.mouse(prev,true)
	for i in range(1,pts.size()):
		var end:Vector2=pts[i]
		var n:int=maxi(1,roundi(delay*30.))
		for j in range(1,n+1):
			t.motion(prev.lerp(end,float(j)/n),MOUSE_BUTTON_MASK_LEFT)
			if delay:await t.frames(1)
		prev=end
	t.mouse(prev,false)
	await t.frames(2)

static func sweep(t,id:String,rad:float,delay:=0.):
	var center:=point(t,id)
	var pts:=[center]
	for i in 9:pts.append(center+Vector2.from_angle(i*PI*.25)*rad)
	pts.append(center)
	await path(t,pts,delay*.52)

static func span(t,id:String)->Vector2:
	var dock=t.game.dock
	return dock.targets()[id].size

static func settled_sample(t,id:String,delay:=0.):
	await press(t,id,delay)
	for i in 145:
		if t.errors or not t.game.dock.instruments.meter._step_id:return
		await t.frames(1)
	t.expect(false,"timed sample did not settle")

static func response(t,delay:=0.):
	if t.errors:return
	var kind:String=t.game.bench.kind()
	match kind:
		"pad","handheld":
			for id in ["left","right"]:
				await sweep(t,id,span(t,id).x*.42,delay)
				await press(t,id,delay)
			if kind=="pad":
				for i in 2:await press(t,"rumble"+str(i),delay)
			for side in ["dpad","face"]:
				for i in 4:await press(t,side+str(i),delay*.65)
		"arcade":
			await sweep(t,"joystick",span(t,"joystick").x*.43,delay)
			for id in ["fire","jump"]:await press(t,id,delay)
		"mouse":
			for id in ["mouseL","mouseR"]:await press(t,id,delay)
			var c:=point(t,"wheel")
			await path(t,[c,c+Vector2(0,-63),c+Vector2(0,63)],delay*2.)
			var p:=point(t,"track")
			await path(t,[p,p+Vector2(1.4*span(t,"track").x,0.)],delay*2.)
		"keyboard":
			for id in ["keyF","spaceL","spaceR","keyJ"]:await press(t,id,delay)
		"synth":
			for id in ["tone0","note0","note6","note12","note19","note24"]:await press(t,id,delay)
		"reader","tablet","tv","camera","radio","speaker","player","router","phone":
			await load("res://tests/live4_signal_driver.gd").response(t,delay)
		"laptop":
			for id in ["bankA","bankB","dual","stress"]:await settled_sample(t,id,delay)
		"gpu":
			for id in ["render0","render1","render2"]:await settled_sample(t,id,delay)
		"pc","mini","console":
			for id in ["idle","stress"]:await settled_sample(t,id,delay)
			for i in 3:await press(t,"temp"+str(i),delay)
			if kind=="pc":await settled_sample(t,"dual",delay)
		_: t.expect(false,"No recorded response inputs for "+kind)

static func measure(t,id:String,delay:=0.):
	if t.errors:return
	match id:
		"supply","path":
			await press(t,"feed" if id=="supply" else "isolator",delay)
			await path(t,[point(t,"black"),point(t,"common" if id=="supply" else "input")],delay*2.)
			if id=="supply":
				await path(t,[point(t,"red"),point(t,"input")],delay*2.)
				t.expect(not t.game.dock.available("record"),"IN alone cannot prove the device rail")
			await path(t,[point(t,"red"),point(t,"output")],delay*2.)
		"visual":
			await path(t,[point(t,"zone0"),point(t,"zone1"),point(t,"zone2")],delay*3.)
		"load":
			var p:=point(t,"dial")
			var setting:int=t.game.dock.instruments.meter.watts
			await path(t,[p,p+Vector2(9.*setting*span(t,"dial").x/125.,0)],delay*3.)
			var gate:=point(t,"apply")
			t.motion(gate)
			t.mouse(gate,true)
			for i in 160:
				if t.errors or t.game.dock.instruments.meter.complete:break
				await t.frames(1)
			t.mouse(gate,false)
			await t.frames(2)
		"response":await response(t,delay)
		_: t.expect(false,"No gesture for "+id)

static func test(t,id:String,delay:=0.):
	if t.errors:return
	await press(t,id,delay)
	if t.has_method("_present_probe"):await t._present_probe(id)
	await measure(t,id,delay)
	if t.errors:return
	t.expect(t.game.dock.available("record"),id+" data captured")
	if delay:await t.frames(roundi(delay*65.))
	await press(t,"record",delay)

static func diagnose(t,choice:int,delay:=0.):
	if t.errors:return
	await press(t,"report",delay)
	await press(t,"fault"+str(choice),delay)
	await press(t,"submit",delay)
