extends RefCounted
## The helper reaches only on-screen targets. No simulation state is written.
const Sim=preload("res://bench/micro.gd")
const Gestures=preload("res://tests/live4_driver.gd")

static func point(t,p,id:String)->Vector2:
	var areas:Dictionary=p.targets()
	t.expect(areas.has(id),"micro control "+id)
	return areas[id].get_center() if areas.has(id) else Vector2.ZERO

static func press(t,p,id:String,delay:=0.):
	if t.errors:return
	var at:=point(t,p,id)
	t.motion(at)
	if delay>0.:await t.frames(maxi(1,roundi(delay*30.)))
	t.mouse(at,true)
	if delay>0.:await t.frames(2)
	t.mouse(at,false)
	await t.frames(2)

static func drag(t,p,a:String,b:String,delay:=0.):
	var start:=point(t,p,a)
	var end:=point(t,p,b)
	await Gestures.path(t,[start,start.lerp(end,.5)+Vector2(0,-28.),end],delay)

static func heat(t,p,idx:int,release:=66.):
	if t.errors:return
	var target:=point(t,p,"a" if idx==0 else "b")
	t.motion(target)
	t.mouse(target,true)
	var action:String=p.tool
	var ready:bool=p.holding>=0
	for i in 330:
		if p.energy>=release or p.holding<0 or t.errors:break
		await t.frames(1)
	if ready and p.holding<0 and p.energy<release and release<=100.:
		print("Interrupted ",action," at ",p.energy," cursor ",p.pointer," result ",p.note)
	t.mouse(target,false)
	if p.assist and p.holding>=0:
		t.mouse(target,true)
		t.mouse(target,false)
	await t.frames(3)

static func solve(t,p,delay:=0.):
	if t.errors:return
	var m:Dictionary=p.m
	if p.tips:await press(t,p,"tips",delay)
	for id in Sim.SETUP:
		if not m[id]:await press(t,p,id,delay)
	for i in 10:
		if t.errors or p.drive==4:break
		await press(t,p,"plus" if p.drive<4 else "minus")
	await press(t,p,"wick",delay)
	for idx in 2:
		if m.joints[idx] in [Sim.ORIGINAL,Sim.COLD,Sim.BRIDGE]:
			await heat(t,p,idx)
			t.expect(m.joints[idx]==Sim.BARE,"wick "+str(idx))
	if m.link!="new":
		await press(t,p,"tweezers",delay)
		if m.link=="original":await drag(t,p,"board","tray",delay)
		t.expect(m.link=="empty","remove old link")
		await drag(t,p,"tray","board",delay)
		t.expect(m.link=="new","seat new link")
	await press(t,p,"flux",delay)
	for idx in 2:
		if m.joints[idx]==Sim.BARE and not m.flux[idx]:
			await press(t,p,"a" if idx==0 else "b",delay)
	await press(t,p,"solder",delay)
	for idx in 2:
		if m.joints[idx]==Sim.BARE:
			await heat(t,p,idx)
			t.expect(m.joints[idx]==Sim.SOUND,"joint "+str(idx))
	await press(t,p,"check",delay)
	await press(t,p,"a",delay)
	await press(t,p,"b",delay)
	t.expect(Sim.complete(m),"meter verifies link")

