extends SceneTree
const Season=preload("res://shop/season.gd")
const Journal=preload("res://shop/journal.gd")
const Repair=preload("res://bench/repair.gd")
const Service=preload("res://bench/service.gd")
const Supply=preload("res://shop/supply.gd")
var s:=Season.new()
var d:Dictionary
var errors:=0

func ok(msg:String):
	if msg or not Journal.valid(s.data):
		errors+=1
		print("FAIL command ",msg," valid=",Journal.valid(s.data))

func act(r:Dictionary,id:String,tool:String):
	var result:=Service.apply(r,id,tool,false,false,"",360,-1,d.stock)
	if not result.front():
		errors+=1
		print("FAIL ",result)
	ok(s.commit_repair())

func service(id:int):
	ok(s.take(id))
	var r:Dictionary=s.job(id).repair
	act(r,"power","hand")
	act(r,"isolate","hand")
	for i in 4:
		for _n in 2: act(r,"screw"+str(i),"driver")
	act(r,"rear","pick")
	for i in 40:
		if Service.done(r) or errors: break
		var step:=Service.current(r)
		act(r,step[0],step[1])
	act(r,"cover","hand")
	for i in 4:
		for _n in 2: act(r,"screw"+str(i),"driver")
	for code in ["isolate","power","load","signal"]: act(r,code,"hand")
	ok(s.store_device())

func visit(chosen:Array):
	ok(s.open())
	ok(s.tick(150))
	while d.pickups:
		ok(s.take(d.pickups.front().id))
		ok(s.pay())
		if errors:return
	while d.queue:
		if s.offer().kind in chosen: ok(s.accept())
		else: ok(s.decline())
		if errors:return
	print("Day ",d.day," cash ",d.cents," tickets ",d.jobs.map(func(j):return j.kind))

func sleep_day():
	ok(s.close_day())
	ok(s.next_day())

func run(trap:bool):
	ok(s.begin(false,Repair.layout(),633))
	d=s.data
	d.story=true
	visit(["mouse","console"])
	ok(s.rent_tester(2))
	ok(s.collect())
	service(1)
	service(2)
	sleep_day()
	visit([])
	if errors:return
	var cart:={"signal":1,"audio":1,"thermal":1,"display":1,"driver":1,"lens":1}
	if trap: cart.paste=1
	ok(s.order(cart,false))
	sleep_day()
	ok(s.collect())
	visit(["tv","handheld","phone"])
	sleep_day()
	visit(["laptop","reader"])
	for j in d.jobs: print(j.kind," missing ",s.shortage(j.id))
	print("Valid ",Journal.valid(d)," swab ",Supply.check(d,{"swab":1},false)," stock ",d.stock)
	if trap:
		ok(s.take(2))
		var terms:=Supply.emergency(d,s.job(2))
		verify(terms.get("total")==650 and terms.get("credit")==true,"$6.50 rush tab")
		var tampered:=terms.duplicate(true)
		tampered.total-=1
		var prior:=d.duplicate(true)
		verify(s.emergency_order(tampered)!="" and prior==d,"wrong price denied")
		ok(s.emergency_order(terms))
		verify(Supply.tab(d)==650 and d.cents==0 and d.stock.swab==0,"one tab, not collected")
		var placed:=d.duplicate(true)
		verify(s.emergency_order(terms)!="" and d==placed,"double order denied")
		var file:="user://kit_temporary.fixture"
		ok(Journal.write(file,d))
		verify(Journal.load_good(file).data==d,"save/load tab")
		ok(s.collect())
		verify(d.stock.swab==1 and Supply.tab(d)==650,"received one")
		ok(s.store_device())
		service(2)
		print("Day ",d.day," job2 scheduled ",s.job(2).collect_on," debt ",Supply.tab(d))
		sleep_day()
		visit([])
		verify(d.cents==6538 and d.last.repaid==650 and Supply.tab(d)==0,"paid $71.88 - $6.50")
		print("Day ",d.day," balance ",d.cents," repaid ",d.last.repaid," debt ",Supply.tab(d))
		
	else:
		ok(s.order({"swab":1},false))
		sleep_day()
		ok(s.collect())
		visit([])
		service(2)
		print("Day ",d.day," control job ready ",s.job(2).ready," valid ",Journal.valid(d))


func verify(result:bool,what:String):
	if not result: errors+=1
	print("OK " if result else "FAIL ",what)

func loan():
	ok(s.begin(false,Repair.layout(),633))
	d=s.data
	d.story=true
	visit(["radio"])
	ok(s.take(1))
	ok(s.order({"signal":1},false))
	ok(s.rent_tester(1))
	ok(s.collect())
	verify(not d.gear.has("signal") and s.equipment(1).has("signal"),"temporary loan today despite tomorrow paid delivery")
	ok(s.store_device())
	service(1)
	sleep_day()
	ok(s.collect())
	visit([])
	verify(d.gear.has("signal") and d.last.hire==600 and d.cents==3025,"permanent unit and loan fee")

func _initialize():
	if not OS.has_feature("editor") or "--fixture" not in OS.get_cmdline_user_args():
		quit(2)
		return
	s.save_path="user://kit_test_.fixture"
	run(true)
	run(false)
	loan()
	print("QA checks failed ",errors)
	quit(int(errors>0))