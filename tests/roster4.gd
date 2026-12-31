extends "res://tests/merit4_campaign.gd"
## All 50 achievements on one seeded calendar with the career system enabled.
## This uses the current random appointments and authority. The repair fixture
## still compresses mechanical input except one seam, rework and the real cell.
## The single route proves reachability, not how long a person should play.
const CurrentPrice=preload("res://shop/pricing.gd")
const CurrentFirm=preload("res://campaign/firm.gd")
const OUTPUT="res://build/four/economy/current/"
const WORLD=61429
const HORIZON=42
var trace_done:=false
var latch:=false
var active_folder:=""

class PrivateStore extends "res://shop/achievements.gd":
	var target:=""
	func _location(fixture:bool)->String:
		assert(fixture and OS.get_cmdline_user_args().has("--fixture"))
		assert(target.begins_with("res://build/four/economy/current/") and ".." not in target)
		return target

func actual_guess(r:Dictionary)->int:
	var c:Dictionary=r.casefile
	var fixture={"stage":"diagnose","kind":D.kind(r),"casefile":D.fresh(0,c.engineering,c.guided,c.serial)}
	for guess in 8:
		fixture.casefile.variant=guess
		var consistent:=true
		for id in c.before:
			var sample:=D.reading(r,id)
			var expected:=D.reading(fixture,id)
			var differ:bool=D.response_label(sample)!=D.response_label(expected) if id=="response" else sample.value!=expected.value
			if differ or sample.detail!=expected.detail:
				consistent=false
				break
		if consistent:return guess
	return -1

func measure(j:Dictionary):
	var r:Dictionary=j.repair
	var c:Dictionary=r.casefile
	var plan:=["response","load","path","visual","supply"]
	for id in plan:
		expect(D.observe(r,id)[0],"intake "+id)
		if D.ready(r) and D.candidates(r)==1 and c.before.size()>=2 and ("precise" not in completed or c.before.has("path")):break
	if j.serial==2:
		c.ideas={"tags":[0,0,0,0,0,0,0,0],"memo":"Repeat this setting with the customer watching."}
		expect(D.valid_ideas(c.ideas),"note")
	expect(D.hypothesis(r,actual_guess(r))[0],"accepted diagnosis from recorded evidence")
	if r.stage=="isolate":expect(Service.apply(r,"isolate","hand",true,false,"",1.,-1,d.stock)[0],"isolate")
	valid()

func complete_job(j:Dictionary):
	scenario="d%d job %d %s"%[d.day,j.serial,j.kind]
	good(shop.take(j.id))
	if not rented and not shop.equipment(j.id).has(Catalog.TESTER[j.kind]):
		good(shop.rent_tester(j.id))
		good(shop.collect())
		rented=true
	supply_for(j)
	measure(j)
	if failed:return
	var r:Dictionary=j.repair
	var v:int=r.casefile.variant
	var use_pick:bool=not input_used and j.kind!="pad" and v==0
	var use_meter:bool=not trace_done and j.kind!="pad" and v==3
	if use_pick:
		one_stroke(j)
	elif use_meter:
		rework(r)
		trace_done=true
	elif not auto_count and j.kind!="pad" and not W.task_error(d,j,2):
		machine(j)
	else:
		good(W._process_job(r,d.stock,2))
		r.casefile.automation=false
	if failed:return
	verify(j.repair)
	good(shop.commit_repair())
	var before:int=d.cents
	var slip:=shop.receipt(j.id)
	if j.serial==1:expect(slip.bonus==0 and slip.total==4375 and slip.trained,"opening fee")
	if use_pick:expect((slip.bonus_mask&Awards.PICK)!=0,"pick bonus")
	if use_meter:expect((slip.bonus_mask&Awards.METER)!=0,"meter proof")
	if slip.automated:expect(slip.bonus==0,"robot not paid as hand repair")
	if failed:return
	good(shop.store_device())
	var alerts:=shop.pop_bonuses()
	if slip.bonus:
		expect(alerts.size()==1 and alerts[0].amount==slip.bonus and alerts[0].serial==j.serial,"one receipt")
		bonus_cents+=slip.bonus
	else:expect(not alerts,"no receipt")
	expect(d.cents==before+slip.bonus and j.ready,"payment exact")
	expect(not shop.pop_bonuses() and d.skill.bonuses.total==bonus_cents,"cumulative tally")
	valid()
	if use_pick and not latch:
		reopen(j)
		latch=true
	if d.day<=2:stamp()
	visited+=1

func claims():
	while (d.pickups or is_finite(shop.next_eta())) and not failed:
		if not d.pickups:
			good(shop.wait_for_next())
			continue
		var j:=shop.job(d.pickups.front().id)
		good(shop.take(j.id))
		var slip:=shop.receipt(j.id)
		var initial:int=d.cents
		var xp:int=d.skill.xp
		var next:=W.bonus(j,slip.score)+int(slip.trained)+int(slip.regular)
		var net:=CurrentPrice.collected(slip)
		good(shop.pay())
		expect(d.cents==initial+net and d.skill.xp==xp+next,"XP and full pickup result")
		expect(shop.pay()!="" and d.cents==initial+net,"no duplicate payment")
		expect(d.last==slip,"matching stored receipt")
		if j.serial==1:expect(W.level(d)==2 and d.skill.xp==9,"level two")
		valid()
		if d.day<=2:stamp()

func invest_here():
	if rented:super.invest_here()
	if d.day>=2:
		var cart:={}
		for k in Catalog.ITEMS:
			var qty:=Supply.capacity(d,k)
			if qty>0:cart[k]=qty
		if cart and not Supply.check(d,cart,false) and d.cents>=Route.BILL+Supply.subtotal(cart):
			good(shop.order(cart,false))
	if not d.career.deeds and not CurrentFirm.error(d,"deeds",1):
		good(CurrentFirm.buy(d,"deeds",1))

func all_badges():
	shop=Season.new()
	shop.save_path=path
	good(shop.begin(true,Repair.layout(),WORLD,true,true))
	d=shop.data
	shop.achievements=PrivateStore.new()
	shop.achievements.target=profile_path
	good(shop.open_achievements(true))
	room()
	for day in range(1,HORIZON+1):
		scenario="opening d"+str(day)
		fill()
		claims()
		if failed:return
		if Supply.manifest(d):good(shop.collect())
		good(shop.accept_all())
		if shop.tray_count():good(shop.batch())
		for j in d.jobs.duplicate():
			if j.ready:continue
			complete_job(j)
			if failed:return
			if j.serial==1:claims()
		claims()
		if failed:return
		if shop.rent_due():
			good(shop.pay_rent())
			rejected(shop.pay_rent())
			var report:=shop.weekly()
			print("Sunday ",day," balance ",Route.cash(d.cents)," sponsor ",Route.cash(report.sponsor)," rush ",Route.cash(report.rush)," XP ",d.skill.xp," paid ",d.books.paid)
		invest_here()
		good(shop.close_day())
		stamp()
		good(shop.next_day())
		valid()
		if failed:return
		if day%7==0:
			stamp()
			var left:=[]
			for row in shop.achievements.rows():
				if not row.earned:left.append(row.id)
			print("Week ",day/7," remaining ",left)
		if completed.size()==50 and day>=28:break
	stamp()
	var earnings:=shop.achievements.rows()
	var outstanding:=[]
	for row in earnings:
		if not row.earned:outstanding.append([row.id,row.progress,row.goal])
	expect(not outstanding and completed.size()==50,"remaining "+str(outstanding))
	expect(input_used and rented and trace_done and auto_count>0 and d.home.tier==3 and d.career.deeds,"coverage")
	if failed:return
	good(shop.load_game())
	d=shop.data
	stamp()
	var readback:=PrivateStore.new()
	readback.target=profile_path
	good(readback.open(true))
	expect(readback.rows()==earnings and not readback.pop_unlocks(),"exact local readback")
	var last_day:=0
	for entry in completed.values():last_day=maxi(last_day,entry.day)
	expect(d.books.paid<=visited and visited<=d.books.paid+5,"one paid ticket per finished unit except current shelf")
	print("All goals on day ",last_day,", worked ",visited,", paid ",d.books.paid,", saved day ",d.day)
	var record:=FileAccess.open(active_folder+"earned.json",FileAccess.WRITE)
	record.store_string(JSON.stringify({"seed":WORLD,"day":d.day,"last_unlock":last_day,"worked":visited,"completed":completed,"paid":d.books.paid,"sponsor":d.books.sponsor,"status":"Engineering, company calendar, compressed assembly"},"\t"))
	record.close()
	good(shop.begin(false,Repair.layout(),1991,true,true))
	d=shop.data
	stamp()
	expect(shop.achievements.rows()==earnings,"no lost progress in new career")

func run():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():quit(2);return
	active_folder=OUTPUT+"ordinary50-"+str(OS.get_process_id())+"/"
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(active_folder)):quit(4);return
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(active_folder))!=OK:quit(3);return
	path=active_folder+"career.save"
	profile_path=active_folder+"merits.save"
	all_badges()
	print("Merits ",completed.size(),"/50, jobs ",visited,", robot ",auto_count,", bonus total ",Route.cash(bonus_cents),", snapshots ",snapshots)
	print("Company achievements ",checks," checks, ",failed," errors")
	if not failed:print("PASS ordinary career from seed ",WORLD," 50/50")
	quit(int(failed>0))
