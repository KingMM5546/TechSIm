extends SceneTree
## Paired economy experiment against the public shop commands. Arrivals, quotes,
## mistakes and spending are fixed before seeing faults. The bench cycle is
## compressed after diagnosis and handled separately in the real-input runs.
const Shop=preload("res://shop/season.gd")
const W=preload("res://shop/workshop.gd")
const Catalog=preload("res://shop/catalog.gd")
const Supply=preload("res://shop/supply.gd")
const Book=preload("res://shop/journal.gd")
const Route=preload("res://shop/route.gd")
const D=preload("res://bench/diagnosis.gd")
const Repair=preload("res://bench/repair.gd")
const Fit=preload("res://bench/service.gd")
const POLICIES=["weekend","steady","rush","careful","curious"]
const VISITS=[1,1,1,2,2]
const OUT="res://build/four/economy/"
var errors:=0
var assertions:=0
var company
var d:Dictionary
var stats:Dictionary
var role:String
var roll:RandomNumberGenerator
var revision:String
var from_seed:int
var samples:int
var dataset:String
var out:FileAccess
var current_calendar:=false
const Bookings=preload("res://campaign/streets.gd")
const Receipt=preload("res://shop/pricing.gd")

func check(ok:bool,what:String):
	assertions+=1
	if not ok:
		errors+=1
		if errors<4:printerr("FAIL ",stats," ",what)

func good(err:String):
	check(err=="",err)

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():quit(2);return
	var args:=OS.get_cmdline_user_args()
	revision="old" if "--baseline" in args else "new"
	dataset="pilot" if "--pilot" in args else "reserve" if "--holdout" in args else "calibration"
	from_seed=98001 if dataset=="reserve" else 28001
	current_calendar="--company" in args
	if current_calendar:
		revision="company"
		from_seed={"pilot":380001,"calibration":381001,"reserve":481001}[dataset]
	samples=32 if dataset=="reserve" else 16 if dataset=="calibration" else 1
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))!=OK:quit(3);return
	run.call_deferred()

func run():
	out=FileAccess.open(OUT+revision+"-"+dataset+".ndjson",FileAccess.WRITE)
	if not out:quit(3);return
	print("Runtime ",Engine.get_version_info().string," policy ",revision," set ",dataset," levels ",W.LEVELS)
	for tech in [false,true]:
		for which in POLICIES.size():
			role=POLICIES[which]
			var survive:=0
			var balance:=0
			var elapsed:=Time.get_ticks_msec()
			for i in samples:
				career(from_seed+i,tech,which)
				if errors:quit(1);return
				survive+=int(stats.survived)
				balance+=stats.margin
				out.store_line(JSON.stringify(stats))
			print("Tech ",tech," ",role," ",survive,"/",samples," covered. Median not calculated here. Mean margin in cents ",roundi(float(balance)/samples)," elapsed ms ",Time.get_ticks_msec()-elapsed)
			out.flush()
	out.close()
	print("Balance ",dataset," ",samples*2*POLICIES.size()," first weeks, ",assertions," checks, errors ",errors)
	quit(int(errors>0))

func career(seed_value:int,tech:bool,which:int):
	company=Shop.new()
	stats={"policy":role,"seed":seed_value,"tech":tech,"revision":revision,"tickets":[],"visits":[],"measured":0,"errors":0,"dayTwo":0,"dayThree":0,"tierDay":0,"first":0,"dayPremium":0,"dayCash":[]}
	roll=RandomNumberGenerator.new()
	roll.seed=seed_value*941+87 # independent of the shop's arrival stream
	good(company.begin(tech,Repair.layout(),seed_value,true,current_calendar))
	d=company.data
	if current_calendar:
		stats.merge({"signatures":[],"themes":[],"pledges":[],"sponsors":[],"late":0,"notified":0})
		check(d.has("career"),"current appointment calendar")
	for day in range(1,8):
		good(company.open())
		if current_calendar:stats.themes.append(Bookings.festival(d))
		good(company.tick(140.))
		queue()
		if Supply.manifest(d):good(company.collect())
		var allowance:int=VISITS[which]
		if role=="weekend" and day%2==0:allowance=0
		while d.queue and not errors:
			var offer:Dictionary=company.offer()
			stats.visits.append([day,offer.kind,offer.get("extra",{}).get("kind","")])
			# Store the offer for later comparison. The spending policy never
			# sees the cause, measurements or whether it will earn a grant.
			if current_calendar:
				for item in [offer,offer.extra]:
					if not item:continue
					stats.signatures.append([day,item.name,item.kind,item.variant,int(item.same)])
					stats.pledges.append(Bookings.pledge(d,item))
			if allowance:
				var both:bool=allowance>1 and not offer.extra.is_empty()
				good(company.accept(both))
				allowance-=1+int(both)
			else:good(company.decline())
		if errors:return
		if company.tray_count():good(company.batch())
		for j in d.jobs.duplicate():
			if j.ready:continue
			good(company.take(j.id))
			stats.tickets.append([j.serial,day,j.kind,j.quote])
			if not materials(j):
				good(company.store_device())
				continue
			conduct(j)
			if errors:return
			good(company.tick(45.))
			queue()
		check(Book.valid(d),"before closing")
		if not d.pickups and is_finite(company.next_eta()):good(company.wait_for_next())
		queue()
		if errors:return
		if role in ["rush","careful","curious"]:invest()
		stats.dayCash.append(d.cents)
		if day==7:
			stats.margin=d.cents-Route.BILL
			stats.survived=stats.margin>=0
			if stats.survived:good(company.pay_rent())
			else:
				check(company.pay_rent()!="","insufficient funds")
				good(company.surrender())
				break
		good(company.close_day())
		if day<7:good(company.next_day())
		if errors:return
	check(Book.valid(d),"final state")
	var week:Dictionary=company.weekly()
	stats.merge({"book":d.books,"bonus":week.get("bonus",0),"xp":d.skill.xp,"level":W.level(d),"tier":d.home.tier,"balance":d.cents,"paid":d.books.paid,"tips":d.books.tips})
	check(Route.balance(d.books)==d.cents and stats.margin==d.cents+d.books.bills-Route.BILL,"week cash")
	if current_calendar:
		check(d.books.sponsor==stats.sponsors.reduce(func(a,b):return a+b,0),"weekly sponsor receipts")
		check(stats.themes.size()==7,"seven sponsor days")
		if role!="rush":check(stats.first==4375 and stats.dayTwo==1,"first job and level")

func materials(j:Dictionary)->bool:
	var dock:String=Catalog.TESTER[j.kind]
	if not company.equipment(j.id).has(dock):
		if role=="rush" and not Supply.check(d,{dock:1},true):
			good(company.order({dock:1},true))
		else:good(company.rent_tester(j.id))
		good(company.collect())
	var cart:={}
	for k in company.shortage(j.id):cart[k]=cart.get(k,0)+1
	if cart:
		if not Supply.check(d,cart,true):good(company.order(cart,true))
		else:
			var terms:=Supply.emergency(d,j)
			if not terms:return false
			good(company.emergency_order(terms))
		good(company.collect())
	return true

func choose(r:Dictionary)->int:
	# Classify using the observed values and descriptions only. An ambiguous
	# comparison is resolved by a further measurement, including in Cozy mode.
	var c:Dictionary=r.casefile
	var fixture={"stage":"diagnose","kind":D.kind(r),"casefile":D.fresh(0,c.engineering,c.guided,c.serial)}
	for guess in 8:
		fixture.casefile.variant=guess
		var consistent:=true
		for id in c.before:
			var sample:=D.reading(r,id)
			var expected:=D.reading(fixture,id)
			var different:bool=D.response_label(sample)!=D.response_label(expected) if id=="response" else sample.value!=expected.value
			if different or sample.detail!=expected.detail:
				consistent=false
				break
		if consistent:return guess
	return -1

func conduct(j:Dictionary):
	var r:Dictionary=j.repair
	var c:Dictionary=r.casefile
	var noisy:=role=="rush" and roll.randf()<.62
	var probes=["response","load","path","visual","supply"] if role=="rush" else ["visual","load","path","supply","response"]
	for id in probes:
		good(company.tick(4.))
		check(D.observe(r,id)[0],"intake evidence")
		stats.measured+=1
		if D.ready(r) and D.candidates(r)==1:
			var call_index:=choose(r)
			if noisy and c.before.size()<5:
				check(not D.hypothesis(r,(call_index+1)%8)[0],"wrong call rejected")
				stats.errors+=1
				noisy=false
			elif role!="curious" and c.before.size()>=2:break
	check(D.hypothesis(r,choose(r))[0],"matched measurements")
	if r.stage=="isolate":check(Fit.apply(r,"isolate","hand",false,false,"",1.,-1,{})[0],"isolate")
	# This reusable mechanical sequence produces a complete assembly on a
	# private fixture. It never represents mouse accuracy or a seamless opening.
	good(W._process_job(r,d.stock,2))
	r.casefile.automation=false
	if r.has("kind"):check(Fit.apply(r,"isolate","hand",false,false,"",1.,-1,{})[0],"restore feed")
	for id in D.requirements(r):check(D.observe(r,id)[0],"confirm")
	good(company.commit_repair())
	good(company.store_device())
	check(r.tested and j.ready,"accepted shelf state")
	if errors:return
	if not stats.dayPremium and company.weekly().get("bonus",0):stats.dayPremium=d.day

func queue():
	while d.pickups and not errors:
		var id:int=d.pickups.front().id
		good(company.take(id))
		var slip:Dictionary=company.receipt(id)
		if not slip:
			check(false,"missing receipt")
			return
		var amount:int=Receipt.collected(slip)
		var expected:=0
		var cash:int=d.cents
		var sponsored:int=d.books.get("sponsor",0)
		var paid:int=d.books.paid
		if current_calendar:
			var j:Dictionary=company.job(id)
			if slip.score>=90 and not slip.automated and not slip.late:expected=Bookings.grant(d,j)
			check(slip.sponsor==expected and amount==slip.total+expected,"sponsor amount")
			stats.sponsors.append(expected)
			stats.late+=int(slip.late)
			stats.notified+=1
		good(company.pay())
		check(cash+amount==d.cents and d.books.paid==paid+1 and d.books.get("sponsor",0)==sponsored+expected,"pickup exact")
		if current_calendar:check(company.pay()!="" and d.cents==cash+amount and d.books.sponsor==sponsored+expected and d.books.paid==paid+1,"no double settlement")
		if errors:return
		if not stats.first:stats.first=amount
		if not stats.dayTwo and W.level(d)>=2:stats.dayTwo=d.day
		if not stats.dayThree and W.level(d)>=3:stats.dayThree=d.day

func invest():
	var rushed:=role=="rush"
	var reserve:=0 if rushed else Route.BILL
	var next:int=d.home.tier+1
	if next<=3 and not W.upgrade_error(d,next) and d.cents>=reserve+W.COST[next]:
		good(W.renovate(d,next))
		if not stats.tierDay:stats.tierDay=d.day
	for k in ["driver","lens","signal","thermal","audio","display"]:
		var cart={k:1}
		var price:int=Supply.cost(k)+(Supply.RUSH if rushed else 0)
		if d.cents>=reserve+price and not Supply.check(d,cart,rushed):
			good(company.order(cart,rushed))
			if rushed:good(company.collect())
			if not rushed:break
