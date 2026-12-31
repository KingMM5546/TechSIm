extends "res://tests/counter4.gd"
## Route for sales guards, inaccessible upgrades, the equipment station,
## exact Sunday payment, lease confirmation and safe restart.
const Route=preload("res://shop/route.gd")
const Bonus=preload("res://shop/rewards.gd")

func restart():
	game.start(true)
	await frames(3)
	if game.mode=="intro":await key(KEY_ESCAPE)
	d=game.d
	d.seed_value=27014
	game.persist()
	expect(game.mode=="walk" and Journal.valid(d),"clean isolated replay")

func go_upgrades():
	var world=game.garage
	var aim:Vector2=world.STATIONS.upgrades
	world.body.position=Vector3(aim.x,.002,aim.y-1.57)
	world.body.rotation.y=PI
	world.camera.rotation.x=-.26
	await frames(3)
	expect(world.station()=="upgrades","reach upgrades")
	await key(KEY_E)
	expect(game.mode=="upgrades","upgrade modal")

func upgrades_route():
	await go_upgrades()
	await view("05_upgrades")
	var comparison
	for n in game.ui.modal.get_children():
		if n is Comparison:comparison=n
	expect(is_instance_valid(comparison),"two real garage views")
	if errors:return
	await click(Vector2(821,341),Vector2(1122,341))
	expect(comparison.slider>.8 and comparison.has_focus(),"drag preview")
	await key(KEY_HOME)
	expect(comparison.slider==0.,"future view")
	await key(KEY_RIGHT)
	expect(comparison.slider>0.,"arrow comparison")
	await key(KEY_END)
	expect(comparison.slider==1.,"before view")
	motion(Vector2(873,337))
	mouse(Vector2(873,337),true)
	await frames()
	var before:float=comparison.slider
	comparison.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames()
	comparison.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	motion(Vector2(962,337),MOUSE_BUTTON_MASK_LEFT)
	mouse(Vector2(962,337),false)
	await frames(3)
	expect(not comparison.dragging and is_equal_approx(before,comparison.slider),"interrupted drag stops")
	var review:Button=find_button("Review renovation")
	review.button_down.connect(func(): print("Review down"))
	review.button_up.connect(func(): print("Review up"))
	review.pressed.connect(func(): print("Review pressed"))
	var center:=review.get_global_rect().get_center()
	print("Before click ",center," focus ",root.gui_get_focus_owner()," reviewer ",review," hovered ",root.gui_get_hovered_control())
	motion(center)
	await frames()
	print("Hover ",root.gui_get_hovered_control()," size ",root.size," position ",root.get_mouse_position()," menu ",game.mode)
	mouse(center,true)
	print("Pressed ",review.button_pressed," hovered ",root.gui_get_hovered_control())
	await frames()
	mouse(center,false)
	await frames()
	expect(game.mode=="panel","review opens after recovery")
	if errors:return
	await view("05_locked")
	var disabled:Button=find_button("Install for")
	expect(disabled.disabled and not disabled.has_focus(),"blocked renovation")
	await click(disabled.get_global_rect().get_center())
	expect(d.home.tier==0 and d.cents==Route.OPENING,"click on locked work has no effect")
	await key(KEY_ESCAPE)
	await button("Experience")
	await view("06_levels")
	await button("How bonuses")
	await view("06_rewards")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","each back step restores correct parent")

func reverse_tab():
	var ev:=InputEventKey.new()
	ev.keycode=KEY_TAB
	ev.physical_keycode=KEY_TAB
	ev.shift_pressed=true
	ev.pressed=true
	root.push_input(ev,true)
	ev.pressed=false
	root.push_input(ev,true)
	await frames(3)

func checkout_guards():
	await interact("phone")
	await button("Tools")
	await button("Electric")
	await view("07_locked_driver")
	expect(not find_button("Add to cart"),"driver unavailable before first payment")
	await key(KEY_ESCAPE)
	await button("Testers")
	await button("Thermal")
	await button("Add to cart")
	await button("Review cart")
	await view("07_short")
	expect(root.gui_get_focus_owner()==find_button("Tomorrow"),"default delivery")
	await key(KEY_TAB)
	expect(root.gui_get_focus_owner()==find_button("Rush now"),"tab chooses delivery")
	await reverse_tab()
	expect(root.gui_get_focus_owner()==find_button("Tomorrow"),"Shift+Tab returns")
	await key(KEY_TAB)
	await key(KEY_SPACE)
	expect(game.parts.rush and d.cents==Route.OPENING,"Space changes draft only")
	var blocked:Button=find_button("Buy for")
	expect(blocked.disabled,"insufficient funds")
	await click(blocked.get_global_rect().get_center())
	expect(not d.orders and d.cents==Route.OPENING,"blocked charge")
	await button("Remove")
	expect(not game.parts.cart and game.mode=="phone","empty cart returns to Kit")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","phone escape")
	await interact("sofa")
	await view("07_bean")
	await button("Give Bean")
	expect(game.mode=="walk","dog action exits")
	for i in 100:
		if not game.garage.living.busy():break
		await process_frame
	expect(not game.garage.living.busy(),"pet animation ended before next interaction")
	await interact("door")
	await skip(50.)
	await interact("door")
	await view("07_open")
	await key(KEY_ESCAPE)
	await interact("intake")
	await button("Review everyone")
	await view("07_five")
	await button("Take all")
	await interact("shelf")
	await button("05")
	await interact("phone")
	await view("07_need")
	await button("Borrow for")
	await view("07_loans")
	await button("#05")
	await view("07_review")
	await key(KEY_ESCAPE)
	expect(game.mode=="loans" and not shop.job(5).loan,"loan cancelled")
	await button("#05")
	await button("Borrow for")
	expect(shop.job(5).loan=="ordered" and d.cents==Route.OPENING,"loan charged at pickup only")
	game.garage._process(9.)
	await interact("delivery")
	await button("Collect the order")
	expect(shop.job(5).loan=="collected" and not d.gear.has("signal"),"loan stays on ticket")
	restore_snapshot()

func fixture_day(jobs:int):
	good(shop.open())
	while is_finite(shop.next_eta()):good(shop.wait_for_next())
	for i in mini(jobs,d.visits.size()):
		var v:Dictionary=shop.offer()
		v.kind="pad"
		v.variant=0
		v.same=true
		good(shop.accept())
		good(shop.take(1))
		restore_job(1)
		good(shop.store_device())
		good(shop.tick(16.))
		good(shop.take(1))
		good(shop.pay())
		if errors:return
	while d.queue:good(shop.decline())
	shop.pop_events()
	shop.pop_bonuses()
	expect(Journal.valid(d),"daily scheduling")

func bill_route(earn:bool):
	await restart()
	for i in 7:
		fixture_day(1 if earn and i<4 else 0)
		if errors:return
		if i==3 and earn:
			var room:int=d.cents-Route.BILL
			print("Available before reserve adjustment ",d.cents)
			# Orders have genuine prices. Set aside exactly $180 for Rosa.
			if room==2200:good(shop.order({"display":1},false))
			elif room==1600:good(shop.order({"ribbon":2},false))
			elif room==1300:good(shop.order({"ribbon":1},true))
			else:expect(false,"unexpected fixture balance "+str(room));return
		if Supply.manifest(d):good(shop.collect())
		if i!=6:
			good(shop.close_day())
			good(shop.next_day())
	game.walk()
	game.persist()
	await skip(12.)
	expect(shop.rent_due() and d.day==7,"rent due")
	await interact("door")
	await view("34_before_"+str(earn))
	await key(KEY_ESCAPE)
	if earn:
		expect(d.cents==Route.BILL,"exact funds")
		# A temporary one-cent boundary probe. No write or render fixture
		# uses this intentionally inconsistent snapshot.
		var original:int=d.cents
		d.cents=original-1
		game.house.rent()
		expect(not find_button("Pay Rosa") and shop.pay_rent()!="" and d.cents==original-1,"one cent short blocks payment")
		d.cents=original
		game.walk()
	await interact("rent")
	await view("34_bill" if earn else "34_short","Rosa")
	if earn:
		await button("Pay Rosa")
		await view("35_paid")
		expect(d.cents==0 and d.paid_through==7 and d.books.bills==Route.BILL,"exact payment")
		game.house.pay_rent()
		expect(d.books.bills==Route.BILL,"duplicate rent rejected")
		await button("Thanks")
		await interact("door")
		await button("Lower the garage")
		game.garage._process(2.1)
		game._process(2.1)
		await view("35_sunday")
		await button("Cash breakdown")
		await button("This week")
		await view("35_books")
		await key(KEY_ESCAPE)
		await button("Keep working")
		expect(game.mode=="walk" and d.phase=="closed" and d.day==7,"remain after hours")
		restore_snapshot()
	else:
		await button("Discuss ending")
		await view("34_choice")
		expect(root.gui_get_focus_owner()==find_button("Stay and keep"),"default action protects run")
		await key(KEY_ESCAPE)
		expect(game.mode=="rent" and d.phase=="open","Esc cancels surrender")
		await button("Discuss ending")
		await button("Stay and keep")
		expect(game.mode=="walk" and d.phase=="open","safe return")
		await interact("rent")
		await button("Discuss ending")
		await button("Hand back the keys")
		await view("34_ended")
		expect(d.phase=="ended" and not game.back.is_valid(),"intentional end")
		await button("Start a new Cozy")
		if game.mode=="intro":await key(KEY_ESCAPE)
		expect(game.d.day==1 and not game.d.tech and game.d.cents==Route.OPENING and not game.d.jobs and not game.parts.cart,"fresh restart")

func advanced():
	await restart()
	for i in 7:
		fixture_day(4)
		if errors:return
		if shop.rent_due():good(shop.pay_rent())
		good(shop.close_day())
		good(shop.next_day())
	expect(W.level(d)>=5,"trained through returns")
	good(shop.open())
	good(shop.tick(60.))
	var v:Dictionary=shop.offer()
	v.kind="pad"
	v.variant=0
	good(shop.accept())
	good(shop.take(1))
	var repair:Dictionary=shop.job(1).repair
	for probe in ["supply","response"]:expect(D.observe(repair,probe)[0],"measure")
	expect(D.hypothesis(repair,0)[0],"diagnosed manual controller")
	game.walk()
	game.persist()
	for tier in [1,2,3]:
		await go_upgrades()
		if tier==2:
			await button("Automatic shelf")
			expect(not d.skill.sort and root.gui_get_focus_owner()==find_button("Automatic shelf"),"toggle and retain focus")
			await button("Automatic shelf")
		await view("40_tier_"+str(tier-1))
		await button("Review renovation")
		await view("41_offer_"+str(tier))
		var before:int=d.cents
		await button("Install for")
		expect(d.home.tier==tier and d.cents==before-W.COST[tier],"exact tier installation")
		if errors:return
	restore_snapshot()
	await go_upgrades()
	await view("40_tier_3")
	await button("Run workshop equipment")
	await view("42_tasks")
	await button("Repeat a trained")
	await button("Pause cycle")
	await view("42_paused")
	var elapsed:float=d.skill.cell.elapsed
	game._process(42.)
	expect(d.skill.cell.elapsed==elapsed,"pause prevents progress")
	await button("Resume cycle")
	await view("42_running")
	await button("Stop and return")
	await view("42_stopped")
	expect(not d.skill.cell and not d.carried and shop.job(1).repair.stage=="loosen","stop returns parts")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await interact("phone")
	for key in Supply.GEAR+Catalog.ITEMS:game.parts.cart[key]=1
	game.parts.review()
	await view("43_full_cart")
	expect(game.parts.cart.size()==10,"all products available")
	await reverse_tab()
	var focused:=root.gui_get_focus_owner()
	expect(focused is Button and focused.text=="Remove","last item reachable")
	var area:ScrollContainer=focused.get_parent().get_parent().get_parent()
	expect(area.scroll_vertical>0 and area.get_global_rect().grow(1).encloses(focused.get_global_rect()),"focus scrolls cart into view")
	await key(KEY_TAB)
	expect(root.gui_get_focus_owner()==find_button("Tomorrow"),"Tab leaves nested scroll")
	area.scroll_vertical=0
	await frames(2)
	var cash:int=d.cents
	await button("Remove")
	expect(game.parts.cart.size()==9 and d.cents==cash,"remove leaves ledger intact")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","large order cancelled")
	restore_snapshot()
	var mock:Dictionary=d.last.duplicate(true)
	mock.bonus=Bonus.MAXIMUM
	mock.bonus_paid=true
	mock.bonus_lines=Bonus._breakdown(Bonus.MAX_MASK)
	mock.bonus_note=" · ".join(mock.bonus_lines.map(func(entry):return entry.name))
	mock.hire=600
	mock.materials=450
	mock.repaid=650
	mock.total-=1700
	# Separate from the economy run. Stress the longest possible explanation.
	mock.variant=6
	mock.bonus_mask=Bonus.MAX_MASK
	mock.xp=13
	mock.regular=true
	mock.trained=true
	mock.training_xp=1
	game.counter.slip(mock,true,game.walk)
	await view("44_synthetic_fit")
	expect(game.ui.body.get_node("Payment").awards.size()==Bonus.CENTS.size(),"all bonus explanations")
	await key(KEY_ESCAPE)

func run():
	tech=true
	selected="edges_"+(str(root.size.x) if capture else "headless")
	if OS.get_cmdline_user_args().has("--review"):selected+="_review"
	if OS.get_cmdline_user_args().has("--trace"):selected+="_trace"
	if OS.get_cmdline_user_args().has("--fixed"):selected+="_fixed"
	if OS.get_cmdline_user_args().has("--final"):selected+="_final"
	folder="res://build/four/counter/"+selected+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(10)
	shop=game.shop
	expect(game.fixture and shop.save_path==SAVE,"fixture isolated")
	shop.save_path=folder+"campaign.save"
	print("Actual window ",root.size," logical ",root.content_scale_size)
	await restart()
	await upgrades_route()
	if errors:return
	await checkout_guards()
	if errors:return
	await bill_route(false)
	if errors:return
	await bill_route(true)
	if errors:return
	await advanced()
	if errors:return
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("Checked ",checks," views, ",buttons_seen," buttons. Max body ",highest," / 600. Scrolled ",tall)
	print("PASS ",count," edge and progression checks")
	quit(0)
