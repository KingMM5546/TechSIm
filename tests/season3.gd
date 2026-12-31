extends "res://tests/house.gd"
## Exercise the new case catalog, campaign and machine transactions apart from
## the render fixtures. Instruments/teardown suites test the physical input.
const D=preload("res://bench/diagnosis.gd")
const P=preload("res://bench/teardown.gd")
const W=preload("res://shop/workshop.gd")
const Dispatch=preload("res://shop/dispatch.gd")
var auto_count:=0
var pack_count:=0
var pair_count:=0
var count_faults:={}

func start(tech:=false):
	shop=Season.new()
	shop.save_path=path
	good(shop.begin(tech,Repair.layout(),72831,true))
	d=shop.data
	valid()
	expect(d.version==5 and d.home.tier==0 and W.level(d)==1,"starter workshop")
	expect(not d.powered and not d.gear.has("driver"),"manual first")
	expect(W.upgrade_error(d,1)!="","renovation has to be earned")

func solve(r:Dictionary,bad_guess:=false):
	var v:int=r.casefile.variant
	expect(not D.ready(r),"must operate a tool first")
	expect(not D.hypothesis(r,v)[0],"cannot guess blindly")
	for id in ["path","response","supply","load","visual"]:
		if D.ready(r) and r.casefile.before.size()<5 and bad_guess:
			expect(not D.hypothesis(r,(v+1)%8)[0],"inconsistent guess")
			expect(r.casefile.mistakes==1 and not D.ready(r),"recheck after wrong call")
			bad_guess=false
		expect(D.observe(r,id)[0],"measure "+id)
	expect(D.candidates(r)==1 and D.ready(r),"five distinct readings determine a fault")
	expect(D.hypothesis(r,v)[0],"evidence accepted")
	if r.stage=="isolate": expect(Service.apply(r,"isolate","hand",false,false,"",1.,-1,{})[0],"isolate")
	expect(r.stage=="loosen" and not r.tested,"safe to open")
	expect(D.valid(r),"diagnosed integrity")

func verify(r:Dictionary):
	expect(r.stage=="test" and not r.tested,"machine never tests")
	if r.has("kind"): expect(Service.apply(r,"isolate","hand",false,false,"",1.,-1,{})[0],"apply")
	var required:=D.requirements(r)
	for id in required:
		expect(not r.tested,"need all post checks")
		expect(D.observe(r,id)[0],"post "+id)
	expect(r.tested and D.valid(r),"valid verification")

func catalog():
	var total:=0
	var overlaps:=0
	for kind in Catalog.MODEL:
		for n in 8:
			scenario="catalog "+kind+" #"+str(n)
			var r:=Repair.fresh() if kind=="pad" else Service.fresh(kind)
			r.casefile=D.fresh(n,true,false,47)
			r.teardown=P.fresh(kind)
			if n in [3,5]:r.joint_mount=true
			var stock:=Catalog.blank()
			for k in stock:stock[k]=42
			for mask in range(1,32):
				var copy:Dictionary=r.duplicate(true)
				for i in 5:
					if mask&(1<<i): D.observe(copy,D.PROBES[i])
				var count:=D.candidates(copy)
				expect(count>0,"at least one plausible cause")
				if count>1:
					overlaps+=1
					expect(not D.ready(copy),"ambiguous evidence")
				else:
					var readings:Dictionary=copy.casefile.before
					var proof:bool="response" in readings or (readings.get("supply",false) and readings.get("visual",false)) or ("path" in readings and (
						("supply" in readings and (n in [2,3,5] or (n==0 and kind=="pad"))) or
						("load" in readings and n in [1,6])))
					if n in [2,3,5] or (n==0 and kind=="pad"):
						proof=proof and ("supply" in readings or "path" in readings or "load" in readings)
					expect(D.ready(copy)==(proof and readings.size()>=2 and true in readings.values()),"unique signal and functional baseline")
			solve(r,true)
			var error:=W._process_job(r,stock,2)
			if error:
				expect(false,"cycle stopped "+error)
				continue
			expect(D.valid(r),"no bad cycle persistence")
			expect(Repair.valid(r,d.layout) if kind=="pad" else Service.valid(r),"valid assembly")
			if n in [3,5]:
				var missing:Dictionary=r.duplicate(true)
				missing.erase("micro")
				expect(not P.valid(missing),"joint result must exist")
			verify(r)
			expect(Journal.repair_ok({"kind":kind,"repair":r},d.layout),"valid complete ticket")
			expect(P.cost(r)==P.kit_cost(n),"expected parts charge")
			total+=1
	print(total," fixture paths, ",overlaps," ambiguous test combinations correctly rejected.")
	expect(total==160,"full coverage")

func pay_line():
	for j in 16:
		if not d.pickups:
			if not is_finite(shop.next_eta()): break
			good(shop.wait_for_next())
			continue
		var before:int=d.skill.xp
		settle()
		expect(d.skill.xp==before+d.last.xp,"one grant")
		expect(d.last.total==d.last.fee+d.last.tip-d.last.materials-d.last.repaid-d.last.hire,"receipt sums")
		expect(d.last.response==Season.Lines.line(d.last.name,d.last.voice),"matching performance")
	expect(not d.pickups and not is_finite(shop.next_eta()),"counter cleared")

func supply_for(j:Dictionary):
	var cart:={}
	var dock:String=Catalog.TESTER[j.kind]
	if not shop.equipment(j.id).has(dock):cart[dock]=1
	for key in shop.shortage(j.id):cart[key]=cart.get(key,0)+1
	if cart and Supply.check(d,cart,true) and cart.has(dock):
		good(shop.rent_tester(j.id))
		good(shop.collect())
		cart.erase(dock)
	if cart:
		good(shop.order(cart,true))
		good(shop.collect())
	expect(shop.equipment(j.id).has(dock) and not shop.shortage(j.id),"correct gear and stock")

func machine(j:Dictionary):
	var r:Dictionary=j.repair.duplicate(true)
	var inventory:Dictionary=d.stock
	var before:Dictionary=d.stock.duplicate(true)
	var serial:int=j.serial
	good(W.start(d,serial,2))
	expect(W.busy(d,j) and not d.carried,"bay locked")
	rejected(shop.take(j.id))
	good(W.advance(d,2.))
	good(W.toggle(d,serial,false))
	good(W.advance(d,120.))
	expect(d.skill.cell.elapsed==2. and j.repair==r,"pause freezes")
	valid()
	if auto_count<2:persist()
	good(W.toggle(d,serial,true))
	expect(not W.busy(d,j) and d.stock==before and j.repair==r,"cancel returns all")
	good(shop.take(j.id))
	good(W.start(d,serial,2))
	expect(W.advance(d,55.).begins_with("Bay "),"automated completion")
	expect(is_same(d.stock,inventory),"other workbench still observes machine inventory")
	expect(not d.skill.cell and j.repair.casefile.automation,"cycle committed")
	valid()
	good(shop.take(j.id))
	auto_count+=1

func season(tech:bool):
	start(tech)
	for day in range(1,29):
		scenario="d"+str(day)+(" engineering" if tech else " cozy")
		fill()
		pay_line()
		valid()
		if not d.queue:expect(false,"no customers");return
		var list:=shop.waiting()
		pair_count+=list.size()-d.queue.size()
		good(shop.accept_all())
		expect(d.jobs.size()==list.size(),"batch accepted every item")
		if d.skill.sort:expect(not shop.tray_count(),"sort")
		elif shop.tray_count():good(shop.batch())
		valid()
		for j in d.jobs.duplicate():
			if j.ready:continue
			scenario="d"+str(day)+" "+j.kind+" "+str(j.repair.casefile.variant)
			good(shop.take(j.id))
			supply_for(j)
			valid()
			var bad:bool=j.serial%9==0
			rejected(W.start(d,j.serial,0))
			solve(j.repair,bad)
			var topic:=W.recipe(j.kind,j.repair.casefile.variant)
			count_faults[topic]=true
			valid()
			if not W.task_error(d,j,2):machine(j)
			else:
				# Use the same assembly actions as the station on an isolated test
				# ticket, mark this as hand work for the purpose of XP validation.
				var result:=W._process_job(j.repair,d.stock,2)
				if result:expect(false,result);return
				j.repair.casefile.automation=false
				if j.repair.casefile.variant:pack_count+=1
			verify(j.repair)
			good(shop.commit_repair())
			valid()
			if bad:expect(shop.receipt(j.id).score==(91 if tech else 97),"error penalty")
			good(shop.store_device())
			good(shop.tick(20.))
			pay_line()
			if failed>0:return
		if shop.rent_due():
			good(shop.pay_rent())
			rejected(shop.pay_rent())
			print("Day ",day, " held ", Route.cash(d.cents)," after rent · ",d.skill.xp," XP · ",d.books.paid," paid · ",d.skill.cycles," automated")
		var next:int=d.home.tier+1
		if next<=3 and not W.upgrade_error(d,next) and d.cents>=W.COST[next]+Route.BILL:
			good(W.renovate(d,next))
			rejected(W.renovate(d,next))
			print("Tier ",next," day ",day," at XP ",d.skill.xp)
		good(shop.close_day())
		persist()
		good(shop.next_day())
		valid()
		if failed>0:return
	expect(d.books.bills==Route.BILL*4 and d.home.tier==3 and d.skill.cycles>0 and d.counts.size()==20,"campaign progression")

func fixtures():
	scenario="paired pickup"
	start(true)
	fill()
	expect(d.queue.size()==4 and shop.waiting().size()==5,"two from one visitor")
	good(shop.accept())
	good(shop.accept(false,true))
	expect(d.jobs.size()==2 and d.jobs.back().kind=="pad" and d.jobs.back().repair.casefile.variant==1,"choose extra alone")
	rejected(shop.accept(true))
	persist()
	var broken:Dictionary=d.duplicate(true)
	broken.jobs[0].repair.casefile.variant=91
	expect(not Journal.valid(broken),"invalid fault")
	broken=d.duplicate(true)
	broken.home.tier=3
	expect(not Journal.valid(broken),"unpaid upgrade")
	broken=d.duplicate(true)
	broken.skill.cell={"serial":1,"elapsed":0.5,"task":2,"paused":false}
	expect(not Journal.valid(broken),"unauthorized cell")

func run():
	if not OS.get_cmdline_user_args().has("--fixture"):quit(2);return
	path="user://campaign3_test.save"
	fixtures()
	catalog()
	if not failed:season(false)
	if not failed:season(true)
	print(count_faults.size()," recipes visited / ",auto_count," repeats / ",pack_count," alternative hand jobs / ",pair_count," pairs.")
	print("Campaign ",checks," checks, ",failed," errors")
	quit(1 if failed else 0)
