extends RefCounted
## One run of the house and garage. Commands return an empty string on success.
## The door drives the calendar. Waiting for the next neighbor is optional.
const Career=preload("res://campaign/firm.gd")
const Catalog = preload("res://shop/catalog.gd")
const Route = preload("res://shop/route.gd")
const Lines = preload("res://audio/dialogue.gd")
const Supply = preload("res://shop/supply.gd")
const Price = preload("res://shop/pricing.gd")
const Service = preload("res://bench/service.gd")
const Repair = preload("res://bench/repair.gd")
const Journal = preload("res://shop/journal.gd")
const Rewards=preload("res://shop/rewards.gd")
const Merits=preload("res://shop/merits.gd")
const FORMAT := 4
const Designs=preload("res://shop/designs.gd")
const Growth=preload("res://shop/workshop.gd")
const Dispatch=preload("res://shop/dispatch.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Parts=preload("res://bench/teardown.gd")
const DEFAULT_PATH := "user://home.save"
const DAY_SECONDS := Route.DAY_SECONDS
const SLOTS := Route.BAYS
var data:Dictionary={}
var save_path:=DEFAULT_PATH
var recovered:=false
var events:Array=[]
var achievements:=preload("res://shop/achievements.gd").new()
var _bonuses:=[]
var _journal:=Journal.new()

func open_achievements(fixture:bool)->String:
	return achievements.open(fixture)

func milestone(event:String,detail:int=-1)->bool:
	return Merits.event(data,event,detail)

func pop_bonuses()->Array:
	var list:=_bonuses.duplicate(true)
	_bonuses.clear()
	return list

func begin(tech:bool,layout:Dictionary,seed_value:int=0,workshop:bool=false,career:bool=false) -> String:
	if not Repair.valid_layout(layout): return "Check the tool drawer before opening."
	data={
		"version":FORMAT, "tech":tech, "day":1, "phase":"morning", "story":false,
		"seed_value":seed_value if seed_value else randi(), "time":0.0, "serial":1,
		"cursor":0, "queue":[], "visits":[], "pickups":[], "jobs":[], "carried":0,
		"layout":layout.duplicate(true), "powered":false, "gear":{"inputs":true},
		"stock":Catalog.INITIAL.duplicate(), "orders":[], "bought":{}, "used":Catalog.blank(),
		"cents":Route.OPENING, "rep":50, "books":Route.clean_ledger(),
		"week_start":Route.clean_ledger(), "day_start":Route.clean_ledger(),
		"last_week":{}, "last":{}, "counts":{}, "paid_through":0, "helped":{}
	}
	if workshop:
		data.version=Growth.SAVE_VERSION
		data.home=Growth.Home.fresh()
		data.skill=Growth.fresh()
		data.designs=Designs.fresh()
		if career:Career.join(data)
	events.clear()
	_bonuses.clear()
	recovered=false
	return ""

func closed() -> bool:
	return data.phase!="open"

func due_day() -> int:
	return Route.week(data.day)*Route.WEEK

func rent_due() -> bool:
	return data.paid_through<due_day() and data.day==due_day() and data.phase!="ended"

func rent_remaining() -> int:
	return maxi(0,Route.BILL-data.cents)

func daily() -> Dictionary:
	var summary:=Route.delta(data,data.day_start)
	if data.has("skill"):summary.bonus=Rewards.delta(data,"day_start")
	return summary

func weekly() -> Dictionary:
	var summary:=Route.delta(data,data.week_start)
	if data.has("skill"):summary.bonus=Rewards.delta(data,"week_start")
	return summary

func slots_free() -> int:
	return SLOTS-data.jobs.size()

func job(id:int) -> Dictionary:
	if id==0: return {}
	for j in data.jobs:
		if j.id==id: return j
	return {}

func serial(number:int) -> Dictionary:
	for j in data.jobs:
		if j.serial==number: return j
	return {}

func clock_minute() -> int:
	if data.phase=="closed": return 1080
	if data.phase=="morning": return 525
	if data.tech: return 540+floori(minf(1.,data.time/DAY_SECONDS)*480.)
	return 540+floori(minf(1.,data.time/1200.)*415.)

func clock_text() -> String:
	if data.phase=="closed": return "Closed"
	if data.phase=="morning": return "Morning"
	if not data.tech: return "Open"
	var minutes:=clock_minute()
	var hour:=floori(minutes/60.)
	return "%d:%02d %s"%[(hour+11)%12+1,minutes%60,"PM" if hour>=12 else "AM"]

func open() -> String:
	if data.phase!="morning": return "You’re already open." if not closed() else "Start a new morning first."
	data.phase="open"
	data.story=true
	var delay:=3.75
	for j in data.jobs:
		if j.ready and j.collect_on<=data.day and not Dispatch.reserved(data,j):
			j.arrival=delay
			delay+=7.0
	data.visits=Route.new_day(data)
	data.cursor+=Dispatch.count(data.visits)
	return ""

func pop_events() -> Array:
	var found:=events.duplicate()
	events.clear()
	return found

func tick(delta:float) -> String:
	if not is_finite(delta) or delta<0: return "Check the clock."
	if closed(): return ""
	var before:float=data.time
	data.time=minf(8640000.,data.time+delta)
	for v in data.visits:
		if v.at>data.time: break
		if v.name not in data.queue:
			data.queue.append(v.name)
			events.append({"type":"visit","name":v.name})
	var available:=[]
	for j in data.jobs:
		if not j.arrived and j.arrival>=0 and j.arrival<=data.time:
			available.append(j)
	available.sort_custom(func(a,b):return a.arrival<b.arrival or (a.arrival==b.arrival and a.id<b.id))
	for j in available:
		j.arrived=true
		data.pickups.append({"id":j.id,"name":j.name})
		events.append({"type":"pickup","name":j.name})
	if data.tech and before<DAY_SECONDS and data.time>=DAY_SECONDS: events.append({"type":"hours"})
	return ""

func next_arrival()->Dictionary:
	var intake:=INF
	var pickup:=INF
	for v in data.visits:
		if not data.queue.has(v.name):
			intake=minf(intake,v.at-data.time)
	for j in data.jobs:
		if not j.arrived and j.arrival>=0:
			pickup=minf(pickup,j.arrival-data.time)
	var delay:=minf(intake,pickup)
	var at_pickup:=pickup<intake or (is_equal_approx(pickup,intake) and slots_free()==0)
	return {"eta":delay,"station":"pickup" if at_pickup else "intake"}

func next_eta() -> float:
	return next_arrival().eta

func wait_for_next() -> String:
	if closed(): return "Open for business first."
	var next:=next_eta()
	if not is_finite(next): return "Everyone has arrived."
	return tick(maxf(0,next)+.001)

func offer() -> Dictionary:
	return {} if data.queue.is_empty() else data.visits.front()

func decline() -> String:
	if closed() or data.queue.is_empty(): return "No one’s waiting to drop off a device."
	data.visits.pop_front()
	data.queue.pop_front()
	return ""

func waiting()->Array:
	return Dispatch.flatten(data,slots_free())

func _issue(v:Dictionary):
	var bay:=1
	while job(bay): bay+=1
	var r:=Repair.fresh() if v.kind=="pad" else Service.fresh(v.kind)
	var j:={"id":bay,"bay":bay,"serial":data.serial,"name":v.name,"kind":v.kind,"day":data.day,
		"quote":Catalog.QUOTES[v.kind], "due":data.day+int(not v.same),"same":v.same,
		"repair":r, "tray":true, "ready":false, "late":false, "loan":"",
		"collect_on":0, "arrival":-1.0, "arrived":false}
	if data.has("skill"):
		j.group=v.group
		j.tray=not data.skill.sort
		var first:bool=v.group==1
		r.casefile=Diagnosis.fresh(v.variant,data.tech,first and not data.skill.skipped,data.serial)
		r.teardown=Parts.fresh(v.kind)
		if data.tech and v.variant in [3,5]:r.joint_mount=true
		Rewards.issue(data,j)
	data.jobs.append(j)
	data.serial+=1

func accept(pair:=false,second_only:=false) -> String:
	if closed() or data.queue.is_empty(): return "No one’s waiting to drop off a device."
	var v:=offer()
	if pair and second_only or (pair or second_only) and not v.get("extra",{}): return "That visit has changed."
	if slots_free()<1+int(pair): return "There isn’t enough shelf space. Return a repair to free a bay."
	_issue(v.extra if second_only else v)
	if pair: _issue(v.extra)
	data.visits.pop_front()
	data.queue.pop_front()
	return ""

func accept_all() -> String:
	if data.queue.is_empty() or slots_free()==0 or closed(): return accept()
	while data.queue and slots_free()>0:
		var pair:bool=slots_free()>=2 and not offer().get("extra",{}).is_empty()
		var error:=accept(pair)
		if error: return error
	return ""

func tray_count() -> int:
	return data.jobs.filter(func(j):return j.tray).size()

func batch() -> String:
	if data.phase=="ended": return "This lease has ended."
	if not tray_count(): return "The tray is empty."
	for j in data.jobs: j.tray=false
	return ""

func take(id:int) -> String:
	if data.phase=="ended": return "This lease has ended."
	var j:=job(id)
	if j.is_empty(): return "This bay is empty."
	if Growth.busy(data,j): return "At the upgrade station. Stop the cycle there first."
	if data.carried==id: return "You’re already carrying that device."
	if data.carried:
		var failure:=store_device()
		if failure: return failure
	if tray_count(): batch()
	data.carried=id
	return ""

func commit_repair() -> String:
	var j:=job(data.carried)
	if j.is_empty(): return "Take a device off the shelf first."
	if not Journal.repair_ok(j,data.layout): return "Check the loose parts and screws."
	if not j.repair.tested:
		j.ready=false
		j.late=false
		if not j.arrived:
			# A family may have two ready devices but only one appointment.
			# Reopening the lead ticket keeps the other device scheduled.
			if j.arrival>data.time and not closed():
				for sibling in data.jobs:
					if sibling.name!=j.name or sibling.serial==j.serial:continue
					if sibling.ready and sibling.collect_on>0 and sibling.collect_on<=data.day and sibling.arrival<0.:
						sibling.arrival=j.arrival
						break
			j.arrival=-1.
			j.collect_on=0
	return ""

func past_due(day:int)->bool:
	return data.tech and (day<data.day or (day==data.day and (data.time>=DAY_SECONDS or data.phase=="closed")))

func late(j:Dictionary) -> bool:
	return j.late if j.ready else past_due(j.due)

func late_offer(item:Dictionary)->bool:
	return past_due(data.day+int(not item.same))

func store_device() -> String:
	if data.phase=="ended": return "This lease has ended."
	var err:=commit_repair()
	if err: return err
	var j:=job(data.carried)
	data.carried=0
	if j.repair.tested and not j.ready:
		j.late=late(j)
		j.ready=true
		# Remember the job only while every step had to take place at home.
		if (data.has("career") and data.career.deeds==0 and j.day==1
				and j.get("group",0)==1 and j.kind=="pad" and j.name=="Maya"):
			data.career.first_controller=true
		if data.has("skill"):
			var payment:=Rewards.notify(data,j,receipt(j.id))
			if payment:_bonuses.append(payment)
			Merits.notify(data)
		if not j.arrived:
			# Before opening, today is still available. The open() schedule
			# assigns the arrival time. Sunday is pickup day for all tickets.
			var morning:bool=data.phase=="morning"
			var today:bool=data.phase!="closed" and (j.same or data.day%Route.WEEK==0 or (morning and j.due<=data.day))
			j.collect_on=data.day+int(not today)
			j.arrival=(data.time+8.+j.id) if today and not morning and not Dispatch.reserved(data,j) else -1.
	return ""

func receipt(id:int) -> Dictionary:
	var j:=job(id)
	if not j or not j.repair.tested: return {}
	var checks:Array=j.repair.checks
	var pad:bool=j.kind=="pad"
	var complete:=checks.has("load")
	if pad: complete=["left","right","dpad","buttons"].all(func(k):return k in checks)
	var signal_ok:=checks.has("led" if pad else "signal")
	var care:=20 if j.repair.routed else 4
	var verification:=2+int(complete)*7+int(signal_ok)
	var casework:=Diagnosis.has(j.repair)
	var faults:int=j.repair.casefile.mistakes if casework else 0
	var lost:=mini(24,faults*(9 if data.tech else 3))
	var slip:=Price.result(70+care+verification-lost,j.quote,late(j))
	var hire:=Supply.RENTAL if j.loan=="collected" else 0
	slip.merge({"name":j.name,"kind":j.kind,"quote":j.quote,"day":data.day,"id":j.id,
		"serial":j.serial,"connection":40-lost,"reassembly":30,"care":care,"verification":verification,
		"routed":j.repair.routed,"checked":complete,"led":signal_ok,"hire":hire})
	slip.total-=hire
	if casework:
		# Cap optional rework on a financed ticket after its essential kit.
		# A badly handled repair can still net zero. This only changes which
		# cost absorbs the final cents, never the take-home amount.
		var first:=maxi(100,Supply.tab(data)) if data.get("kit_serial",0)==j.serial else 100
		slip.materials=mini(maxi(0,slip.total-first),Parts.cost(j.repair))
		slip.total-=slip.materials
		slip.variant=j.repair.casefile.variant
		slip.xp=Growth.bonus(j,slip.score)
		Growth.standing(data,j,slip)
		slip.mistakes=faults
		slip.automated=j.repair.casefile.automation
		slip.trained=slip.score>=95 and not slip.automated and not Growth.trained(data,j)
		slip.training_xp=int(slip.trained and j.has("bonus_mask"))
		slip.xp+=slip.training_xp
		Rewards.describe(j,slip)
		if data.has("career"):slip.sponsor=Career.Streets.featured(data,j,slip)
		slip.voice=Lines.choose(data,j.name,2 if slip.score>=95 else 3,j.serial)
		slip.response=Lines.line(j.name,slip.voice)
	slip.repaid=mini(slip.total,Supply.tab(data))
	slip.total-=slip.repaid
	if not casework and slip.score>=95: slip.response=Lines.line(j.name,2)
	return slip

func pay() -> String:
	if closed() or data.pickups.is_empty(): return "No one’s waiting for pickup."
	var first:Dictionary=data.pickups.front()
	if data.carried!=first.id: return "Take %s’s device from bay %d first."%[first.name,first.id]
	var j:=job(data.carried)
	if not j.ready or not j.repair.tested or not Journal.repair_ok(j,data.layout):
		return "Retest and shelve this device before returning it."
	var slip:=receipt(j.id)
	if not Supply.devices(data,j).has(Catalog.TESTER[j.kind]): return "Connect the right tester first."
	data.last=slip
	data.cents+=slip.total
	if data.has("skill"):Growth.credit_standing(data,slip)
	else:data.rep=maxi(0,data.rep+slip.reputation)
	data.books.service+=slip.fee
	data.books.tips+=slip.tip
	data.books.hire+=slip.hire
	if data.has("skill"):
		data.books.bench+=slip.materials
		Growth.award(data,j,slip)
		Growth.Club.collect(data,j,slip)
	data.books.repaid+=slip.repaid
	if data.get("kit_serial",0)==j.serial or not Supply.tab(data):data.erase("kit_serial")
	data.books.paid+=1
	if data.has("career"):Career.charge(data,j,slip)
	data.books.late+=int(slip.late)
	data.counts[j.kind]=data.counts.get(j.kind,0)+1
	for key in Service.consumed(j.repair): data.used[key]+=1
	if data.has("skill"):
		Rewards.settle(data,j)
		Merits.paid(data,j,slip)
	data.jobs.erase(j)
	data.carried=0
	data.pickups.pop_front()
	# Two tickets may share an owner. Stagger the second claim so the street
	# never has to show the same person at two counters simultaneously.
	for later in data.jobs:
		if later.name==j.name and later.ready and later.collect_on<=data.day and later.arrival<0:
			later.arrival=data.time+17.
			break
	return ""

func equipment(id:int) -> Dictionary:
	return Supply.devices(data,job(id))

func order(cart:Dictionary,rush:bool) -> String:
	return Supply.order(data,cart,rush)

func emergency_order(terms:Dictionary) -> String:
	return Supply.express(data,job(data.carried),terms)

func rent_tester(id:int,reference:=false) -> String:
	return Supply.rent_for(data,job(id),reference)

func collect() -> String:
	return Supply.collect(data)

func equip_driver(powered:bool) -> String:
	if data.phase=="ended": return "This lease has ended."
	if powered and not data.gear.has("driver"): return "Order the electric driver and collect it from Kit first."
	if data.powered==powered: return "That driver is already fitted."
	data.powered=powered
	Merits.equip(data)
	return ""

func shortage(id:int) -> Array:
	var j:=job(id)
	return Supply.missing(data,j) if j else []

# Select a bench ticket using the same stock rules as the phone, arms
# and hand bench. Fulfil a financed job first when its tester is ready.
func bench_candidate()->Dictionary:
	var held:=Supply.reserved(data)
	if held and _can_work(held):return held
	for j in data.jobs:
		if _can_work(j):return j
	return {}

func _can_work(j:Dictionary)->bool:
	if j.ready or Growth.busy(data,j) or not equipment(j.id).has(Catalog.TESTER[j.kind]):return false
	if not j.repair.get("casefile",{}).get("diagnosed",false):return true
	return shortage(j.id).is_empty() and not kit_guard(j.id)

# Protect the last workable set of parts. A player can still take any
# ticket to the phone, switch to another complete kit, or make a return.
func kit_guard(id:int) -> String:
	if Supply.tab(data)==0:return ""
	var ticket:=job(id)
	if not ticket:return ""
	var hold:=Supply.reserved_error(data,ticket)
	if hold:return hold
	if shortage(id).is_empty():return ""
	if Supply.manifest(data): return "Collect your parcel before using more parts."
	for j in data.jobs:
		if j.arrived and j.ready: return "Return "+j.name+"’s repair to pay down Kit’s tab."
	for j in data.jobs:
		if not j.ready and shortage(j.id).is_empty():
			return "Finish "+j.name+"’s repair first. Kit’s tab covers one full kit."
	if Supply.express_quote(data,ticket):return ""
	# A separate cash purchase can still be made while a tab is open.
	var cart:={}
	for key in shortage(id):cart[key]=cart.get(key,0)+1
	if not Supply.check(data,cart,true) or (not rent_due() and not Supply.check(data,cart,false)):return ""
	for other in data.jobs:
		if other.ready:return "Wait for "+other.name+" to collect the finished repair."
		if Supply.express_quote(data,other):return "Take "+other.name+"’s repair to Kit for missing supplies."
	if data.visits:return "Shelve this repair and meet the next neighbor."
	if data.orders:return "Shelve this repair. Kit has a delivery coming tomorrow."
	return "Shelve this repair. Take another ticket tomorrow to pay down Kit’s tab."

func pay_rent() -> String:
	if not rent_due() or closed(): return "No payment is due right now."
	if rent_remaining()>0: return "Another %s is needed for this week."%Route.cash(rent_remaining())
	data.cents-=Route.BILL
	data.books.bills+=Route.BILL
	data.paid_through=data.day
	if data.has("skill"):Merits.rent(data)
	return ""

func ending_error() -> String:
	if closed(): return "Open for business first."
	if not data.visits.is_empty(): return "Greet each drop-off before you close."
	if is_finite(next_eta()): return "A neighbor is on the way for pickup."
	return ""

func surrender() -> String:
	if not rent_due() or rent_remaining()==0: return "You can still cover this week."
	if ending_error() or data.pickups: return "Finish meeting the neighbors first."
	data.phase="ended"
	return ""

func close_day(move_claims:=false) -> String:
	var err:=ending_error()
	if err: return err
	if rent_due(): return "Talk to Rosa about this week’s rent before closing."
	if data.pickups and not move_claims: return "Return the waiting repairs or arrange tomorrow’s pickups."
	if data.carried:
		var held:=job(data.carried)
		if held.repair.tested and not held.ready: return "Shelf the tested repair to arrange pickup first."
		err=store_device()
		if err: return err
	if tray_count(): batch()
	for j in data.jobs:
		j.arrival=-1.
		j.arrived=false
		j.collect_on=data.day+1 if j.ready else 0
	data.pickups.clear()
	data.phase="closed"
	events.clear()
	return ""

func next_day() -> String:
	if data.phase!="closed": return "Use the wall switch to close the day first."
	if rent_due(): return "Pay the house bill before starting tomorrow."
	if data.day%Route.WEEK==0:
		data.last_week=weekly()
		if data.has("skill"):Merits.finish_week(data)
		Designs.record_sunday(data)
		data.week_start=data.books.duplicate()
	data.day_start=data.books.duplicate()
	Rewards.roll(data,data.day%Route.WEEK==0)
	data.day+=1
	if data.has("career"):
		Career.Orders.dawn(data.career)
		data.career.today=0
		data.career.site=0
	data.phase="morning"
	data.story=false
	data.time=0.
	events.clear()
	return ""

func _fixture_collision()->bool:
	if not OS.get_cmdline_user_args().has("--fixture"):return false
	var target:=ProjectSettings.globalize_path(save_path).simplify_path().to_lower()
	var live:=ProjectSettings.globalize_path(DEFAULT_PATH).simplify_path().to_lower()
	return target in [live,live+".bak",live+".tmp"]

func available() -> bool:
	if _fixture_collision():return false
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path+".bak") or FileAccess.file_exists(save_path+".tmp")

func save_game() -> String:
	if _fixture_collision():return "A test session needs its own save path."
	var problem:=_journal.checkpoint(save_path,data)
	if not problem:achievements.record_saved_career(data)
	return problem

func load_game() -> String:
	if _fixture_collision():return "A test session needs its own save path."
	var result:=Journal.load_good(save_path)
	if not result: return "Couldn’t read this run. Your files are still on disk."
	recovered=result.recovered
	data=result.data
	events.clear()
	_bonuses.clear()
	return ""
