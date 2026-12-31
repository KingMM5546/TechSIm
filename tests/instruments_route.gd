extends RefCounted
## Build 3 test driver. Uses physical viewport gestures, public screen regions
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

static func response(t,delay:=0.):
	if t.errors:return
	var kind:String=t.game.bench.kind()
	match kind:
		"pad","handheld":
			await sweep(t,"left",29.,delay)
			await sweep(t,"right",29.,delay)
			for side in ["dpad","face"]:
				for i in 4:await press(t,side+str(i),delay*.65)
		"arcade":
			await sweep(t,"joystick",48.,delay)
			for id in ["fire","jump"]:await press(t,id,delay)
		"mouse":
			for id in ["mouseL","mouseR"]:await press(t,id,delay)
			var c:=point(t,"wheel")
			await path(t,[c,c+Vector2(0,-70),c+Vector2(0,70)],delay*2.)
		"keyboard":
			for id in ["keyF","spaceL","spaceR","keyJ"]:await press(t,id,delay)
		"synth":
			for id in ["note0","note6","note12","note19","note24"]:await press(t,id,delay)
		"reader":
			for id in ["next","tap","previous"]:await press(t,id,delay)
		"tablet":
			var c:=point(t,"canvas")
			await path(t,[c-Vector2(146,20),c+Vector2(-67,25),c+Vector2(20,-25),c+Vector2(146,20)],delay)
		"tv":
			for i in 4:await press(t,"pattern"+str(i),delay)
		"camera":
			for id in ["capture","review","finder"]:await press(t,id,delay)
		"radio","speaker":
			var c:=point(t,"tuner")
			await path(t,[c,c-Vector2(120,0),c+Vector2(120,0)],delay*4.)
		"player":
			for id in ["play","rewind","forward"]:await press(t,id,delay)
		"router":
			var c:=point(t,"range")
			await path(t,[c-Vector2(134,0),c,c+Vector2(134,0)],delay*2.)
		"phone":
			var c:=point(t,"plug")
			await path(t,[c,c+Vector2(0,-61),c+Vector2(65,-61),c+Vector2(-65,-61),c+Vector2(0,-61)],delay)
		"laptop":
			for id in ["bankA","bankB","dual"]:await press(t,id,delay)
		"gpu":
			for id in ["render0","render1","render2"]:await press(t,id,delay)
		"pc","mini","console":
			for i in 3:await press(t,"temp"+str(i),delay)
		_: t.expect(false,"No recorded response inputs for "+kind)

static func measure(t,id:String,delay:=0.):
	if t.errors:return
	match id:
		"supply","path":
			await path(t,[point(t,"black"),point(t,"common" if id=="supply" else "input")],delay*2.)
			await path(t,[point(t,"red"),point(t,"output")],delay*2.)
		"visual":
			await path(t,[point(t,"zone0"),point(t,"zone1"),point(t,"zone2")],delay*3.)
		"load":
			var p:=point(t,"dial")
			var setting:int=t.game.dock.instruments.meter.watts
			await path(t,[p,p+Vector2(9.*setting,0)],delay*3.)
			var gate:=point(t,"apply")
			t.motion(gate)
			t.mouse(gate,true)
			for i in 160:
				if t.errors or t.game.dock.available("record"):break
				await t.frames(1)
			t.mouse(gate,false)
			await t.frames(2)
		"response":await response(t,delay)
		_: t.expect(false,"No gesture for "+id)

static func test(t,id:String,delay:=0.):
	if t.errors:return
	await press(t,id,delay)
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

