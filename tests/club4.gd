extends "res://tests/counter4.gd"
## A six-week economy and navigation test. All money and sponsored sessions
## go through real ledger operations. Compress wait times and bench assembly.
## Response controls and actual samples are covered by tests/trial4.gd.
const Club=preload("res://shop/fix_club.gd")
const Ledger=preload("res://shop/route.gd")
var awards:=0
var paid_examples:=0
var checked_order:=false

func _check():
	expect(Journal.valid(d),"valid club ledger")
	expect(d.cents==Ledger.balance(d.books),"balance agrees")
	expect(d.books.renovation==W.cost(d.home.tier)+Club.expense(awards),"no double spending")
	if errors:return
	if not awards:return
	var c:=Club.state(d)
	expect(c.sessions==awards and c.stage==mini(4,awards),"sponsored exactly once")
	expect((awards-1)*2+c.served.size()==paid_examples,"two models per session")

func _supply(j:Dictionary):
	var cart:={}
	var tester:String=Catalog.TESTER[j.kind]
	if not shop.equipment(j.id).has(tester):cart[tester]=1
	for key in shop.shortage(j.id):cart[key]=cart.get(key,0)+1
	if cart and Supply.check(d,cart,true) and cart.has(tester):
		good(shop.rent_tester(j.id))
		good(shop.collect())
		cart.erase(tester)
	if cart:
		good(shop.order(cart,true))
		good(shop.collect())
	expect(shop.equipment(j.id).has(tester) and not shop.shortage(j.id),"inventory")

func _repair_ticket(j:Dictionary):
	good(shop.take(j.id))
	_supply(j)
	if errors:return
	var r:Dictionary=j.repair
	var variant:int=r.casefile.variant
	for probe in ["response","path","load" if variant in [1,6] else "supply"]:
		expect(D.observe(r,probe,"Intake fixture" if probe=="response" else "")[0],"intake "+probe)
		if D.ready(r) and r.casefile.before.size()>=2:break
	expect(D.ready(r) and D.hypothesis(r,variant)[0],"sufficient proof in up to three tests")
	if errors:return
	if r.stage=="isolate":expect(Fit.apply(r,"isolate","hand",true,false,"",1.,-1,d.stock)[0],"isolate")
	good(W._process_job(r,d.stock,2))
	r.casefile.automation=false
	if r.has("kind"):expect(Fit.apply(r,"isolate","hand",false,false,"",1.,-1,{})[0],"connect")
	for probe in D.requirements(r):
		expect(D.observe(r,probe,"Post-service fixture" if probe=="response" else "")[0],"retest")
	good(shop.commit_repair())
	good(shop.store_device())
	shop.pop_bonuses()
	good(shop.tick(20.))
	_check()

func _invalid_saves():
	var state:=Club.state(d).duplicate(true)
	var previous:=d.duplicate(true)
	for pair in [["served",[d.serial]],["served",[1,1]],["served",[0,1]],["models",["x","y"]],["models",["pad","pad"]],["sessions",0],["week",Ledger.week(d.day)+1],["stage",-1],["models",{}],["served",false],["sessions",999],["stage","1"]]:
		var bad:=d.duplicate(true)
		bad.skill.club[pair[0]]=pair[1]
		expect(not Journal.valid(bad),"reject "+str(pair))
	var lost:=d.duplicate(true)
	lost.skill.erase("club")
	expect(not Journal.valid(lost),"reject missing allocation")
	var swapped:=d.duplicate(true)
	swapped.skill.club.models.reverse()
	expect(not Journal.valid(swapped),"returned model must match the last receipt")
	# Check the club calendar in isolation. Skipping a week is legal,
	# but rolling the paid date back cannot unlock a second purchase.
	var delayed:=d.duplicate(true)
	delayed.day+=Ledger.WEEK
	delayed.skill.club.week+=1
	expect(Club.valid(delayed,W.cost(3)),"skipped week before funding")
	delayed.skill.club.week-=1
	var original:=delayed.duplicate(true)
	expect(not Club.valid(delayed,W.cost(3)),"reject an earlier date for this week's charge")
	expect(Club.fund(delayed,state.sessions+1)!="" and delayed==original,"reject a second weekly charge")
	var opening:=d.duplicate(true)
	if state.sessions==1:
		opening.week_start.renovation=0
		expect(Club.valid(opening,W.cost(3)),"first sponsorship can share a week with upgrades")
	else:
		opening.week_start.renovation-=1
		expect(not Journal.valid(opening),"later sessions require exact opening contributions")
	expect(previous==d and state==Club.state(d),"validation is pure")

func _proof_controls(j:Dictionary,slip:Dictionary):
	var c:=Club.state(d)
	var theme:=Club.focus(c.sessions)
	var previous:=d.duplicate(true)
	var bad:=j.duplicate(true)
	bad.repair.casefile.automation=true
	Club.collect(d,bad,slip)
	var overdue:=slip.duplicate(true)
	overdue.late=true
	Club.collect(d,j,overdue)
	if theme in [2,4]:
		bad=j.duplicate(true)
		bad.repair.casefile.mistakes=1
		Club.collect(d,bad,slip)
	if theme>=3:
		bad=j.duplicate(true)
		bad.repair.casefile.trials.erase("before")
		Club.collect(d,bad,slip)
		bad=j.duplicate(true)
		bad.repair.casefile.trials.erase("after")
		Club.collect(d,bad,slip)
		bad=j.duplicate(true)
		bad.repair.casefile.before={"response":true}
		Club.collect(d,bad,slip)
	if theme==4:
		bad=j.duplicate(true)
		bad.repair.casefile.before.merge({"path":false,"supply":true,"load":true,"visual":true})
		Club.collect(d,bad,slip)
	if c.models:
		bad=j.duplicate(true)
		bad.kind=c.models[0]
		Club.collect(d,bad,slip)
	expect(previous==d,"reject late, automatic, repeated or unproven examples")

func _claims():
	for k in 24:
		if not d.pickups:
			if not is_finite(shop.next_eta()):break
			good(shop.wait_for_next())
			continue
		var j:Dictionary=shop.job(d.pickups.front().id)
		good(shop.take(j.id))
		var slip:Dictionary=shop.receipt(j.id)
		var should:=Club.open(d) and not Club.gap(d,j,slip)
		if should:_proof_controls(j,slip)
		var cash:int=d.cents
		good(shop.pay())
		expect(shop.pay()!="" and d.cents==cash+slip.total,"member keeps full payment once")
		if should:
			paid_examples+=1
			var saved:=d.duplicate(true)
			Club.collect(d,j,slip)
			expect(saved==d,"repeat notification not counted")
			expect(j.serial in Club.state(d).served,"return belongs to session")
			if paid_examples in [1,8]:
				game.sync_world()
				game.counter.slip(d.last,true,game.walk)
				await view("receipt-%02d"%paid_examples)
				if errors:return
				await button("Done")
				game.mode="panel"
			if not Club.open(d):_invalid_saves()
		_check()
		if errors:return

func _deny(session:int):
	var before:=d.duplicate(true)
	expect(Club.fund(d,session)!="" and d==before,"failed funding leaves all balances alone")

func _finance(n:int):
	var amount:=Club.fee(n)
	var guard:=Club.reserve(d)
	var old:=d.duplicate(true)
	for credit in [0,500]:
		var probe:=old.duplicate(true)
		probe.books.credit=probe.books.repaid+credit
		probe.cents=amount+Ledger.BILL+credit-1
		var prior:=probe.duplicate(true)
		expect(Club.fund(probe,n)!="" and prior==probe,"reject one cent short including Kit’s tab")
		probe.cents+=1
		good(Club.fund(probe,n))
		expect(probe.cents==Ledger.BILL+credit,"leave the reserve intact")
	game.sync_world()
	game.renovation.work()
	await view("upgrades-%d"%n)
	await button("Fix Club")
	if errors:return
	await view("offer-%d"%n)
	var photo=game.ui.modal.get_node("LibraryPreview")
	expect(photo.stage==mini(4,n) and photo.image!=null,"stage photograph attached")
	if "--photos" in OS.get_cmdline_user_args():
		expect(photo.image.resource_path.ends_with("club-%d.png"%mini(4,n)),"correct cabinet shown")
	await button("Review sponsorship")
	await view("review-%d"%n)
	await key(KEY_ESCAPE)
	expect(game.mode=="club" and d==old,"cancel never sponsors")
	await button("Review sponsorship")
	await button("Sponsor for")
	awards+=1
	expect(awards==n and d.cents==old.cents-amount and d.cents>=guard,"one sponsorship")
	_check()
	if errors:return
	restore_snapshot()
	_deny(n)
	_deny(n+1)
	await view("sponsored-%d"%n)
	await key(KEY_ESCAPE)
	expect(game.mode=="upgrades","back to station")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","walk away from station")
	var room=game.garage
	room.body.position=Vector3(-3.76,.002,2.66)
	var delta:=Vector3(-3.76,1.632,2.66)-Vector3(-4.13,2.20,4.28)
	room.body.rotation.y=atan2(delta.x,delta.z)
	room.camera.rotation.x=-atan2(delta.y,Vector2(delta.x,delta.z).length())
	await frames(3)
	expect(room.station()=="club","cabinet target follows the physical sightline")
	if n==4:await snap("cabinet")
	await key(KEY_E)
	await frames(3)
	expect(game.mode=="club","wall control opens direct")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","wall back to walking")
	game.mode="panel"
	print("WEEK ",Ledger.week(d.day)," session ",awards," charge ",amount," remaining ",d.cents)

func _work_order(j:Dictionary):
	var tested:bool=j.repair.tested
	good(shop.take(j.id))
	game.walk()
	game.open_bench()
	await frames(3)
	if game.mode=="lesson":await key(KEY_ESCAPE)
	await key(KEY_J)
	expect(game.mode=="order","open the work order by key")
	await view("order-tested" if tested else "order-intake")
	if errors:return
	var ui=game.ui
	var text:=""
	for item in ui.body.get_children():
		if item is Label and item.text.begins_with("Fix Club"):text=item.text
	expect("Counts at pickup" in text if tested else "3 intake tests" in text and "electrical" in text,"goal becomes the current ticket result")
	expect(ui.scroll.get_global_rect().encloses(find_button("Return to bench").get_global_rect()),"return button fully visible")
	await key(KEY_J)
	expect(game.mode=="bench","same key resumes the repair")
	game.close_bench()
	game.mode="panel"
	good(shop.store_device())

func run():
	folder="res://build/four/club_ui/"+str(OS.get_process_id())+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(5)
	shop=game.shop
	expect(game.fixture and shop.save_path==SAVE,"isolated career")
	shop.save_path=folder+"club.save"
	good(shop.begin(tech,game.Bench.new_layout(),72831,true))
	game.d=shop.data
	d=game.d
	d.story=true
	game.started=true
	game.reduced=true
	game.apply_preferences()
	game.walk()
	game.mode="panel"
	_deny(1)
	for day in range(1,43):
		context="Day "+str(day)
		if errors:return
		good(shop.open())
		while is_finite(shop.next_eta()):good(shop.wait_for_next())
		shop.pop_events()
		await _claims()
		if errors:return
		var n:=awards+1
		if not Club.reason(d,n):
			await _finance(n)
			if errors:return
		else:_deny(n)
		good(shop.accept_all())
		if shop.tray_count():good(shop.batch())
		for j in d.jobs.duplicate():
			if j.ready:continue
			var inspect_order:=awards==4 and not checked_order
			if inspect_order:await _work_order(j)
			if errors:return
			_repair_ticket(j)
			if errors:return
			if inspect_order:
				await _work_order(j)
				checked_order=true
			if errors:return
			await _claims()
			if errors:return
		if shop.rent_due():
			good(shop.pay_rent())
			print("PAID day ",day,", cash ",d.cents,", examples ",paid_examples)
		var target:int=d.home.tier+1
		if target<=3 and not W.upgrade_error(d,target) and d.cents>=W.COST[target]+Ledger.BILL:
			good(W.renovate(d,target))
			if target==3 and Ledger.week(day)==1:
				game.renovation.club()
				await view("locked")
				expect(find_button("Review sponsorship").disabled,"week one stays clear")
		good(shop.close_day())
		good(shop.next_day())
		_check()
		if errors:return
		good(shop.save_game())
		restore_snapshot()
		await frames(1)
	expect(awards==5 and paid_examples==10 and d.paid_through==42,"four additions, one refill, six bills")
	expect(checked_order,"longest active goal inspected before and after service")
	expect(d.books.renovation==W.cost(3)+256000,"all contributions reconciled independently")
	expect(not tall,"no scrolling "+str(tall))
	if errors:return
	game.cues.shutdown()
	game.queue_free()
	await frames(5)
	print("PASS Fix Club ",count," checks ",checks," sheets, ",d.books.paid," paid, ",paid_examples," examples, ",d.cents," left. Private ",folder)
	quit(0)
