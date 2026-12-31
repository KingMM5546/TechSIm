extends RefCounted
## UI-only driver for private test fixtures.
const Parts=preload("res://lab/parts.gd")
const Commission=preload("res://lab/commission.gd")
static func point(t,p,id:String)->Vector2:
	var areas:Dictionary=p.targets()
	t.expect(areas.has(id),"design studio "+id)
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
const Gestures=preload("res://tests/live4_driver.gd")
const SAMPLES=[[0,0,0,0,0,1],[2,2,2,0,1,1],[3,2,2,3,2,3]]
static func uncover(t,p,slot:int,delay:=0.):
	await press(t,p,"slot"+str(slot),delay)
	for i in 5:
		if p.stage.rig.ready_to_change(slot) or t.errors:break
		await press(t,p,"handle",delay)
	t.expect(p.stage.rig.ready_to_change(slot),"clear seat "+str(slot))

static func refit(t,p,delay:=0.,leave_cooler:=false):
	for i in [1,4,2,0,5]:
		if i==5 and leave_cooler:continue
		if i in p.stage.rig.out:
			await press(t,p,"well"+str(i),delay)
			t.expect(i not in p.stage.rig.out,"refit "+str(i))

static func select(t,p,slot:int,index:int,delay:=0.):
	await uncover(t,p,slot,delay)
	await press(t,p,"pick"+str(index),delay)
	t.expect(p.record.draft.parts[slot]==index,"part selected")

static func prepare(t,p,id:String,delay:=0.):
	if t.errors:return
	if p.tab!="tests":await press(t,p,"tests",delay)
	await press(t,p,id,delay)
	await refit(t,p,delay,id=="heat")
	match id:
		"heat":
			if p.probe!=0:
				if 5 not in p.stage.rig.out:await press(t,p,"handle",delay)
				await press(t,p,"sensor0",delay)
			await refit(t,p,delay)
		"noise":
			var start:=Vector2(p.MIC_START+(p.mic-2)*p.MIC_LENGTH/12.,475.)
			var stop:=Vector2(p.MIC_START+p.MIC_LENGTH*8./12.,475.)
			await Gestures.path(t,[start,stop],delay)
		"speed":
			var knob:Vector2=p.DIAL
			await Gestures.path(t,[knob,knob+Vector2(7.*(15.-p.minutes),0.)],delay)
	t.expect(p.calibration()=="" and not p.stage.rig.out,"reference condition "+id)

static func until_done(t,p):
	for i in 390:
		if t.errors or not p.running:return
		await t.frames(1)
	t.expect(false,"workload ended")

static func test(t,p,id:String,delay:=0.):
	if t.errors:return
	await prepare(t,p,id,delay)
	await press(t,p,"run",delay)
	t.expect(p.running,"started "+id)
	await until_done(t,p)
	if not p.known(id):print("Incomplete ",id," reason ",p.note," record ",p.record)
	t.expect(p.known(id),"recorded "+id)

static func solve(t,p,delay:=0.):
	if t.errors:return
	var plan:Array=SAMPLES[p.brief_index]
	for slot in plan.size():
		if p.record.draft.parts[slot]!=plan[slot]:
			await select(t,p,slot,plan[slot],delay)
	t.expect(not Commission.blocked(p.record),"compatible PC")
	for id in Commission.TESTS:
		if not p.known(id):await test(t,p,id,delay)
	t.expect(Commission.missing(p.record)=="","design meets brief")

static func submit(t,p,delay:=0.):
	await press(t,p,"submit",delay)
	await press(t,p,"confirm",delay)

