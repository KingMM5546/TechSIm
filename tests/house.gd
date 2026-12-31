extends SceneTree
## Inventory, money and calendar fixtures. Poses a completed device for payment
## tests. tests/build2.gd exercises the real bench inputs separately.
const Season=preload("res://shop/season.gd")
const Route=preload("res://shop/route.gd")
const Catalog=preload("res://shop/catalog.gd")
const Supply=preload("res://shop/supply.gd")
const Journal=preload("res://shop/journal.gd")
const Repair=preload("res://bench/repair.gd")
const Service=preload("res://bench/service.gd")
var shop:=Season.new()
var d:Dictionary
var checks:=0
var failed:=0
var scenario:=""
var path:="user://season-check.save"

func _initialize():
	call_deferred("run")

func expect(ok:bool,label:String):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",scenario," ",label," d",d.get("day",0)," ",d.get("phase","?")," cash ",d.get("cents",0))

func good(err:String):
	expect(err.is_empty(),err)

func start(tech:=false):
	shop=Season.new()
	shop.save_path=path
	good(shop.begin(tech,Repair.layout(),328))
	d=shop.data
	valid()
	expect(not d.powered and not d.gear.has("driver") and d.gear.has("inputs"),"starter kit")

func valid():
	expect(Journal.valid(d),"journal check")

func persist():
	valid()
	good(shop.save_game())
	var mirror:=Season.new()
	mirror.save_path=path
	good(mirror.load_game())
	expect(mirror.data==d,"reload matches")

func rejected(err:String):
	expect(not err.is_empty(),"a rejected command changed state")

func ready(j:Dictionary,all_checks:=true):
	# An isolated close-out fixture, bypassing mechanical input only.
	var r:Dictionary=j.repair
	r.stage="test"
	r.routed=all_checks or j.kind!="pad"
	r.connected=true
	r.tested=true
	if j.kind!="pad":
		r.step=Service.STEPS[j.kind].size()
		r.applied=true
		for key in Service.consumed(r): d.stock[key]-=1
		if all_checks: r.checks=["load","signal"]
	elif all_checks: r.checks=["left","right","dpad","buttons","led"]
	good(shop.commit_repair())
	valid()
	good(shop.store_device())
	valid()

func settle():
	var j:=shop.job(d.pickups.front().id)
	if d.carried!=j.id: good(shop.take(j.id))
	var amount:int=shop.receipt(j.id).total
	var before:int=d.cents
	good(shop.pay())
	expect(d.cents==before+amount,"payment delta")
	rejected(shop.pay())
	expect(d.cents==before+amount,"no duplicate payout")
	valid()

func fill():
	good(shop.open())
	while is_finite(shop.next_eta()): good(shop.wait_for_next())
	shop.pop_events()

func basics(tech:bool):
	scenario="first day "+str(tech)
	start(tech)
	rejected(shop.accept())
	rejected(shop.collect())
	rejected(shop.next_day())
	rejected(shop.equip_driver(true))
	rejected(shop.order({"driver":1},false))
	good(shop.open())
	rejected(shop.close_day())
	expect(d.queue.is_empty(),"no queue before arrival")
	good(shop.wait_for_next())
	expect(d.queue==["Maya"],"first greeting")
	good(shop.accept())
	good(shop.tick(48.0))
	expect(d.queue.size()==4,"four arrivals")
	good(shop.accept_all())
	expect(shop.slots_free()==0 and shop.tray_count()==5,"five reserved bays")
	rejected(shop.accept())
	persist()
	good(shop.take(1))
	expect(shop.tray_count()==0,"take also shelves the tray")
	good(shop.take(2))
	good(shop.take(1))
	ready(shop.job(1))
	rejected(shop.close_day())
	good(shop.wait_for_next())
	expect(d.pickups.size()==1,"owner returns once")
	good(shop.take(2))
	rejected(shop.pay())
	ready(shop.job(2))
	expect(shop.job(2).collect_on==2,"next-day appointment")
	settle()
	expect(d.cents==5575,"first receipt")
	rejected(shop.order({"lens":1,"thermal":1,"driver":1},true))
	good(shop.order({"driver":1},false))
	expect(d.cents==3075 and not d.powered,"driver bought for morning")
	rejected(shop.order({"driver":1},true))
	rejected(shop.collect())
	persist()
	good(shop.close_day())
	rejected(shop.close_day())
	good(shop.next_day())
	expect(d.day==2 and not d.powered and not d.gear.has("driver"),"no free equipment")
	good(shop.collect())
	rejected(shop.collect())
	expect(d.gear.has("driver") and not d.powered,"driver stays manual")
	good(shop.equip_driver(true))
	expect(d.powered,"deliberate equip")
	persist()
	good(shop.open())
	expect(d.visits.size()==2,"one free plus one returning")
	good(shop.tick(40.))
	good(shop.accept_all())
	expect(shop.slots_free()==0 and d.queue.size()==1,"slots respected")
	rejected(shop.accept())
	settle()
	good(shop.accept())
	expect(shop.slots_free()==0 and d.jobs.size()==5,"vacancy immediately reused")
	persist()

func risk():
	scenario="seven-day recovery"
	start()
	for day in 7:
		fill()
		while d.queue: good(shop.decline())
		if day<6:
			good(shop.close_day())
			good(shop.next_day())
	expect(shop.rent_due() and d.day==7,"weekly bill gate")
	rejected(shop.close_day())
	# Independent boundary probes. Leave the real ledger intact.
	var original:=d.duplicate(true)
	d.cents=Route.BILL-1
	rejected(shop.pay_rent())
	expect(d.cents==Route.BILL-1,"one cent short keeps all cash")
	d.cents=Route.BILL
	good(shop.pay_rent())
	expect(d.cents==0 and not shop.rent_due(),"exact payment")
	rejected(shop.pay_rent())
	shop.data=original
	d=shop.data
	persist()
	good(shop.surrender())
	expect(d.phase=="ended" and d.cents==1200,"failure is explicit")
	rejected(shop.open())
	rejected(shop.next_day())
	rejected(shop.order({"swab":1},true))
	persist()
	start()
	expect(d.day==1 and d.orders.is_empty() and d.gear.size()==1 and d.books.paid==0 and d.rep==50,"clean retry")

func failures():
	scenario="order guards and rental"
	start()
	fill()
	good(shop.accept_all())
	good(shop.take(3))
	var before:=d.duplicate(true)
	rejected(shop.order({"signal":2},false))
	rejected(shop.order({"unknown":1},false))
	rejected(shop.order({"tape":-1},true))
	rejected(shop.order({},false))
	expect(d==before,"failed purchases mutate nothing")
	good(shop.rent_tester(3))
	rejected(shop.rent_tester(3))
	expect(not shop.equipment(3).has("signal"),"rented meter uncollected")
	persist()
	good(shop.collect())
	expect(shop.equipment(3).has("signal") and not d.gear.has("signal"),"loan tied to ticket")
	ready(shop.job(3))
	good(shop.take(1))
	ready(shop.job(1))
	good(shop.wait_for_next())
	rejected(shop.close_day())
	good(shop.close_day(true))
	persist()
	good(shop.next_day())
	fill()
	expect(d.pickups.size()==2,"rescheduled overnight")
	while d.pickups:
		var j:=shop.job(d.pickups.front().id)
		if j.kind=="radio": expect(shop.receipt(j.id).hire==600,"loan deducted once")
		settle()
	good(shop.order({"swab":1,"driver":1},true))
	expect(not d.gear.has("driver"),"rush also waits for collection")
	good(shop.collect())
	expect(d.stock.swab==3 and d.gear.has("driver") and not d.powered,"explicit rush receipt")
	persist()
	var copy:=d.duplicate(true)
	copy.cents+=5
	expect(not Journal.valid(copy),"ledger mismatch")
	copy=d.duplicate(true)
	copy.jobs[0].repair.assignment=[0,0,0,1]
	expect(not Journal.valid(copy),"duplicated screws")
	d.story=not d.story
	persist()
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_32(8388607)
	file.close()
	var restored:=Season.new()
	restored.save_path=path
	good(restored.load_game())
	expect(restored.recovered and restored.data.story!=d.story,"verified backup")
	persist()

func campaign(tech:bool):
	scenario="four weeks "+str(tech)
	start(tech)
	var loop:=0
	for day in range(1,29):
		fill()
		while d.pickups: settle()
		good(shop.accept_all())
		if shop.tray_count(): good(shop.batch())
		var roster:Array=d.jobs.duplicate()
		for j in roster:
			if j.ready: continue
			good(shop.take(j.id))
			var cart:={}
			var test:String=Catalog.TESTER[j.kind]
			if not shop.equipment(j.id).has(test): cart[test]=1
			for key in shop.shortage(j.id): cart[key]=1
			if cart:
				if Supply.check(d,cart,true):
					if cart.has(test):
						good(shop.rent_tester(j.id))
						good(shop.collect())
						cart.erase(test)
				if cart:
					good(shop.order(cart,true))
					good(shop.collect())
			ready(j)
			loop+=1
			if loop%5==0: persist()
			good(shop.tick(20.))
			while d.pickups: settle()
		if shop.rent_due():
			good(shop.pay_rent())
			print("Full service week ",Route.week(d.day)," closed with ",Route.cash(d.cents)," after rent, ",d.books.paid," paid")
			rejected(shop.pay_rent())
		good(shop.close_day())
		persist()
		good(shop.next_day())
		valid()
		if day==5: expect(d.counts.size()==20,"all models obtainable")
	expect(d.books.bills==4*Route.BILL and d.books.paid>90 and d.counts.size()==20,"month ledger")

func counter_order():
	scenario="matching claims and last-minute pickup"
	start(true)
	fill()
	good(shop.accept_all())
	good(shop.take(4))
	ready(shop.job(4))
	good(shop.tick(1500.))
	good(shop.take(1))
	ready(shop.job(1))
	shop.job(1).repair.checks.erase("led")
	var slip:=shop.receipt(1)
	expect(slip.score==99 and slip.total==4375 and slip.late and slip.reputation==-5,"99% guaranteed tip after 5 PM")
	persist()
	good(shop.tick(50.))
	expect(d.pickups.front().id==4 and d.pickups.back().id==1,"notification order beats bay order")
	good(shop.take(1))
	var saved:=d.duplicate(true)
	rejected(shop.pay())
	expect(saved==d,"wrong claim unchanged")
	settle()
	expect(d.rep==50,"on-time claim stays on time")
	settle()
	expect(d.rep==45 and d.last.total==4375,"late pickup pays once")
	persist()
	good(shop.close_day())
	good(shop.next_day())
	fill()
	while d.queue: good(shop.decline())
	var previous:int=shop.job(3).due
	good(shop.close_day())
	good(shop.next_day())
	fill()
	expect(shop.job(3).due==previous and shop.late(shop.job(3)),"deadline carried across nights")

func on_sunday():
	scenario="morning pickup before Sunday rent"
	start()
	for i in 6:
		fill()
		if i==0: good(shop.accept())
		while d.queue: good(shop.decline())
		good(shop.close_day())
		good(shop.next_day())
	good(shop.take(1))
	ready(shop.job(1))
	expect(shop.job(1).collect_on==7 and shop.job(1).arrival==-1.,"Sunday before the shutter rises")
	persist()
	fill()
	expect(d.pickups.size()==1,"Sunday appointment")
	settle()
	expect(d.cents==5575 and shop.rent_remaining()==12425,"funds available for Rosa")

func rainy_day():
	scenario="credit and combined deliveries"
	start()
	fill()
	good(shop.accept_all())
	good(shop.order({"signal":1},false))
	good(shop.rent_tester(3))
	good(shop.collect())
	good(shop.take(3))
	expect(shop.equipment(3).has("signal") and not d.gear.has("signal"),"loan until purchased gear arrives")
	ready(shop.job(3))
	good(shop.take(2))
	ready(shop.job(2))
	good(shop.take(5))
	good(shop.rent_tester(5))
	good(shop.collect())
	ready(shop.job(5))
	expect(not d.cents and not d.stock.swab,"empty till")
	# All slots are now reserved. A ready job can be held overnight.
	good(shop.close_day())
	good(shop.next_day())
	good(shop.collect())
	expect(d.gear.has("signal"),"own meter next morning")
	fill()
	settle()
	while d.pickups: settle()
	persist()

func run():
	counter_order()
	on_sunday()
	rainy_day()
	basics(false)
	basics(true)
	risk()
	failures()
	campaign(false)
	campaign(true)
	print("Season ",checks," checks, ",failed," failures")
	quit(1 if failed else 0)
