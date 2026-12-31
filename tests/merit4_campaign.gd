extends "res://tests/season3.gd"
## A single Engineering career earns the full 50 through the real order book.
## Uses the same compressed assembly helper as season3 except a viewport seam,
## hand rework and spot measurement, and the genuine trained station cycle.
## Household and radio actions exercise their accepted event contracts.
const QA=preload("res://tests/merit4_profile.gd")
const Bench=preload("res://bench/bench.gd")
const InputRoute=preload("res://tests/seam4_input.gd")
const Spot=preload("res://bench/spot.gd")
const Awards=preload("res://shop/rewards.gd")
const Design=preload("res://shop/designs.gd")
const Project=preload("res://lab/commission.gd")
var profile_path:String
var completed:={}
var snapshots:=0
var bonus_cents:=0
var grant_times:=[]
var pay_times:=[]
var stamp_times:=[]
var visited:=0
var input_used:=false
var rented:=false

func key(code:int):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func stamp():
	var before:=Time.get_ticks_usec()
	good(shop.save_game())
	stamp_times.append(Time.get_ticks_usec()-before)
	snapshots+=1
	expect(not shop.achievements.error,shop.achievements.error)
	var fresh:=shop.achievements.pop_unlocks()
	var ids:=[]
	for badge in fresh:
		expect(not badge.id in completed and badge.progress==badge.goal,"new achievement "+badge.id)
		completed[badge.id]={"day":d.day,"paid":d.books.paid,"date":badge.date,"name":badge.name}
		ids.append(badge.id)
	expect(shop.achievements.count()==completed.size(),"cumulative count")
	if ids:print("Day ",d.day," after ",d.books.paid," pickups, new ",ids)

func room():
	expect(shop.milestone("dog"),"pet after own interaction")
	expect(shop.milestone("photo"),"photo after successful image save")
	for id in [0,7,19,23,24]:expect(shop.milestone("radio",id),"manual selection "+str(id))
	for id in W.Home.PLANTS:good(W.Home.water(d.home,id,d.day))
	good(W.Home.sip(d.home))
	good(W.Home.brew(d.home))
	d.skill.postcard={"who":"Rosa","index":0}
	stamp()

func measure(j:Dictionary):
	var r:Dictionary=j.repair
	var c:Dictionary=r.casefile
	var plans:=["visual","load","path","supply","response"] if j.serial!=7 else ["path","visual","load","response","supply"]
	if j.serial==2 or j.kind=="mouse" and c.variant==0:plans=["response","visual","load","path","supply"]
	for id in plans:
		expect(D.observe(r,id)[0],"intake "+id)
		if D.ready(r) and (j.serial!=3 or c.before.has("load")):break
	if j.serial==2:
		c.ideas={"tags":[0,0,0,0,0,0,0,0],"memo":"Encoder skips a pulse."}
		expect(D.valid_ideas(c.ideas),"note")
	expect(D.hypothesis(r,c.variant)[0],"accepted diagnosis")
	if r.stage=="isolate":expect(Service.apply(r,"isolate","hand",true,false,"",1.,-1,d.stock)[0],"isolate")
	valid()

func one_stroke(j:Dictionary):
	var r:Dictionary=j.repair
	good(W._process_job(r,d.stock,0))
	var b=Bench.new()
	root.add_child(b)
	b.start(r,d.layout,d.tech,d.powered,d.stock,true)
	key(KEY_2)
	expect(b.seam_ready(),"nylon pick equipped")
	var before:=Time.get_ticks_usec()
	expect(InputRoute.trace(b),"continuous 144-step viewport stroke")
	print("Actual mouse path synchronous dispatch of pick stroke, microseconds ",Time.get_ticks_usec()-before)
	expect(r.get("seam_run",false),"one-stroke marker from real bench")
	key(KEY_C)
	expect(b.view=="scope" and shop.milestone("scope"),"microscope event from actual view change")
	b.free()
	if failed:return
	input_used=true
	for n in 24:
		if Service.done(r):break
		var action:=Service.current(r)
		var move:=Service.apply(r,action[0],action[1],true,false,Service.drag_target(r.kind,action[0]),100.,-1,d.stock,60.)
		expect(move[0],str(move))
		if failed:return
	expect(Service.apply(r,"cover","hand",true,false,"",0.,-1,d.stock)[0],"seal mouse")
	good(W._process_job(r,d.stock,1))

func part(r:Dictionary,id:String,tool:String,end:String=""):
	var result:=P.action(r,id,tool,true,true,end,120.,d.stock,40.)
	expect(result[0],"physical part "+id+" "+str(result))

func rework(r:Dictionary):
	good(W._process_job(r,d.stock,0))
	expect(Service.apply(r,"rear","pick",true,false,"",1.,-1,d.stock)[0],"housing")
	part(r,"td_wire","tweezers")
	for id in P.removal_order(r):
		for k in P.studs(r,id):part(r,k,"driver")
		part(r,id,"hand")
	for k in P.studs(r,"td_main"):part(r,k,"driver")
	part(r,"td_main","hand")
	expect(P.soldered(r) and P.lifted(r),"soldered link exposed")
	expect(Spot.note(r,"td_link") and not Awards.proof(r),"fault reading alone is not proof")
	var micro:=P.Micro.fresh()
	r.micro=micro
	for id in P.Micro.SETUP:expect(P.Micro.toggle(micro,id),"ground and clamp")
	for i in 2:expect(P.Micro.finish_heat(micro,"wick",i,65.,false)=="cleared","release joint")
	expect(P.Micro.transfer(micro,"board","tray") and P.Micro.transfer(micro,"tray","board"),"fit new link")
	for i in 2:
		expect(P.Micro.flux(micro,i),"flux")
		expect(P.Micro.finish_heat(micro,"solder",i,65.,false)=="flow","flow")
	expect(P.Micro.verify(micro)=="pass" and P.Micro.complete(micro),"continuity")
	r.teardown.work.append("link")
	expect(Spot.note(r,"td_link") and Awards.proof(r),"before and after meter readings")
	part(r,"td_main","hand")
	for k in P.studs(r,"td_main"):part(r,k,"driver")
	part(r,"td_wire","tweezers","td_socket")
	for id in P.refit_order(r):
		part(r,id,"hand")
		for k in P.studs(r,id):part(r,k,"driver")
	expect(Service.apply(r,"cover","hand",true,false,"",0.,-1,d.stock)[0],"seal reworked board")
	good(W._process_job(r,d.stock,1))

func reopen(j:Dictionary):
	good(shop.take(j.id))
	var cash:int=d.cents
	var previous:int=j.bonus_mask
	var r:Dictionary=j.repair
	expect(Service.apply(r,"isolate","hand",true,false,"",0.,-1,d.stock)[0],"isolate for second look")
	D.invalidate(r)
	expect(Service.apply(r,"undo","hand",true,false,"",0.,-1,d.stock)[0],"undo")
	good(shop.commit_repair())
	valid()
	expect(not j.ready and not shop.receipt(j.id),"waiting for retest")
	expect(W.Fasteners.turn(r,0,-1,false,true)[0],"loosen for inspection")
	expect(Service.apply(r,"undo","hand",true,false,"",0.,-1,d.stock)[0],"cancel after inspection")
	good(W._process_job(r,d.stock,1))
	verify(r)
	good(shop.commit_repair())
	var ready_slip:=shop.receipt(j.id)
	expect(ready_slip.bonus_paid and ready_slip.bonus_mask==previous,"already credited")
	good(shop.store_device())
	expect(cash==d.cents and not shop.pop_bonuses() and j.bonus_mask==previous,"no repeat reward after reopening")
	valid()

func complete_job(j:Dictionary):
	scenario="d%d job %d %s"%[d.day,j.serial,j.kind]
	good(shop.take(j.id))
	if not rented and j.serial==5:
		good(shop.rent_tester(j.id))
		good(shop.collect())
		rented=true
	supply_for(j)
	measure(j)
	if failed:return
	if j.serial==2:one_stroke(j)
	elif j.serial==7:rework(j.repair)
	elif not W.task_error(d,j,2):machine(j)
	else:
		good(W._process_job(j.repair,d.stock,2))
		j.repair.casefile.automation=false
	if failed:return
	verify(j.repair)
	good(shop.commit_repair())
	var before:int=d.cents
	var snap:Dictionary=d.duplicate(true)
	var slip:=shop.receipt(j.id)
	expect(slip==shop.receipt(j.id) and snap==d,"receipt preview is pure")
	expect(not slip.bonus_paid and slip.bonus==Awards.cents(slip.bonus_mask),"preview cents")
	if j.serial==1:expect(slip.bonus==0 and slip.total==4375 and slip.trained,"first fee")
	elif j.serial==2:
		expect(slip.bonus>=600 and (slip.bonus_mask & Awards.PICK)!=0,"satisfying pick bonus")
		expect(bool(slip.bonus_mask & Awards.REPRODUCED),"symptom reproduced and retested")
		var forged:Dictionary=d.duplicate(true)
		var fake:Dictionary=forged.jobs.filter(func(x):return x.serial==2)[0]
		fake.repair.casefile.before.erase("response")
		expect(not (Awards._offer(fake,100,false)&Awards.REPRODUCED),"missing intake rejected")
	elif j.serial==7:expect(slip.bonus>=100 and (slip.bonus_mask & Awards.METER)!=0,"proof bonus")
	if slip.automated:expect(slip.bonus==0,"robot cannot earn hand-work bonuses")
	var at:=Time.get_ticks_usec()
	if j.serial==2:
		good(shop.take(3)) # implicit shelf through swap
		good(shop.store_device())
	else:good(shop.store_device())
	var notices:=shop.pop_bonuses()
	grant_times.append(Time.get_ticks_usec()-at)
	if slip.bonus:
		expect(notices.size()==1 and notices[0].amount==slip.bonus and notices[0].serial==j.serial,"one receipt per job")
		bonus_cents+=slip.bonus
	else:expect(not notices,"no empty cash toast")
	expect(not shop.pop_bonuses(),"no duplicate cash toast")
	expect(d.cents==before+slip.bonus and j.ready,"shelf payment exact")
	expect(shop.receipt(j.id).bonus_paid==(slip.bonus>0),"settled shelf marker")
	expect(d.skill.bonuses.total==bonus_cents,"cumulative tally")
	valid()
	if j.serial==2:reopen(j)
	if d.day<=2:stamp()
	visited+=1

func claims():
	while d.pickups or is_finite(shop.next_eta()):
		if not d.pickups:
			good(shop.wait_for_next())
			continue
		var j:=shop.job(d.pickups.front().id)
		good(shop.take(j.id))
		var slip:=shop.receipt(j.id)
		var initial:int=d.cents
		var xp:int=d.skill.xp
		var next:=W.bonus(j,slip.score)+int(slip.trained)+int(slip.regular)
		var t:=Time.get_ticks_usec()
		good(shop.pay())
		pay_times.append(Time.get_ticks_usec()-t)
		expect(d.cents==initial+slip.total and d.skill.xp==xp+next,"exact XP and pickup fee")
		expect(shop.pay()!="" and d.cents==initial+slip.total,"no duplicate payment")
		expect(d.last==slip,"matching stored receipt")
		if j.serial==1:expect(W.level(d)==2 and d.skill.xp==9,"opening pickup reaches Repairer")
		valid()
		if failed:return
		if d.day<=2:stamp()

func submit_designs():
	for idx in 3:
		var r:Dictionary=d.designs.projects[idx]
		for n in 4096:
			var spec:=[]
			for k in 6:spec.append((n>>(2*k))&3)
			if Project.Parts.conflicts(spec):continue
			for k in 6:Project.choose(r,k,spec[k])
			for id in Project.TESTS:Project.record(r,id)
			if not Project.missing(r):break
		good(Design.submit(d,idx))
		valid()
		rejected(Design.submit(d,idx))
	expect(Design.accepted(d)==3,"all design fees earned")

func invest_here():
	var target:int=d.home.tier+1
	if target in [1,2,3] and not W.upgrade_error(d,target) and d.cents>=W.COST[target]+Route.BILL:
		good(W.renovate(d,target))
		print("Renovated tier ",target," d",d.day," cash ",Route.cash(d.cents)," xp ",d.skill.xp)
	if d.day<=14:
		for k in ["driver","lens","signal","audio","display","thermal"]:
			if d.cents>=Route.BILL+Supply.RUSH+Supply.cost(k) and not Supply.check(d,{k:1},true):
				good(shop.order({k:1},true))
				good(shop.collect())
				if k=="driver":good(shop.equip_driver(true))
	if Design.eligible(d) and not Design.accepted(d):submit_designs()
	if d.day==21:
		var cart:={}
		for k in Catalog.ITEMS:
			if Catalog.CAP[k]>d.stock[k]:cart[k]=Catalog.CAP[k]-d.stock[k]
		if cart:
			good(shop.order(cart,true))
			good(shop.collect())

func all_badges():
	start(true)
	shop.achievements=QA.QAStore.new()
	shop.achievements.target=profile_path
	good(shop.open_achievements(true))
	room()
	for day in range(1,29):
		scenario="opening d"+str(day)
		fill()
		claims()
		if failed:return
		if day<=21:good(shop.accept_all())
		else:
			if day==22:good(shop.accept())
			while d.queue:good(shop.decline())
		if shop.tray_count():good(shop.batch())
		for j in d.jobs.duplicate():
			if j.ready:continue
			complete_job(j)
			if failed:return
			if j.serial==1:claims() # immediate first delivery funds future orders
		claims()
		if failed:return
		if shop.rent_due():
			good(shop.pay_rent())
			rejected(shop.pay_rent())
			var report:=shop.weekly()
			print("Sunday ",day," balance ",Route.cash(d.cents)," service ",Route.cash(report.service)," includes quality bonuses ",Route.cash(report.bonus)," XP ",d.skill.xp," paid ",d.books.paid)
		invest_here()
		good(shop.close_day())
		var total:int=d.skill.bonuses.total
		expect(shop.daily().bonus<=shop.weekly().bonus and shop.weekly().bonus<=total,"report bounds")
		stamp()
		good(shop.next_day())
		expect(shop.daily().bonus==0 and (day%7!=0 or shop.weekly().bonus==0),"day and week reset")
		valid()
		if failed:return
	stamp()
	var earnings:=shop.achievements.rows()
	var outstanding:=[]
	for row in earnings:
		if not row.earned:outstanding.append([row.id,row.progress,row.goal])
	expect(not outstanding and completed.size()==50,"all goals reached. Remaining "+str(outstanding))
	expect(input_used and rented and auto_count>0 and d.home.tier==3,"genuine interaction coverage")
	# Reproducible source files for tests/merit4_speed, before the test starts
	# a fresh career. This branch never reads the player profile.
	if not failed and "--timing" in OS.get_cmdline_user_args():
		for item in [path,profile_path]:
			var to:=QA.ROOT+("timing-career.save" if item==path else "timing-merits.save")
			expect(DirAccess.copy_absolute(ProjectSettings.globalize_path(item),ProjectSettings.globalize_path(to))==OK,"copy performance sample")
	good(shop.load_game())
	d=shop.data
	stamp()
	good(shop.begin(false,Repair.layout(),1934,true))
	d=shop.data
	stamp()
	expect(shop.achievements.rows()==earnings,"unlocks survived reload and new career")
	var readback:=QA.QAStore.new()
	readback.target=profile_path
	good(readback.open(true))
	expect(readback.rows()==earnings and not readback.pop_unlocks(),"title readback full gallery")
	var record:=FileAccess.open(QA.ROOT+"achievement-run.json",FileAccess.WRITE)
	record.store_string(JSON.stringify(completed,"\t"))
	record.close()

func timing(label:String,events:Array):
	if not events:return
	events.sort()
	print(label," µs n=",events.size()," median=",events[floori(events.size()*.5)]," p95=",events[floori((events.size()-1)*.95)]," max=",events.back())

func run():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():quit(2);return
	var folder:=QA.ROOT+"campaign-"+str(OS.get_process_id())+"/"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:quit(3);return
	path=folder+"career.save"
	profile_path=folder+"merits.save"
	shop.save_path=path
	all_badges()
	timing("Shelf command to drained cash queue",grant_times)
	timing("Pickup command",pay_times)
	timing("Career and profile save to readable unlock queue",stamp_times)
	print("Merits ",completed.size(),"/50, jobs ",visited,", robot ",auto_count,", bonus total ",Route.cash(bonus_cents),", snapshots ",snapshots)
	print("Campaign ",checks," checks, ",failed," errors")
	quit(int(failed>0))
