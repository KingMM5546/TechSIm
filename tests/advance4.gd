extends SceneTree
## Local, editor-only. All journal writes are under res://build/four.
## The constructed fixture assigns only model, base symptom and same-day promise
## on existing unaccepted visits. Every job, cent, stock movement, part, damage,
## diagnosis, confirmation, schedule, fee and withdrawal uses the game rules.
const Season=preload("res://shop/season.gd")
const Route=preload("res://shop/route.gd")
const Catalog=preload("res://shop/catalog.gd")
const Supply=preload("res://shop/supply.gd")
const Journal=preload("res://shop/journal.gd")
const Repair=preload("res://bench/repair.gd")
const Fit=preload("res://bench/service.gd")
const D=preload("res://bench/diagnosis.gd")
const P=preload("res://bench/teardown.gd")
const Bench=preload("res://bench/bench.gd")
const F=preload("res://bench/fasteners.gd")
const W=preload("res://shop/workshop.gd")
const Streets=preload("res://campaign/streets.gd")
const SAVE="res://build/four/advance/kit.save"
var shop
var d:Dictionary
var errors:=0
var checks:=0
var scenario:=""
var legacy:=false
var bends:=0
var partial:=false
var original:Dictionary
var damaged:Dictionary

func _initialize():
	var args:=OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or "--fixture" not in args:
		printerr("FAIL local editor --fixture only")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE.get_base_dir()))
	run.call_deferred()

func expect(ok:bool,why:String):
	checks+=1
	if ok:return
	errors+=1
	if errors<6:printerr("FAIL ",scenario," ",why," day ",d.get("day",-1)," cash ",d.get("cents",-1))

func good(err:String):
	expect(err.is_empty(),err)

func legal():
	expect(shop.save_path==SAVE and Journal.valid(d),"campaign journal or guard")
	expect(Route.balance(d.books)==d.cents and d.cents>=0,"balance")

func report(label:String):
	print(label," day ",d.day," till ",Route.cash(d.cents)," Kit ",Route.cash(Supply.tab(d))," swabs ",d.stock.swab," paste ",d.stock.paste," open tickets ",d.jobs.size()," intakes ",d.visits.size()," pickups ",d.pickups.size()," returns ",d.books.paid)

func arrive():
	good(shop.open())
	good(shop.tick(90.))
	shop.pop_events()
	legal()

func promise(o:Dictionary,kind:String):
	o.kind=kind
	o.variant=0
	o.same=true

func diagnose(j:Dictionary):
	good(shop.take(j.id))
	if not shop.equipment(j.id).has(Catalog.TESTER[j.kind]):
		good(shop.rent_tester(j.id))
		good(shop.collect())
	var r:Dictionary=j.repair
	for id in ["response","path","load","visual","supply"]:
		expect(D.observe(r,id)[0],"reading "+id)
	expect(D.ready(r) and D.candidates(r)==1,"public observations identify the fault")
	expect(D.hypothesis(r,0)[0],"base repair consistent")
	if r.stage=="isolate":expect(Fit.apply(r,"isolate","hand",true,false,"",1.,-1,d.stock)[0],"isolate")
	expect(r.stage=="loosen","opened safe first step")
	good(shop.commit_repair())
	legal()

func operate(b,id:String,tool:String,end:=""):
	if errors:return
	b.tool=tool
	for attempt in (2 if P.is_stud(id) else 1):
		var result:Array=b._operate(id,true,end,120.,100.)
		expect(result[0],"bench "+id+" "+str(result))

func overrepair(j:Dictionary):
	var r:Dictionary=j.repair
	var b:=Bench.new()
	b.r=r
	b.wide=true
	b.parts=true
	b.tech=true
	b.powered=false
	b.stock=d.stock
	operate(b,"td_wire","tweezers")
	for id in P.removal_order(r):
		for stud in P.studs(r,id):operate(b,stud,"driver")
		operate(b,id,"hand")
	for stud in P.studs(r,"td_main"):operate(b,stud,"driver")
	operate(b,"td_main","hand")
	expect(P.lifted(r) and not P.soldered(r),"ordinary service board")
	if bends:
		# Force the keeper, then straighten it each time. The real warning
		# must precede every bent clip and each adds 50 cents in rework.
		for n in bends:
			b.tool="hand"
			var warning:Array=b._operate("td_card",true,"",120.,100.)
			expect(not warning[0] and warning.back()=="warning","keeper warning")
			operate(b,"td_card","hand")
			expect(r.teardown.bends==n+1 and r.teardown.damage=="td_card","bent keeper")
			operate(b,"td_card","tweezers")
	# Use the real Bench operation to book each unneeded part and mistake.
	operate(b,"td_edge","cleaner")
	operate(b,"td_link","tweezers")
	operate(b,"td_new_link","tweezers")
	operate(b,"stud_card_0","driver")
	operate(b,"td_gate","pick")
	operate(b,"td_card","hand")
	operate(b,"td_new_card","hand")
	operate(b,"td_gate","pick")
	operate(b,"stud_card_0","driver")
	operate(b,"td_main","hand")
	for stud in P.studs(r,"td_main"):operate(b,stud,"driver")
	operate(b,"td_wire","tweezers","td_socket")
	for id in P.refit_order(r):
		operate(b,id,"hand")
		for stud in P.studs(r,id):operate(b,stud,"driver")
	# Detached fixture does not call Bench.start(). Reclaim its six childless nodes.
	for node in [b.camera,b.key_light,b.panel_light,b.optical_mask,b.pointer,b.held]:
		if is_instance_valid(node) and not node.get_parent():node.free()
	b.free()
	if errors:return
	print("Mouse extras ",r.casefile.strikes," charge ",Route.cash(P.cost(r)))
	expect(P.closed(r) and P.cost(r)==805+50*bends and r.casefile.mistakes>=3,"three unnecessary interventions")
	legal()

func finish_repair(j:Dictionary,unneeded:=false):
	var r:Dictionary=j.repair
	expect(j.id==d.carried and shop.kit_guard(j.id)=="","guard allows supplies on this ticket")
	for i in 4:
		for half in 2:expect(F.turn(r,i,-1,true,false)[0],"loosen")
	# Compress only the pointer path and test animation. The public commands
	# still require every fastener, an open board, service tools and stock.
	expect(Fit.apply(r,"rear","pick",true,false,"",1.,-1,d.stock)[0],"remove cover")
	if unneeded:overrepair(j)
	if errors:return
	for ix in 40:
		if Fit.done(r):break
		var step:=Fit.current(r)
		var action:=Fit.apply(r,step[0],step[1],true,false,Fit.drag_target(j.kind,step[0]),120.,-1,d.stock,100.,shop.kit_guard.bind(j.id))
		expect(action[0],"service motion "+str(action))
		if errors:return
	expect(Fit.done(r),"factory steps finished")
	expect(Fit.apply(r,"cover","hand",true,false,"",0.,-1,d.stock)[0],"cover on")
	for i in 4:
		for half in 2:expect(F.turn(r,i,i,true,false)[0],"tighten")
	expect(Fit.apply(r,"isolate","hand",true,false,"",1.,-1,d.stock)[0],"power on")
	for probe in D.requirements(r):expect(D.observe(r,probe)[0],"confirm "+probe)
	expect(r.tested and not r.casefile.automation,"verified manual")
	good(shop.commit_repair())
	good(shop.store_device())
	if errors:return
	legal()
	good(shop.tick(55.))
	expect(d.pickups and d.pickups.front().id==j.id,"owner arrives")
	if errors:return
	good(shop.take(j.id))
	var slip:Dictionary=shop.receipt(j.id)
	print("Pickup ",j.kind," mark ",slip.score," fee ",slip.fee," parts ",slip.materials," sponsor ",slip.sponsor," tab charge ",slip.repaid," cash ",slip.total)
	if partial and unneeded:
		expect(slip.score==76 and slip.fee==1550 and not slip.materials and slip.repaid==1550 and not slip.total,"underfunded pickup")
		good(Journal.write(SAVE.get_base_dir()+"/claim.save",d))
	elif bends and not legacy and unneeded:
		expect(slip.score==76 and slip.fee==1550 and slip.materials==900 and slip.repaid==650 and slip.total==0 and slip.sponsor==0,"owner priority, no cash gain")
	elif unneeded:
		expect(slip.score==76 and slip.fee==1550 and slip.materials==805+50*bends and slip.repaid==745-50*bends and slip.total==0 and slip.sponsor==0,"partial repayment receipt")
	good(shop.pay())
	shop.pop_events()
	legal()

func spend():
	# Lawful early reinvestment. Renovate, then order only permanent gear,
	# reserved flex or tape. No synthetic debit and no swab or paste purchase.
	if not W.upgrade_error(d,1):good(W.renovate(d,1))
	for rushes in 9:
		for mask in 64:
			var cart:={}
			for i in Supply.GEAR.size():
				if mask&(1<<i):cart[Supply.GEAR[i]]=1
			for tape in 4:
				for flex in 3:
					var trial:Dictionary=cart.duplicate()
					if tape:trial.tape=tape
					if flex:trial.ribbon=flex
					if rushes>trial.size() or Supply.subtotal(trial)+rushes*Supply.RUSH!=d.cents:continue
					print("Operating purchases beyond first renovation ",trial," rush trips ",rushes)
					var keys:=trial.keys()
					for k in rushes:
						var key:String=keys[k]
						good(shop.order({key:trial[key]},true))
						trial.erase(key)
					if trial:good(shop.order(trial,false))
					if Supply.manifest(d):good(shop.collect())
					legal()
					return
	expect(false,"exactly spendable legal balance")

func establish():
	scenario="working startup"
	shop=Season.new()
	shop.save_path=SAVE
	var world:=61429
	while Streets.festival({"day":1,"seed_value":world}) in [1,6,7,8]:world+=1
	good(shop.begin(true,Repair.layout(),world,true,true))
	d=shop.data
	expect(d.cents==1200 and d.stock.swab==2 and d.stock.paste==1,"normal opening")
	print("Constructed offers only, world ",world," first day unsponsored pair")
	arrive()
	good(shop.decline())
	var pair:Dictionary=shop.offer()
	expect(not pair.extra.is_empty(),"real pair")
	if errors:return
	promise(pair,"mouse")
	promise(pair.extra,"pc")
	good(shop.accept(true))
	while d.queue and not errors:good(shop.decline())
	good(shop.batch())
	for j in d.jobs.duplicate():
		diagnose(j)
		if errors:return
		finish_repair(j)
		if errors:return
	report("After two handovers")
	expect(d.stock.swab==0 and d.stock.paste==0 and d.books.paid==2 and not d.jobs,"ordinary opening depletion")
	spend()
	if errors:return
	good(shop.close_day())
	good(shop.next_day())
	if Supply.manifest(d):good(shop.collect())
	expect(d.cents==0 and not d.orders and d.home.tier<2 and not d.career.deeds,"no spare funds or outside income")
	legal()

func blocked_offers(first:bool):
	var names:=["pc","mouse","reader","phone","laptop"] if first else ["mouse","handheld","console","reader","phone"]
	var ix:=0
	for visit in d.visits:
		for item in [visit,visit.extra]:
			if item:
				promise(item,names[ix])
				ix+=1
	good(shop.accept_all())
	if shop.tray_count():good(shop.batch())
	legal()

func reopen():
	var current:=d.duplicate(true)
	good(Journal.write(SAVE,d))
	good(shop.load_game())
	d=shop.data
	expect(current==d and not shop.recovered,"stable credit and inventory after reload")
	original=shop.serial(original.serial)
	damaged=shop.serial(damaged.serial) if damaged else {}
	legal()

func priority():
	var hold:String=shop.kit_guard(damaged.id)
	expect(hold.contains("bay 01") and shop.kit_guard(original.id)=="","correct owner and clear message")
	d.jobs.reverse()
	expect(shop.bench_candidate().serial==original.serial,"shelf points to the financed job first")
	d.jobs.reverse()
	for invalid in [0,-1,str(original.serial),d.serial,false]:
		var invalid_save:=d.duplicate(true)
		invalid_save.kit_serial=invalid
		expect(not Journal.valid(invalid_save),"invalid reservation key")
	# Single-variable arm checks deliberately give a private clone trained
	# arms and one more swab. They do not grant gear or stock to the career.
	var probe:=d.duplicate(true)
	probe.home.tier=3
	var ticket:=W.find_job(probe,damaged.serial)
	probe.skill.training[W.Book.lesson_key(ticket.kind,0)]=true
	expect(W.start(probe,ticket.serial,2)==hold and not probe.skill.cell,"arms cannot load the reserved swab")
	probe.stock.swab+=1
	expect(not Supply.reserved_error(probe,ticket),"spare is free")
	good(W.start(probe,ticket.serial,2))
	var ready:=probe.duplicate(true)
	var completed:=W.advance(ready,300.)
	expect(completed.begins_with("Bay ") and ready.stock.swab==1,"arms can use a spare")
	probe.stock.swab-=1
	var stopped:=W.advance(probe,300.)
	expect(stopped.ends_with(hold) and probe.stock.swab==1 and not probe.skill.cell,"finish-time stock check")
	expect(d.stock.swab==1,"probe did not touch live stock")
	legal()

func finance():
	scenario="one Kit advance"
	arrive()
	blocked_offers(true)
	original=shop.job(1)
	damaged=shop.job(2)
	diagnose(original)
	var terms:=Supply.emergency(d,original)
	expect(not terms.is_empty() and terms.credit and terms.total==1075,"PC emergency quote")
	if errors:return
	good(shop.emergency_order(terms))
	expect(d.kit_serial==original.serial and not shop.emergency_order(terms).is_empty(),"one open reservation")
	reopen()
	good(shop.collect())
	expect(Supply.tab(d)==1075 and d.stock.swab==1 and d.stock.paste==1,"Kit supplied PC")
	legal()
	diagnose(damaged)
	if errors:return
	print("Swab use guard for the other mouse: ",shop.kit_guard(damaged.id))
	if not legacy:
		reopen()
		priority()
		if errors:return
		good(shop.take(original.id))
		finish_repair(original)
		expect(not Supply.tab(d) and d.cents>0 and not d.has("kit_serial"),"protected stock cleared tab")
		return
	# Simulate the previous save format. It had the accounting entries
	# and no serial on the advance. Never retarget its existing stock.
	d.erase("kit_serial")
	reopen()
	expect(not shop.kit_guard(damaged.id),"old save before diversion")
	finish_repair(damaged,true)
	if errors:return
	expect(Supply.tab(d)==330+50*bends and not d.cents and d.stock.paste==1 and not d.stock.swab,"partial tab persists")
	report("After partial repayment")

func check_full():
	scenario="old career with residual tab"
	for j in d.jobs.duplicate():
		if not j.repair.casefile.diagnosed:diagnose(j)
		if errors:return
		if d.carried:good(shop.store_device())
	legal()
	report("Full shelf")
	expect(not shop.slots_free() and not d.orders and not d.pickups and not d.visits and not d.skill.cell,"no other appointments")
	expect(not d.career.machines and not d.career.optics and d.home.tier<2,"no other income source")
	for j in d.jobs:
		expect(shop.shortage(j.id)==["swab"],"exact missing material")
		expect(not j.ready and not j.repair.tested,"no return")
	expect(not Supply.check(d,{"swab":1},false).is_empty(),"no ordinary overnight credit")
	expect(not Supply.check(d,{"swab":1},true).is_empty(),"no cash for rush")
	good(shop.take(original.id))
	var quote:=Supply.emergency(d,original)
	print("Actual phone quote ",quote," bench prompt ",shop.kit_guard(original.id))
	var total:=980+50*bends
	expect(quote and quote.credit and quote.prior==total-650 and quote.total==650,"transparent capped recovery")
	if errors:return
	expect(not shop.kit_guard(original.id),"phone is available")
	var forged:=quote.duplicate(true)
	forged.prior=0
	expect(not shop.emergency_order(forged).is_empty(),"do not conceal debt")
	var excess:=d.duplicate(true)
	excess.books.credit+=Supply.MAX_TAB-quote.prior+1
	expect(not Supply.express_quote(excess,original),"one cent over the cap")
	var waiting:=d.duplicate(true)
	waiting.jobs.pop_back()
	expect(not Supply.stranded(waiting),"room for tomorrow")
	waiting.day=7
	expect(Supply.stranded(waiting),"last Sunday intake gone, vacant bay cannot earn")
	waiting.orders=[{"day":8,"items":{"swab":1}}]
	var monday:=Supply.express_quote(waiting,original)
	expect(monday.get("total")==Supply.RUSH and monday.move=={"swab":1},"bring Monday's paid stock forward")
	waiting.orders[0].day=7
	expect(not Supply.stranded(waiting),"collect today's parcel before borrowing")
	waiting.orders=[]
	waiting.visits=[{}]
	expect(not Supply.stranded(waiting),"do not advance before last visit")
	if total>Supply.MAX_TAB:
		var saved:=d.duplicate(true)
		var serial:int=original.serial
		partial=true
		bends=0
		var mouse:Dictionary={}
		for j in d.jobs:
			if j.kind=="mouse":mouse=j
		expect(not mouse.is_empty(),"second rescue choice")
		if errors:return
		good(shop.take(mouse.id))
		good(Journal.write(SAVE.get_base_dir()+"/offer.save",d))
		good(shop.emergency_order(Supply.emergency(d,mouse)))
		good(shop.collect())
		finish_repair(mouse,true)
		expect(Supply.tab(d)==30 and not d.has("kit_serial") and not d.cents,"carry the last thirty cents")
		expect(shop.kit_guard(original.id).contains("tomorrow"),"four unfinished jobs, next day guidance")
		good(Journal.write(SAVE.get_base_dir()+"/remaining.save",d))
		expect(Journal.load_good(SAVE.get_base_dir()+"/remaining.save").data==d,"partial repayment loads")
		partial=false
		bends=12
		shop.data=saved
		d=saved
		original=shop.serial(serial)
		legal()
		if errors:return
	good(shop.emergency_order(quote))
	expect(not shop.emergency_order(quote).is_empty(),"no duplicate order")
	expect(Supply.tab(d)==total,"combined balance")
	if total>Supply.MAX_TAB:
		expect(d.kit_carry==quote.prior and d.kit_serial==original.serial,"old balance tracked separately")
		for bad in [0,-1,"930",1,Supply.MAX_TAB+1]:
			var invalid:=d.duplicate(true)
			invalid.kit_carry=bad
			expect(not Journal.valid(invalid),"tampered carry")
		var lost:=d.duplicate(true)
		lost.erase("kit_serial")
		expect(not Journal.valid(lost),"no high balance unless protected")
		lost=d.duplicate(true)
		lost.erase("kit_carry")
		expect(not Journal.valid(lost),"must record old balance on high tab")
	else:expect(not d.has("kit_carry"),"ordinary tab unchanged")
	reopen()
	if total>Supply.MAX_TAB:
		good(shop.close_day())
		good(shop.next_day())
		expect(d.day_start.credit-d.day_start.repaid==total,"old balance carried into daily figures")
		reopen()
		arrive()
		good(shop.take(original.id))
	good(shop.collect())
	finish_repair(original)
	expect(d.last.repaid==total and not Supply.tab(d) and not d.has("kit_serial") and d.cents>0 and shop.slots_free()>0,"paid PC and freed bay")
	report("Cleared")
	legal()
	var settled:=d.duplicate(true)
	good(Journal.write(SAVE,d))
	good(shop.load_game())
	d=shop.data
	expect(d==settled and not shop.recovered and d.last.repaid==total,"settled receipt and day baseline reload")

func difficult_return():
	bends=2
	legacy=false
	establish()
	if errors:return
	scenario="financed ticket with clip damage and excess rework"
	arrive()
	blocked_offers(true)
	original=shop.job(2)
	diagnose(original)
	var terms:=Supply.emergency(d,original)
	expect(terms and terms.credit and terms.total==650,"one financed swab")
	if errors:return
	good(shop.emergency_order(terms))
	good(shop.collect())
	finish_repair(original,true)
	expect(not d.cents and not Supply.tab(d) and not d.has("kit_serial"),"damaged owner left no residual balance")
	legal()

func run():
	for run_id in 3:
		legacy=run_id>0
		bends=12 if run_id==2 else 0
		establish()
		if not errors:finance()
		if errors:break
		if legacy:
			scenario="fill remaining shelf space"
			for i in 2:
				if not shop.slots_free():break
				good(shop.close_day())
				good(shop.next_day())
				arrive()
				blocked_offers(false)
			if not errors:check_full()
	if not errors:difficult_return()
	print("PASS" if not errors else "FAIL"," Kit priority and old-save recovery ",checks," checks ",errors," errors")
	quit(int(errors>0))
