extends SceneTree
# All fixture files are under build/three/qa-review3. No main scene, no user data.
const Bench=preload("res://bench/bench.gd")
const Supply=preload("res://shop/supply.gd")
const Shop=preload("res://shop/season.gd")
const Book=preload("res://shop/journal.gd")
const Pad=preload("res://bench/repair.gd")
const Service=preload("res://bench/service.gd")
const D=preload("res://bench/diagnosis.gd")
const W=preload("res://shop/workshop.gd")
const Fast=preload("res://bench/fasteners.gd")
const PRIVATE_DIR="res://build/three/qa-review3"
var failures:=0
var checks:=0
var bad_setup:=0

func check(c:bool,label:String):
	checks+=1
	if not c:
		failures+=1
		print("OBSERVATION ",label)

func require(c:bool,label:String):
	if not c:
		bad_setup+=1
		printerr("FAIL fixture setup ",label)

func good(note:String):
	require(note=="",note)

func solve(shop,idx:int):
	var ticket:Dictionary=shop.job(idx)
	var r:Dictionary=ticket.repair
	for probe in D.PROBES:require(D.observe(r,probe)[0],"measure "+probe)
	require(D.hypothesis(r,r.casefile.variant)[0],"diagnose")
	if r.stage=="isolate": require(Service.apply(r,"isolate","hand",false,false,"",0.,-1,{})[0],"isolate")
	# Only preliminary work to create a lawful tested fixture is time-compressed.
	good(W._process_job(r,shop.data.stock,2))
	r.casefile.automation=false
	if r.has("kind"):require(Service.apply(r,"isolate","hand",false,false,"",0.,-1,{})[0],"restore")
	for probe in D.requirements(r):require(D.observe(r,probe)[0],"verify "+probe)
	require(Book.valid(shop.data),"prepared ticket")
	good(shop.store_device())


func visit(shop,desired:Array):
	good(shop.open())
	good(shop.tick(120.))
	while shop.data.pickups:
		good(shop.take(shop.data.pickups.front().id))
		good(shop.pay())
	while shop.data.queue:
		var v:Dictionary=shop.offer()
		var first:bool=v.kind in desired
		var second:bool=v.extra and v.extra.kind in desired
		if first or second:good(shop.accept(first and second,second and not first))
		else:good(shop.decline())
	print("Day ",shop.data.day," $",shop.data.cents," stock=",shop.data.stock," tasks=",shop.data.jobs.map(func(j):return j.kind)," valid=",Book.valid(shop.data))
	require(Book.valid(shop.data),"intake ledger")

func advance(shop):
	good(shop.close_day())
	good(shop.next_day())

func diagnose(shop,j):
	var r:Dictionary=j.repair
	require(shop.equipment(j.id).has(Shop.Catalog.TESTER[j.kind]),"available tester")
	for probe in D.PROBES:require(D.observe(r,probe)[0],"measure "+probe)
	require(D.hypothesis(r,r.casefile.variant)[0],"diagnose")
	good(shop.commit_repair())

func take_kind(shop,kind:String):
	for j in shop.data.jobs:
		if j.kind==kind:
			good(shop.take(j.id))
			return j
	require(false,"missing %s"%kind)
	return {}


var messages:=[]
func notice(msg:String,ok:bool):
	messages.append([msg,ok])

func changed(shop:Shop):
	good(shop.commit_repair())
	require(Book.valid(shop.data),"save after physical work")

func attach(shop:Shop,j:Dictionary)->Bench:
	var b:=Bench.new()
	var d:Dictionary=shop.data
	root.add_child(b)
	b.equipment=shop.equipment(j.id)
	b.supply_guard=shop.kit_guard.bind(d.carried)
	b.start(j.repair,d.layout,d.tech,d.powered,d.stock,true)
	b.feedback.connect(notice)
	b.changed.connect(changed.bind(shop))
	b.shortcut(KEY_G)
	require(b.connect_tester(),"dock")
	if not j.repair.casefile.diagnosed:
		for id in D.PROBES:require(b.observe(id),"observed "+id)
		require(b.hypothesis(0),"local diagnosis")
	require(b.verify("isolate"),"cut GPU feed")
	b.equip("driver")
	for i in 4:b.act("screw"+str(i),"",180.)
	b.equip("pick")
	require(preload("res://tests/seam4_input.gd").trace(b),"continuous seam")
	require(j.repair.stage=="inside","panel")
	return b

func swab(b:Bench,id:String):
	b.equip("swab")
	var pos:=b.target_at(id)
	require(pos.is_finite() and b.pick_at(pos)==id,"target "+id+" @ "+str(pos))
	if not pos.is_finite():return
	messages=[]
	preload("res://tests/swab4_input.gd").trace(b)
	print("Pointer swipe ",id," at ",pos," feedback ",messages)

func interact(b:Bench,id:String,tool:String):
	if b.tool!=tool:b.equip(tool)
	b.act(id,Service.drag_target(b.r.kind,id),120.,120.)

func trap():
	var shop:=Shop.new()
	shop.save_path=PRIVATE_DIR+"/tabs-%d.save"%OS.get_process_id()
	good(shop.begin(true,Pad.layout(),72831,true))
	var d:Dictionary=shop.data
	visit(shop,["mouse"])
	good(shop.take(1))
	solve(shop,1)
	advance(shop)
	visit(shop,["pc"])
	good(shop.take(1))
	good(shop.rent_tester(1))
	good(shop.collect())
	solve(shop,1)
	advance(shop)
	visit(shop,[])
	require(d.skill.bonuses.total==400,"both symptom-proof bonuses")
	require(d.cents==13375,"expected $133.75 including the two hand-service bonuses")
	good(W.renovate(d,1))
	good(shop.order({"signal":1,"thermal":1,"driver":1,"display":1,"lens":1,"tape":3},false))
	advance(shop)
	good(shop.collect())
	good(shop.equip_driver(true))
	visit(shop,["phone","laptop","reader"])
	advance(shop)
	visit(shop,["mini","gpu"])
	if bad_setup:return
	var a:Dictionary=take_kind(shop,"phone")
	diagnose(shop,a)
	var request=Supply.emergency(d,a)
	require(request.get("credit",false),"swab covered")
	good(shop.emergency_order(request))
	good(shop.collect())
	require(shop.shortage(a.id).is_empty(),"loan kit can repair phone")
	var b:Dictionary=take_kind(shop,"gpu")
	var r:Dictionary=b.repair

	print("GPU entry diagnosed=",r.casefile.diagnosed," stock=",d.stock," tab=",Supply.tab(d))
	var bench:=attach(shop,b)
	for step in 5:
		var instruction:Array=Service.current(r)
		interact(bench,instruction[0],instruction[1])
	require(r.step==5 and Service.current(r)[0]=="old","GPU cooler removed")
	var before:=d.duplicate(true)
	swab(bench,"old")
	check(messages.size()==1 and messages.front()==[shop.kit_guard(b.id),false],"Actual swipe receives Kit's guard")
	check(before==d,"Blocked swipe does not consume parts, change progress or cause a mistake")
	check(shop.shortage(a.id).is_empty() and d.stock.swab==1,"Phone stock protected")
	bench.free()
	good(shop.save_game())
	good(shop.load_game())
	d=shop.data
	a=take_kind(shop,"phone")
	bench=attach(shop,a)
	interact(bench,"shield","pick")
	interact(bench,"clump","tweezers")
	swab(bench,"socket_wipe")
	check(messages.size()==1 and messages.front()[1],"Legal swipe allowed for phone")
	check(d.stock.swab==0 and a.repair.step==3,"Legal swipe consumes exactly one swab and advances one step")
	interact(bench,"seal","pick")
	interact(bench,"guard","hand")
	interact(bench,"cover","hand")
	bench.equip("driver")
	for i in 4:
		bench.selected=i
		interact(bench,"screw"+str(i),"driver")
	bench.shortcut(KEY_G)
	require(bench.connect_tester(),"connect phone")
	require(bench.verify("isolate"),"apply bench feed")
	for id in D.requirements(a.repair):require(bench.observe(id),"Retest "+id)
	check(a.repair.tested,"Protected phone can be fully retested")
	bench.free()
	good(shop.store_device())
	if a.collect_on>d.day:advance(shop);good(shop.open())
	good(shop.tick(120.))
	good(shop.take(a.id))
	check(shop.pay()=="" and Supply.tab(d)==0 and d.last.repaid==650,"One phone pickup clears Kit's tab")
	check(shop.save_game()=="" and shop.load_game()=="" and shop.data.cents>0,"Post-recovery career reloads with spendable money")
	print("After pickup day ",d.day," remaining cash in cents ",d.cents," tab ",Supply.tab(d)," empty bays ",shop.slots_free()," valid ",Book.valid(d))
func _initialize():
	if not OS.has_feature("editor") or not "--fixture" in OS.get_cmdline_user_args():quit(2);return
	run.call_deferred()

func run():
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PRIVATE_DIR))!=OK:quit(2);return
	trap()
	print("Independent checks=",checks," nonconformances=",failures," bad fixture setup=",bad_setup)
	quit(int(failures>0 or bad_setup>0))
