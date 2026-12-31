extends RefCounted
## Shop growth and automation are earned on returns, not on the work order.
## Idle, running, paused and ready states retain exactly one ticket serial.
const Club=preload("res://shop/fix_club.gd")
const Home=preload("res://garage/home.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Book=preload("res://bench/casebook.gd")
const Parts=preload("res://bench/teardown.gd")
const Letters=preload("res://shop/letters.gd")
const Supply=preload("res://shop/supply.gd")
const Fit=preload("res://bench/service.gd")
const Pad=preload("res://bench/repair.gd")
const Catalog=preload("res://shop/catalog.gd")
const Fasteners=preload("res://bench/fasteners.gd")
const LEVELS=[0,6,38,84,184,265,385]
const NAMES=["Apprentice","Repairer","Technician","Specialist","Engineer","Inventor","Pine Street pro"]
const TIER_LEVEL=[1,2,3,5]
const COST=[0,3200,12500,38500]
const MACHINE=["Unclamp housing","Seat fasteners","Repeat a trained repair"]
const SECONDS=[6.,6.,19.]
const SAVE_VERSION=5
const PERKS=["Manual workbench","Restore the shop","Buy precision station","Fasteners in 4 seconds","Install dual arms","12-second robot repairs","8-second robot repairs"]
const TAGS=["OPEN","SEAT","REPAIR"]

static func duration(d:Dictionary,task:int)->float:
	var lv:=level(d)
	if task<2 and lv>=4:return 4.
	if task==2 and lv>=6:return 8. if lv>=7 else 12.
	return SECONDS[task]

static func label(d:Dictionary)->String:
	if not d.skill.cell: return "STANDBY"
	var c:Dictionary=d.skill.cell
	return ("PAUSED" if c.paused else TAGS[c.task])+"   #%03d"%c.serial

static func percent(d:Dictionary)->float:
	if not d.skill.cell: return 0.
	var c:Dictionary=d.skill.cell
	return clampf(100.*c.elapsed/c.duration,0.,100.)


static func fresh()->Dictionary:
	return {"xp":0,"mastered":{},"completed":{},"training":{},"cycles":0,"sort":false,
		"cell":{},"seen":{},"skipped":false,"visits":{}}

static func level(d:Dictionary)->int:
	var number:=1
	for i in LEVELS.size():
		if d.skill.xp>=LEVELS[i]: number=i+1
	return number

static func recipe(kind:String,n:int)->String:
	return kind+"-"+str(n)

static func cost(tier:int)->int:
	var sum_cost:=0
	for i in range(1,tier+1): sum_cost+=COST[i]
	return sum_cost

static func upgrade_error(d:Dictionary,target:int)->String:
	if d.phase=="ended": return "This lease has ended."
	if target not in [1,2,3] or d.home.tier+1!=target: return "The workshop has changed."
	if d.skill.cell: return "Clear the machine before a renovation."
	if level(d)<TIER_LEVEL[target]: return "Unlocks at level %d."%TIER_LEVEL[target]
	if d.cents<COST[target]: return "Save another $%.2f."%((COST[target]-d.cents)*.01)
	return ""

static func renovate(d:Dictionary,target:int)->String:
	var error:=upgrade_error(d,target)
	if error: return error
	d.home.tier=target
	d.cents-=COST[target]
	d.books.renovation+=COST[target]
	if target==1:
		d.skill.sort=true
		for j in d.jobs: j.tray=false
	return ""

static func bonus(j:Dictionary,score:int)->int:
	var c:Dictionary=j.repair.casefile
	return 3+int(score>=90)*2+int(score>=99)+int(c.variant in [5,6])*3+int(c.variant==7)+int(c.engineering)*2

# A perfect repair always keeps its tip. Standing rewards a timely follow-up,
# with a way to earn trust back after a late week.
static func standing(d:Dictionary,j:Dictionary,slip:Dictionary):
	var reliable:bool=not slip.late and slip.score>=95
	slip.regular=reliable and d.rep>=45 and d.skill.visits.get(j.name,0)>0
	if slip.regular:slip.xp+=1
	if reliable and d.tech:slip.reputation=mini(2,50-d.rep)

static func credit_standing(d:Dictionary,slip:Dictionary):
	var skill:Dictionary=d.skill
	# Older playtest runs can already have reached the zero floor.
	var unused:int=skill.get("floor_credit",maxi(0,5*d.books.late-50))
	skill.floor_credit=unused+maxi(0,-d.rep-slip.reputation)
	skill.restored=skill.get("restored",0)+maxi(0,slip.reputation)
	d.rep=clampi(d.rep+slip.reputation,0,50)

static func valid_standing(d:Dictionary)->bool:
	var penalties:int=5*d.books.late
	if d.version!=SAVE_VERSION:return d.rep==maxi(0,50-penalties)
	if not d.get("skill") is Dictionary:return false
	var restored:Variant=d.skill.get("restored",0)
	var extra:Variant=d.skill.get("floor_credit",maxi(0,penalties-50))
	if not restored is int or restored<0 or restored>2*(d.books.paid-d.books.late):return false
	if not extra is int or extra<0 or extra>maxi(0,penalties-50):return false
	return d.rep==50-penalties+extra+restored

static func award(d:Dictionary,j:Dictionary,slip:Dictionary):
	var c:Dictionary=j.repair.casefile
	var s:Dictionary=d.skill
	var reference:=recipe(j.kind,c.variant)
	var key:=Book.lesson_key(j.kind,c.variant)
	s.xp+=slip.xp
	s.completed[key]=s.completed.get(key,0)+1
	s.visits[j.name]=s.visits.get(j.name,0)+1
	if slip.score>=95 and not c.automation:
		s.mastered[reference]=true
		s.training[key]=true

static func trained(d:Dictionary,j:Dictionary)->bool:
	var idx:int=j.repair.casefile.variant
	return d.skill.training.has(Book.lesson_key(j.kind,idx))

static func task_error(d:Dictionary,j:Dictionary,task:int,started:=false)->String:
	if d.phase=="ended" or task not in [0,1,2]: return "Unavailable."
	if not started and d.skill.cell: return "Clear the machine first."
	if d.home.tier<2: return "Install the precision station."
	if not j or j.tray or j.ready or j.arrived: return "Use an unfinished repair from the shelf."
	var r:Dictionary=j.repair
	if not r.casefile.diagnosed: return "Measure and identify the fault by hand first."
	if task==1:
		if r.stage!="tighten" or not Parts.closed(r): return "Fit the housing at the hand bench first."
		return ""
	if r.stage!="loosen" or r.turns.count(2)!=4 or r.reopens>0: return "Use a newly diagnosed ticket with power isolated."
	if task==0: return ""
	if d.home.tier<3: return "Fit the robot arms first."
	if not trained(d,j): return "Train this procedure with a manual return at 95% or better."
	var hold:=Supply.reserved_error(d,j)
	if hold:return hold
	if Supply.missing(d,j): return "Collect the missing materials before loading."
	return ""

static func find_job(d:Dictionary,serial:int)->Dictionary:
	for j in d.jobs:
		if j.serial==serial: return j
	return {}

static func start(d:Dictionary,serial:int,task:int)->String:
	var j:=find_job(d,serial)
	if not j or d.carried!=j.id: return "Bring this repair from the shelf."
	var reason:=task_error(d,j,task)
	if reason: return reason
	d.carried=0
	d.skill.cell={"serial":serial,"task":task,"duration":duration(d,task),"elapsed":0.0,"paused":false}
	return ""

static func busy(d:Dictionary,j:Dictionary)->bool:
	return d.has("skill") and j and d.skill.cell.get("serial",-1)==j.serial

static func toggle(d:Dictionary,serial:int,cancel:bool)->String:
	if d.phase=="ended" or not d.skill.cell or d.skill.cell.serial!=serial: return "No matching job in the fixture."
	if cancel: d.skill.cell={}
	else: d.skill.cell.paused=not d.skill.cell.paused
	return ""

static func advance(d:Dictionary,dt:float)->String:
	if not d.has("skill") or not d.skill.cell or d.phase=="ended" or dt<=0 or not is_finite(dt): return ""
	var cell:Dictionary=d.skill.cell
	if cell.paused: return ""
	cell.elapsed=minf(cell.duration,cell.elapsed+dt)
	if cell.elapsed<cell.duration: return ""
	var j:=find_job(d,cell.serial)
	var task:int=cell.task
	var reason:=task_error(d,j,task,true)
	d.skill.cell={}
	if reason: return "Cycle stopped. "+reason
	var r:Dictionary=j.repair.duplicate(true)
	var stock:Dictionary=d.stock.duplicate()
	var result:=_process_job(r,stock,task)
	if result: return "Stopped. "+result
	var ok:=Pad.valid(r,d.layout) if j.kind=="pad" else Fit.valid(r)
	if not ok or not Parts.valid(r): return "Alignment check failed. Parts returned to your bay."
	j.repair=r
	# Keep the same inventory dictionary while another device is on the hand bench.
	d.stock.merge(stock,true)
	d.skill.cycles+=1
	return "Bay %02d ready. "%j.id+("Release the back at the bench." if task==0 else "Verify the repair by hand.")

static func _process_job(r:Dictionary,stock:Dictionary,task:int)->String:
	# Work on a private copy and commit only after validating assembly and stock.
	if task!=1:
		for i in 4:
			if not Fasteners.turn(r,i,-1,false,true)[0]: return "Retainer jam."
		if task==0: return ""
		var pad:bool=not r.has("kind")
		var result:Array
		if pad: result=Pad.apply(r,"rear","pick",false,true,"",100.,-1)
		else: result=Fit.apply(r,"rear","pick",false,true,"",100.,-1,stock)
		if not result[0]: return result[1]
		if r.casefile.variant==0:
			if pad:
				for move in [["plug","tweezers"],["lead","pick"]]:
					result=Pad.apply(r,move[0],move[1],false,true,"",100.,-1)
					if not result[0]: return result[1]
			else:
				for iteration in 40:
					if Fit.done(r): break
					var move:=Fit.current(r)
					result=Fit.apply(r,move[0],move[1],false,true,"",100.,-1,stock,100.)
					if not result[0]: return result[1]
		else:
			for action in Parts.required(r): r.teardown.work.append(action)
			if r.get("joint_mount",false):
				# The trained fixture replaces L1 and verifies its two pads.
				# The player must still test the complete device by hand.
				r.micro=Parts.Micro.fresh()
				r.micro.link="new"
				r.micro.joints=[Parts.Micro.SOUND,Parts.Micro.SOUND]
				r.micro.wear=[2,2]
				r.micro.verified=true
			if pad:
				r.connected=true
				r.routed=true
		if pad: result=Pad.apply(r,"cover","hand",false,true,"",100.,-1)
		else: result=Fit.apply(r,"cover","hand",false,true,"",100.,-1,stock)
		if not result[0]: return result[1]
		r.casefile.automation=true
	for i in 4:
		if r.turns[i]<2 and not Fasteners.turn(r,i,-1,false,true)[0]: return "Check the screws."
	return "" if r.stage=="test" else "Unable to seal the device."

static func valid(d:Dictionary)->bool:
	if not Home.valid(d.get("home")) or not d.get("skill") is Dictionary: return false
	var s:Dictionary=d.skill
	for field in ["seen","training","mastered","completed","visits","cell"]:
		if not s.get(field) is Dictionary: return false
	for field in ["xp","cycles"]:
		if not s.get(field) is int or s[field]<0: return false
	if not s.get("sort") is bool or not s.get("skipped") is bool: return false
	if d.home.tier==0 and s.sort: return false
	if s.xp<3*d.books.paid or s.xp>13*d.books.paid: return false
	if level(d)<TIER_LEVEL[d.home.tier] or not Club.valid(d,cost(d.home.tier)):return false
	if s.cell:
		var c:Dictionary=s.cell
		if not c.get("serial") is int or not c.get("elapsed") is float or not c.get("paused") is bool: return false
		if not c.get("task") is int or c.task not in [0,1,2] or not is_finite(c.elapsed): return false
		if not c.get("duration") is float or not is_finite(c.duration) or c.duration<duration(d,c.task):return false
		if c.duration not in ([8.,12.,19.] if c.task==2 else [4.,6.]):return false
		if c.elapsed<0 or c.elapsed>=c.duration or d.home.tier<2+int(c.task==2): return false
		var j:=find_job(d,c.serial)
		if not j or j.id==d.carried or j.tray or j.ready or j.repair.stage!=("tighten" if c.task==1 else "loosen"): return false
		if c.task==2 and not trained(d,j): return false
	var counted:=0
	for name in s.visits:
		if name not in Catalog.NEIGHBORS or not s.visits[name] is int or s.visits[name]<=0: return false
		counted+=s.visits[name]
	if counted!=d.books.paid: return false
	if not Letters.valid(d,s.get("postcard",{})):return false
	counted=0
	for topic in s.completed:
		if not topic is String or not (topic in Catalog.MODEL or (topic.ends_with("-seat") and topic.trim_suffix("-seat") in Catalog.MODEL) or topic in ["circuit1","circuit2","circuit3","circuit4","circuit5","circuit6"]): return false
		if not s.completed[topic] is int or s.completed[topic]<=0: return false
		counted+=s.completed[topic]
	for key in s.training:
		if not s.completed.has(key) or not s.training[key] is bool or not s.training[key]: return false
	for key in s.mastered:
		if not key is String or not s.mastered[key] is bool or not s.mastered[key]: return false
		var kind:=String(key).get_slice("-",0)
		var v:=int(String(key).get_slice("-",1))
		if not Catalog.MODEL.has(kind) or v not in range(8) or key!=recipe(kind,v) or not s.training.has(Book.lesson_key(kind,v)): return false
	for id in s.seen:
		if not id is String or not s.seen[id] is bool or id.length()>70: return false
	return counted==d.books.paid

