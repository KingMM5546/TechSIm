extends RefCounted
## A single physical service cell. Ownership transfers at one boundary.
## Unused packs live in hold, separate from the hand bench, until returned.
const Catalog=preload("res://shop/catalog.gd")
const Gear=preload("res://shop/equipment.gd")
const Pad=preload("res://bench/repair.gd")
const Fit=preload("res://bench/service.gd")
const PHASES=["Transfer","Open","Service","Fasten","Test","Return"]
const DURATION=[2.5,4.,5.,4.,4.,2.5]
const BASE=["UP30","UP04","UP21","UP25"]
const PROBLEMS=["Emergency stop","Guard open","Ground lost","Check tray ID","Test failed","Inspect alignment","Program mismatch"]

static func fresh()->Dictionary:
	return {"job":0,"program":"","queue":[],"phase":0,"elapsed":0.0,"mode":"idle",
		"reason":"","guard":true,"ground":true,"scan":true,"hold":{},"cycles":0,
		"trained":[],"review":false,"notice":"","route":false}

static func status(d:Dictionary)->String:
	return d.cell.mode if Gear.installed(d,"UP30") else "locked"

static func qualified(d:Dictionary,kind:String)->String:
	if kind not in Catalog.MODEL: return "Unknown device revision."
	for id in BASE:
		if not Gear.installed(d,id): return "Install "+Gear.LIST[id][0]+"."
	if kind!="pad" and not Gear.installed(d,"UP31"): return "Install the guarded line for larger devices."
	if kind not in d.cell.trained: return "Deliver a manually verified Perfect "+Catalog.MODEL[kind]+" first."
	return ""

static func train(d:Dictionary,j:Dictionary):
	var kind:=Catalog.kind(j.id)
	if j.slip.score>=99 and kind not in d.cell.trained:
		d.cell.trained.append(kind)

static func eligible(d:Dictionary,id:int,program:String,queued:=false)->String:
	if not id in range(1,d.jobs.size()+1): return "Choose a valid ticket."
	var j:Dictionary=d.jobs[id-1]
	if program!=Catalog.kind(id): return "Tray and program do not match."
	if j.paid or j.ready or j.tray or j.arrived or j.repair.stage!="diagnose" or j.repair!=_blank(program):
		return "Use a stored, unopened job. Keep rework at the hand bench."
	if d.carried==id and queued: return "Store it first."
	if d.carried!=id and not Gear.installed(d,"UP26"): return "Bring the ticket from the shelf or install the tray rover."
	var issue:=qualified(d,program)
	if issue: return issue
	if queued and not Gear.installed(d,"UP38"): return "Install the scheduler before queuing jobs."
	return ""

static func _blank(kind:String)->Dictionary:
	return Pad.fresh() if kind=="pad" else Fit.fresh(kind)

static func enqueue(d:Dictionary,id:int)->String:
	if id==d.cell.job or id in d.cell.queue: return "This job already has a cell assignment."
	var issue:=eligible(d,id,Catalog.kind(id),true)
	if issue: return issue
	d.cell.queue.append(id)
	d.cell.notice=""
	return ""

static func start(d:Dictionary,id:int,program:String)->String:
	var c:Dictionary=d.cell
	if c.job: return "Clear the current fixture first."
	var issue:=eligible(d,id,program)
	if issue: return issue
	if not c.guard or not c.ground or not c.scan: return "Close the guard, verify ground and scan the tray."
	for k in Catalog.KIT[program]:
		if d.stock[k]<1: return "Order "+Catalog.TITLE[k]+" at the phone."
	for k in Catalog.KIT[program]:
		d.stock[k]-=1
		c.hold[k]=1
	if d.carried==id: d.carried=0
	c.job=id
	c.queue.erase(id)
	c.program=program
	c.mode="running"
	c.reason=""
	c.phase=0
	c.elapsed=0.0
	c.review=false
	c.notice=""
	return ""

static func pause(c:Dictionary,reason:String):
	if c.mode=="running":
		c.mode="stopped"
		c.reason=reason

static func command(d:Dictionary,action:String,id:=0,program:="")->String:
	if d.books.ended: return "This shop has closed."
	if not Gear.installed(d,"UP30"): return "Open the second bay first."
	var c:Dictionary=d.cell
	match action:
		"start": return start(d,id,program)
		"queue": return enqueue(d,id)
		"unqueue":
			if id not in c.queue: return "No matching queued ticket."
			c.queue.erase(id)
			c.notice=""
		"guard","ground","scan":
			c[action]=not c[action]
			if not c[action]: pause(c,{"guard":"Guard open","ground":"Ground lost","scan":"Check tray ID"}[action])
		"stop":
			if c.mode!="running": return "The line is already stopped."
			pause(c,"Emergency stop")
		"review":
			if c.mode!="stopped" or c.reason not in ["Test failed","Inspect alignment"]: return "No inspection pending."
			c.review=true
		"resume":
			if c.mode!="stopped": return "Stop the machine before restarting."
			if not c.guard or not c.ground or not c.scan: return "Close the guard, verify ground and scan the tray."
			if c.reason in ["Test failed","Inspect alignment"] and not c.review: return "Inspect the flagged fit first or recover the tray."
			if c.program!=Catalog.kind(c.job): return "Program mismatch. Recover the tray."
			c.mode="running"
			c.reason=""
		"recover":
			if c.mode not in ["stopped","ready"]: return "Stop the machine before taking a tray."
			if c.guard: return "Open the stopped guard first."
			if d.carried or d.mail.held: return "Store the device in hand first."
			d.carried=c.job
			_release(d)
		"store":
			if c.mode!="ready": return "Finish verification before shelving."
			if not c.guard or not c.ground or not c.scan: return "Close the guard, verify ground and scan the tray."
			if not Gear.installed(d,"UP26"): return "Unload by hand or install the tray rover."
			_store(d)
		"route":
			if not Gear.installed(d,"UP26"): return "Install the tray rover first."
			c.route=not c.route
		_: return "Unknown line command."
	return ""

static func _release(d:Dictionary):
	var c:Dictionary=d.cell
	for k in c.hold: d.stock[k]+=c.hold[k]
	for key in ["job","mode","phase","program","reason","elapsed","hold","review"]:
		c[key]=fresh()[key]

static func _store(d:Dictionary):
	var c:Dictionary=d.cell
	var j:Dictionary=d.jobs[c.job-1]
	# Same completion boundary as hand shelving. No credit until ordinary pickup.
	j.ready=true
	j.late=d.day>j.get("due",j.day) or (d.day==j.get("due",j.day) and d.tech and d.time>=1500.)
	j.arrival=d.elapsed+d.delays[j.id-1]
	c.notice="#%03d ready. Owner notified."%c.job
	_release(d)

static func duration(d:Dictionary)->float:
	var amount:float=DURATION[d.cell.phase]
	if Gear.installed(d,"UP36") and d.cell.phase in [2,3]: amount*=.7
	if Gear.installed(d,"UP09") and d.cell.phase==4: amount*=.7
	return amount

static func advance(d:Dictionary,delta:float)->bool:
	var c:Dictionary=d.cell
	if d.books.ended: return false
	if c.mode=="idle":
		if not c.queue: return false
		var id:int=c.queue[0]
		var msg:=start(d,id,Catalog.kind(id))
		if msg and c.notice==msg: return false
		c.notice=msg
		return true
	if c.mode!="running": return false
	if c.program!=Catalog.kind(c.job) or not c.guard or not c.ground or not c.scan:
		pause(c,"Program mismatch")
		return true
	c.elapsed+=delta
	if c.elapsed<duration(d): return false
	c.elapsed=0.0
	# A known repeat interval makes intervention reproducible after a reload.
	if not c.review and (c.cycles+1)%5==0 and c.phase==(2 if Gear.installed(d,"UP37") else 4):
		pause(c,"Inspect alignment" if c.phase==2 else "Test failed")
		return true
	if not _phase(d):
		pause(c,"Program mismatch")
		return true
	if c.phase==5:
		c.mode="ready"
		c.cycles+=1
		c.notice="#%03d passed. Open the guard and unload."%c.job
		if c.route and Gear.installed(d,"UP26"): _store(d)
	else: c.phase+=1
	return true

# Operate on a copy until a complete phase passes the same action rules as
# the manual bench. An interruption returns the last committed state.
static func _phase(d:Dictionary)->bool:
	var c:Dictionary=d.cell
	var job:Dictionary=d.jobs[c.job-1]
	var r:Dictionary=job.repair.duplicate(true)
	var stock:Dictionary=c.hold.duplicate()
	var steps:=[]
	var wide:bool=c.program!="pad"
	match c.phase:
		1:
			steps.append(["power","hand"])
			if wide: steps.append(["isolate","hand"])
			for i in 4: steps.append(["screw"+str(i),"driver"])
			steps.append(["rear","pick"])
		2:
			steps=Fit.STEPS[c.program] if wide else [["plug","tweezers"],["lead","pick"]]
		3:
			steps.append(["cover","hand"])
			for i in 4: steps.append(["screw"+str(i),"driver"])
		4:
			if wide: steps.append(["isolate","hand"])
			steps.append(["power","hand"])
			for test in (Fit.CHECKS if wide else Pad.CHECKS): steps.append([test,"hand"])
		5: return r.tested and r.checks.size()==(2 if wide else 5)
	for step in steps:
		var id:String=step[0]
		var index:=int(id.right(1)) if id.begins_with("screw") else -1
		var result:Array=Fit.apply(r,id,step[1],true,true,"jack",38.,index,stock,42.) if wide else Pad.apply(r,id,step[1],true,true,"socket",38.,index)
		if not result[0]: return false
	if not (Fit.valid(r) if wide else Pad.valid(r,d.layout)): return false
	if c.phase==4 and not r.tested: return false
	job.repair=r
	c.hold=stock
	return true

static func valid(d:Dictionary)->bool:
	var c:Variant=d.get("cell")
	if not c is Dictionary or not c.has_all(fresh().keys()): return false
	for k in ["guard","ground","scan","review","route"]:
		if not c[k] is bool: return false
	for k in ["job","cycles","phase"]:
		if not c[k] is int or c[k]<0: return false
	if not c.queue is Array or not c.trained is Array or not c.hold is Dictionary: return false
	if not c.notice is String or not c.reason is String or not c.program is String: return false
	if c.mode not in ["idle","running","ready","stopped"] or not c.elapsed is float or not is_finite(c.elapsed): return false
	if c.phase>=PHASES.size() or c.elapsed<0 or c.elapsed>DURATION[c.phase]: return false
	for kind in c.trained:
		if kind not in Catalog.MODEL or c.trained.count(kind)!=1: return false
	for id in c.queue:
		if not id is int or c.queue.count(id)!=1 or id==c.job or eligible(d,id,Catalog.kind(id),true): return false
	if c.route and not Gear.installed(d,"UP26"): return false
	if c.mode=="idle": return c.job==0 and not c.hold and c.program=="" and c.phase==0 and c.elapsed==0.
	if c.job<1 or c.job>d.jobs.size() or c.job==d.carried or c.program!=Catalog.kind(c.job) or qualified(d,c.program): return false
	var j:Dictionary=d.jobs[c.job-1]
	if j.paid or j.ready or j.tray or j.arrival>=0: return false
	if c.mode=="running" and (not c.guard or not c.ground or not c.scan): return false
	if c.mode=="stopped" and c.reason not in PROBLEMS: return false
	if c.mode=="ready" and c.phase!=5: return false
	if j.repair.stage!=["diagnose","diagnose","inside","inside","test","test"][c.phase]: return false
	if j.repair.tested!=(c.phase==5): return false
	if c.hold.size()!=Catalog.KIT[c.program].size(): return false
	for key in Catalog.KIT[c.program]:
		if c.hold.get(key)!=(1 if c.phase<=2 else 0): return false
	return true
