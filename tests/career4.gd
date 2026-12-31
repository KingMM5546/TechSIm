extends "res://tests/season3.gd"
## Complete paid campaigns through the public contracts. Mechanical gestures
## are compressed here. Separate gameplay and render scripts exercise them.
const Firm=preload("res://campaign/firm.gd")
const Orders=preload("res://campaign/orders.gd")
const Line=preload("res://campaign/line.gd")
const Streets=preload("res://campaign/streets.gd")
const Special=preload("res://specialists/catalog.gd")
const Kit=preload("res://specialists/instruments.gd")
const Cal=preload("res://specialists/calibration.gd")
var states:={}
var unique:={}
var study:={}
var cohorts:=[]
var public_clock:=0.
var savepoints:=false
var progress_dir:="res://build/four/routes/"
var early_paid:=0
var hands:=0
var checkpoint_labels:=[]
var retail:=0
var sim:=false

func capture_at(label:String):
	if not savepoints or label in checkpoint_labels:return
	checkpoint_labels.append(label)
	var f:=FileAccess.open(progress_dir+label+".bin",FileAccess.WRITE)
	expect(f!=null,"checkpoint")
	if f:
		f.store_var(d)
		f.close()

func appointments(day:Array)->Array:
	return Dispatch.flatten({"queue":day,"visits":day},5)

func rotation_checks():
	scenario="repeat chances on manual shifts"
	var rotations:={}
	var changed:=0
	for seed_num in range(1001,1033):
		var date:=d.duplicate(true)
		date.seed_value=seed_num
		date.cursor=13
		date.books.paid=8
		date.tech=bool(seed_num%2)
		var cycle:=[]
		for n in range(1,28):
			date.day=n
			date.career.auto=true
			date.career.counter=true
			var usual:=Streets.arrive(date)
			var frozen:=usual.duplicate(true)
			expect(not Streets.originals(date,usual) and frozen==usual,"reception covers the ordinary draw")
			date.career.counter=false
			var revised:=Streets.arrive(date)
			if n<8:
				expect(revised==usual,"unmodified first week")
				continue
			var model:=Streets.rotation_model(date)
			cycle.append(model)
			expect(cycle.count(model)==1,"one slot per model per cycle")
			var one:=appointments(usual)
			var two:=appointments(revised)
			expect(usual.size()==revised.size() and one.size()==two.size(),"original does not add a visit")
			expect(two.any(func(o):return o.kind==model and o.variant==0),"scheduled lesson offered")
			expect(Streets.pledge(date,two[1])>0,"protected theme appointment")
			var changes:=0
			for index in one.size():
				var a:Dictionary=one[index]
				var b:Dictionary=two[index]
				expect(a.name==b.name and a.same==b.same and a.group==b.group and a.get("at")==b.get("at"),"same person, pickup, group and time")
				if a.kind!=b.kind or a.variant!=b.variant:
					changes+=1
					expect(index>1 and b.kind==model and not b.variant,"first two visits protected")
			expect(changes<=1,"at most one replacement")
			if changes:
				changed+=1
				date.skill.completed[model]=1
				expect(Streets.arrive(date)==usual,"no replacement once learned")
				date.skill.completed.erase(model)
				date.jobs=[{"kind":model,"repair":{"casefile":{"variant":0}}}]
				expect(not Streets.originals(date,usual) and usual==frozen,"preserve active shelf job")
				date.jobs=[]
				var limited:=usual.duplicate(true)
				while Dispatch.count(limited)>2:
					if limited.back().extra:limited.back().extra={}
					else:limited.pop_back()
				expect(not Streets.originals(date,limited),"no room for an extra choice")
				expect(not Streets.originals(date,revised),"existing offer takes precedence")
			else:expect(usual==revised,"unchanged organic draw")
		date.day=28
		expect(Streets.rotation_model(date)==cycle.front() and cycle.size()==Catalog.MODEL.size(),"missed jobs have another chance next cycle")
		rotations[hash(cycle)]=true
	expect(rotations.size()==32 and changed>0,"per-career lesson order")
	print("Return visits ",changed," exchanges, ",rotations.size()," distinct full cycles")

func distribution():
	scenario="varied runs"
	start()
	Firm.join(d)
	rotation_checks()
	var signatures:={}
	var themes:={}
	var people:={}
	var variants:={}
	var examples:={}
	var coverage:={}
	var days:={}
	var default_cases:=0
	for i in range(1,193):
		d.seed_value=i
		d.day=1
		d.cursor=0
		var first:=Streets.arrive(d)
		expect(first==Streets.arrive(d),"repeatable opening")
		expect(first[0].name=="Maya" and first[0].kind=="pad" and not first[0].variant and first[0].same,"first controller")
		expect(Catalog.TESTER[first[1].kind]=="inputs" and first[1].extra.size()>0,"accessible second, paired")
		signatures[hash(first)]=true
		themes[Streets.festival(d)]=true
		people[first[1].name]=true
		variants[first[1].variant]=true
		examples[first[1].kind]=true
		for n in range(1,21):
			d.day=n
			var batch:=Streets.arrive(d)
			var seen:={}
			var units:=0
			var at:=-1.
			for v in batch:
				expect(v.at>at and not seen.has(v.name),"staggered unique arrivals")
				at=v.at
				seen[v.name]=true
				for o in [v,v.extra]:
					if not o:continue
					if n>=6:coverage[o.kind+"-"+str(o.variant)]=true
					default_cases+=int(o.variant==0)
					units+=1
			days[units]=true
			d.cursor+=units
			expect(units in [3,4,5],"shelf bounds")
	expect(signatures.size()==192 and themes.size()==10 and people.size()==14,"fresh first days")
	expect(variants.size()>=4 and examples.size()==4 and days.size()==3 and coverage.size()==160,"varied starter and all cases")
	print("Openers ",signatures.size()," / 192, events ",themes.size()," / 10, second models ",examples.keys()," and faults ",variants.keys(),", later cases ",coverage.size(),", 3840 dates")

func settle():
	var j:=shop.job(d.pickups.front().id)
	if d.carried!=j.id:good(shop.take(j.id))
	var slip:=shop.receipt(j.id)
	var before:int=d.cents
	good(shop.pay())
	expect(d.cents==before+slip.total+slip.sponsor,"payment with neighbourhood funds")
	rejected(shop.pay())
	expect(d.cents==before+slip.total+slip.sponsor,"no duplicate income")
	valid()

func work_time(seconds:float):
	var c:Dictionary=d.career
	public_clock+=seconds
	if not c.machines:
		# The shop clock runs before we can afford a machine too.
		good(shop.tick(seconds))
		shop.pop_events()
		return
	var left:=seconds
	while left>0. and not failed:
		var dt:=minf(5.,left)
		good(shop.tick(dt))
		shop.pop_events()
		var result:=Line.step(d,dt)
		if result.has("visit"):
			expect(c.counter and c.pending.size()<=2,"crew intake")
			valid()
		if result.has("shipped"):
			expect(result.shipped.tier<4 and result.shipped.id!=Orders.LAST,"never exotic")
			valid()
		left-=dt

func local():
	if not d.queue:return
	good(shop.accept_all())
	if shop.tray_count():good(shop.batch())
	for j in d.jobs.duplicate():
		if failed:return
		if j.ready:continue
		scenario="day "+str(d.day)+" "+j.kind+" "+str(j.repair.casefile.variant)
		good(shop.take(j.id))
		supply_for(j)
		valid()
		solve(j.repair,false)
		good(W._process_job(j.repair,d.stock,2))
		j.repair.casefile.automation=false
		verify(j.repair)
		good(shop.commit_repair())
		valid()
		if j.group==1:expect(not d.career.has("first_controller"),"unfiled work has no memory")
		good(shop.store_device())
		if j.group==1:expect(d.career.get("first_controller",false),"verified starter on the shelf")
		work_time(120. if sim else 180.)
		pay_line()

func action(s:Dictionary,op:String,place:=-1,to:=-1,handle:=-1):
	good(Special.act(s,Special.request(s,op,place,to,handle)))
	expect(Special.valid(s),"instrument remains valid after "+op)

func calibrate(s:Dictionary,i:int):
	action(s,"lift",i)
	var tool:=Kit.repair(s.id,i)
	var target:=Cal.target(s,i)
	match tool:
		"drive": action(s,"adjust",i,target,0)
		"clean":
			for n in 3:action(s,"adjust",i,1,n)
		"bridge","weave":
			for token in Cal.sequence(s,i):action(s,"adjust",i,token,0)
		"ribbon","orbit","chorus":
			for n in 3:action(s,"adjust",i,Cal.digit(target,n,Cal.radix(tool)),n)
	action(s,"bond",i)
	action(s,"seat",i)

func restore(s:Dictionary,wrong:=false):
	var causes:=Kit.faults(s.id,s.roll)
	for i in 3:action(s,"run",i,Kit.input(s.id,i))
	action(s,"plug",-1,1)
	for i in Special.lock_count(s.id):action(s,"turn",i,1)
	action(s,"case",-1,1)
	for i in 3:action(s,"scan",i,Kit.pole(s.id,s.roll,i))
	if wrong:
		action(s,"select",-1,2 if causes==1 else 1)
		action(s,"sign")
		expect(not s.signed and Special.mistakes(s)==1,"penalty recorded, job recoverable")
	action(s,"select",-1,causes)
	action(s,"sign")
	expect(s.signed and not Special.solved(s),"confirmed, not complete")
	if not sim:persist()
	for i in 3:
		if causes & (1<<i):calibrate(s,i)
	action(s,"case",-1,0)
	for i in Special.lock_count(s.id):action(s,"turn",i,0)
	action(s,"plug",-1,0)
	for i in 3:action(s,"run",i,Kit.input(s.id,i))
	expect(Special.solved(s),"retest")

func open_another_shift():
	var site:int=d.career.site
	pay_line()
	if shop.rent_due():good(shop.pay_rent())
	good(shop.close_day(true))
	good(shop.next_day())
	fill()
	# This route tests the specialist business. Meet the neighbors and
	# decline new local commitments before returning to the lab.
	while d.queue and not failed:good(shop.decline())
	pay_line()
	if site:good(Firm.visit(d,site))
	valid()

func hand(id:String):
	var c:Dictionary=d.career
	var o:=Orders.offer(d,id)
	scenario="day "+str(d.day)+" "+id
	if not o:expect(false,"offer missing");return
	if c.site!=c.deeds:good(Firm.visit(d,c.deeds))
	rejected(Orders.sign(d,id,o.roll+1))
	good(Orders.sign(d,id,o.roll))
	rejected(Orders.sign(d,id,o.roll))
	rejected(Orders.settle(d))
	valid()
	if not sim:
		good(Orders.give_back(d,id,o.roll))
		expect(Orders.offer(d,id)==o,"no free reroll")
		good(Orders.sign(d,id,o.roll))
		persist()
		good(Firm.visit(d,0))
		rejected(Orders.bench_error(d))
		good(Firm.visit(d,c.deeds))
		good(Orders.bench_error(d))
		capture_at("tier-"+str(o.tier) if id!="beacon" else "beacon")
		capture_at("case-"+id)
	var wrong:bool=c.personal%5==2
	restore(c.active.state,wrong)
	work_time(([0.,200.,240.,320.,380.] if not sim else [0.,120.,160.,190.,245.])[o.tier])
	var before:int=d.cents
	var expected:=Orders.payment(o.quote,int(wrong),d.tech)
	good(Orders.settle(d))
	expect(c.slips.front().earned==expected and d.cents==before+expected,"receipt settles once")
	rejected(Orders.settle(d))
	expect(d.cents==before+expected,"no repeat credit")
	unique[id]=true
	hands+=1
	valid()
	if not sim:persist()

func forward():
	var c:Dictionary=d.career
	for counter in 20:
		var a:=Firm.next(d)
		var key:String=a[0]
		var step:int=a[1]
		if key not in Firm.PRICES:return
		var reason:=Firm.error(d,key,step)
		if reason:return
		var old:int=d.cents
		var base:int=d.books.capital
		capture_at(key+"-"+str(step))
		good(Firm.buy(d,key,step))
		rejected(Firm.buy(d,key,step))
		expect(d.cents>=Firm.reserve(d) and old==d.cents+d.books.capital-base,"purchase reconciled and rent safe")
		if key=="deeds":
			good(Firm.visit(d,step))
			if step==1:early_paid=d.books.paid
		if key=="machines":
			if step>=2:good(Line.switch(d,"counter",1))
			if step>=3:good(Line.switch(d,"pool",step-2))
			rejected(Line.switch(d,"pool",4))
		states[key+str(step)]=[d.day,d.books.paid,c.personal,c.cycles,d.cents]
		valid()
		if not sim:persist()
		if failed:return
	expect(false,"non-convergent unlocks")

func mutation_checks():
	var c:Dictionary=d.career
	for key in c:
		var bad:=d.duplicate(true)
		bad.career[key]=null
		expect(not Journal.valid(bad),"reject broken career "+key)
		bad.career.erase(key)
		if key=="treat":expect(Journal.valid(bad),"older profile loads before biscuit jar")
		elif key=="first_controller":
			var album=preload("res://campaign/album.gd")
			expect(Journal.valid(bad),"older career without a controller receipt")
			expect(album.story(bad,"signal")[2].begins_with("Three little pulses."),"unconfirmed memory leaves out Maya")
			expect(album.story(d,"signal")[2].contains("Maya"),"legacy replay left current caption intact")
			expect(album.narration_start(bad,"signal")>3.7 and album.narration_start(d,"signal")==0.,"caption and voice start together")
		elif key=="rework":
			# A returned, unmodified beacon now creates a reservation. After
			# payment, the empty history and its older absent form are identical.
			expect(c.rework.is_empty() and not c.active,"no costs or reservation remain after the last grant")
			expect(Journal.valid(bad) and not Orders.offer(bad,"beacon") and Orders.settle(bad)!="","older empty history cannot revive a paid beacon")
			bad.career.rework={"beacon":{"day":d.day,"roll":1}}
			expect(not Journal.valid(bad),"reject a new reservation after the final grant")
		else:expect(not Journal.valid(bad),"reject missing "+key)
	for key in Route.SHOP_ACCOUNTS:
		for field in ["day_start","books","week_start"]:
			var bad:=d.duplicate(true)
			bad[field].erase(key)
			expect(not Journal.valid(bad),"reject mixed ledger")
			if field=="books":
				bad=d.duplicate(true)
				bad.books[key]+=100
				bad.cents=Route.balance(bad.books)
				expect(not Journal.valid(bad),"reject fictitious receipt "+key)
	for patch in [{"site":-1},{"deeds":1},{"machines":4},{"optics":3},{"cycles":0},{"personal":2},{"load":NAN},{"load":INF},{"pool":4},{"output":[1,0,0,"1"]},{"active":{"ticket":{},"state":{}}},{"done":{"beacon":1}}]:
		var bad:=d.duplicate(true)
		bad.career.merge(patch,true)
		expect(not Journal.valid(bad),"reject "+str(patch))
	var forged:=d.duplicate(true)
	forged.career.records[0].tier=4
	forged.career.records[0].id="whorl"
	expect(not Journal.valid(forged),"reject alien line")
	forged=d.duplicate(true)
	forged.career.slips[0].earned+=7500
	expect(not Journal.valid(forged),"reject altered sale")
	valid()

func play(tech:bool,world_seed:int):
	states.clear()
	unique.clear()
	hands=0
	public_clock=0.
	early_paid=0
	shop=Season.new()
	shop.save_path=path
	good(shop.begin(tech,Repair.layout(),world_seed,true,true))
	d=shop.data
	var c:Dictionary=d.career
	valid()
	rejected(Firm.buy(d,"deeds",1))
	rejected(Firm.visit(d,2))
	rejected(Firm.finish(d))
	rejected(Line.switch(d,"auto",1))
	rejected(Orders.sign(d,"beacon",1))
	for day in range(1,51):
		if failed:break
		scenario="day "+str(day)+" seed "+str(world_seed)
		fill()
		pay_line()
		if c.deeds:
			good(Firm.visit(d,c.deeds))
			work_time(10.)
		if c.machines<2:local()
		else:
			work_time(160.)
			while d.queue and not failed:
				if not Line.can_route(d) and not c.pending:
					if c.machines<3:local()
					else:expect(false,"line rejected ordinary visit")
				else:work_time(95.)
		if failed:break
		if d.home.tier<1 and d.cents>W.COST[1]+Route.BILL and not W.upgrade_error(d,1):good(W.renovate(d,1))
		for i in 3:
			forward()
			if failed:break
			if c.machines and not sim:
				var clock:float=c.load
				good(Line.switch(d,"auto",0))
				work_time(5.)
				expect(c.load==clock,"line pause")
				good(Line.switch(d,"auto",1))
			if not c.optics or Orders.intake_closed(d):break
			var step:=Firm.next(d)
			var id:=""
			if step[0]=="home":break
			if step[0]=="signal":id=Orders.LAST
			elif step[0]=="flight":
				good(Line.switch(d,"pool",3))
				work_time(180.)
				continue
			else:
				for choice in Special.models(c.optics):
					if not c.done.has(choice):id=choice;break
				if not id:id=Special.models(c.optics)[i]
			hand(id)
			if failed:break
			if id=="beacon":break
		if failed:break
		pay_line()
		if shop.rent_due():good(shop.pay_rent())
		if c.done.has("beacon") and not c.homecoming:
			good(Firm.visit(d,0))
			capture_at("after")
			good(Firm.finish(d))
			rejected(Firm.finish(d))
			if not sim:mutation_checks()
			valid()
			capture_at("endless")
			if not sim:reference_receipt()
			expect(Firm.gallery(c).size()==8 and Firm.chapter(d)==8 and Firm.next(d)[0]=="endless","postgame")
			expect(not Orders.offer(d,"beacon"),"unique first contact")
			break
		if failed:break
		good(shop.close_day(true))
		valid()
		if not sim:persist()
		good(shop.next_day())
		expect(c.site==0 and c.today==0,"starts at home")
		valid()
	if not failed:
		expect(c.homecoming and unique.size()==13 and c.output[3]>0,"first contact through all 13 instruments")
		expect(c.machines==5 and c.neighbors>0 and c.cycles>0 and c.perfect<c.personal,"crew and challenge")
		expect(d.books.sponsor>0,"sponsor income")
		expect(c.deeds==2 and d.cents>=4850000 and d.books.bills>0,"stable business")
		if not sim:
			print("Unlocks ",states)
			print("Service income ",d.books," shipments ",c.output," perfect ",c.perfect," / ",c.personal)
		print("Route ",world_seed," Tech ",tech," day ",d.day," local ",d.books.paid," specialists ",hands," cycles ",c.cycles," assets ",Route.cash(d.books.capital)," cash ",Route.cash(d.cents))
		cohorts.append([world_seed,tech,early_paid,d.day,d.books.paid,hands,c.cycles,d.cents])
		persist()
		if Orders.intake_closed(d):open_another_shift()
		if shop.rent_due():good(shop.pay_rent())
		hand("whorl")
		good(shop.close_day(true))
		good(shop.next_day())
		persist()
		expect(c.homecoming and c.done.whorl>=2,"endless work")
	else:
		print("Stopped ",states," next ",Firm.next(d)," c ",c.get("cycles",-1)," on ",scenario," account ",d.books)

# Once a whole shop has been paid for, owning every tester must never
# require restarting the career to earn Borrowed Time. Replay a real
# postgame branch. Keep the original campaign and its receipts untouched.
func reference_receipt():
	if failed:return
	var original:=d
	d=original.duplicate(true)
	shop.data=d
	scenario="reference loan"
	good(Line.switch(d,"counter",0))
	good(Line.switch(d,"auto",0))
	good(shop.close_day(true))
	good(shop.next_day())
	fill()
	good(shop.accept_all())
	if shop.tray_count():good(shop.batch())
	const Evidence=preload("res://shop/merits.gd")
	expect(d.jobs.size()>=2 and Evidence.progress(d).own==4 and Evidence.progress(d).rental==0,"all testers earned before hiring")
	var own:Dictionary=d.gear.duplicate()
	if failed:return
	var chosen:Dictionary=d.jobs.front()
	var other:Dictionary=d.jobs[1]
	good(shop.take(chosen.id))
	supply_for(chosen)
	var account:Dictionary=d.duplicate(true)
	var tester:String=Catalog.TESTER[chosen.kind]
	rejected(shop.rent_tester(chosen.id))
	expect(account==d and Supply.reference_available(d,chosen),"regular loan cannot double charge owned gear")
	for probe in D.PROBES:
		var measured:Dictionary=chosen.duplicate(true)
		expect(D.observe(measured.repair,probe)[0],"first measurement")
		rejected(Supply.rent_for(d,measured,true))
		expect(not Supply.reference_available(d,measured) and not measured.loan,"no retroactive charge")
	expect(account==d,"attempts preserve real ticket")
	good(shop.rent_tester(chosen.id,true))
	rejected(shop.rent_tester(chosen.id,true))
	expect(not shop.equipment(chosen.id).has(tester) and shop.equipment(other.id)==own,"reservation isolated")
	expect(not other.loan and d.gear==own and d.cents==account.cents and not Evidence.progress(d).rental,"no fee on order")
	persist()
	good(shop.collect())
	rejected(shop.collect())
	rejected(shop.rent_tester(chosen.id,true))
	expect(shop.equipment(chosen.id)==own and chosen.loan=="collected" and not Evidence.progress(d).rental,"loan received, no early award")
	solve(chosen.repair)
	good(W._process_job(chosen.repair,d.stock,2))
	chosen.repair.casefile.automation=false
	verify(chosen.repair)
	good(shop.commit_repair())
	good(shop.store_device())
	var slip:=shop.receipt(chosen.id)
	expect(slip.hire==600 and slip.hire==Supply.RENTAL and not Evidence.progress(d).rental,"fee quoted only")
	expect(slip.total==slip.fee+slip.tip-slip.hire-slip.materials-slip.repaid,"actual amount net of hire")
	persist()
	if chosen.collect_on>d.day:
		if shop.rent_due():good(shop.pay_rent())
		good(shop.close_day(true))
		good(shop.next_day())
		fill()
	else:
		while is_finite(shop.next_eta()) and not failed:good(shop.wait_for_next())
	expect(d.pickups.size()==1 and d.pickups.front().id==chosen.id,"correct owner")
	if failed:return
	settle()
	expect(d.last.serial==chosen.serial and d.books.hire==600 and Evidence.progress(d).rental==1 and Evidence.progress(d).own==4,"fee and badge at return")
	rejected(shop.rent_tester(chosen.id,true))
	expect(d.gear==own and not other.loan and d.books.hire==600,"owned testers undisturbed")
	persist()
	print("Reference loan ",d.seed_value," ",chosen.kind," ",tester," paid once ",slip.hire," cents, pickup d",d.day)
	d=original
	shop.data=d
	shop.pop_events()
	shop.pop_bonuses()
	valid()

func run():
	if not OS.get_cmdline_user_args().has("--fixture"):quit(2);return
	path="user://routes_test.save"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--routes-at="):progress_dir=arg.trim_prefix("--routes-at=")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(progress_dir))
	sim=OS.get_cmdline_user_args().has("--pace")
	if not sim:distribution()
	savepoints=not sim
	if not failed:play(true,61429)
	savepoints=false
	if not failed:play(false,98345)
	if sim:
		for i in 30:
			if failed:break
			play(bool(i%2),i*9331+1991)
		if not failed:
			var f:=FileAccess.open(progress_dir+"pace.json",FileAccess.WRITE)
			f.store_string(JSON.stringify(cohorts))
			f.close()
	print("Career ",checks," checks, ",cohorts.size()," full careers, ",failed," errors")
	quit(int(failed>0))
