extends "res://tests/counter4.gd"
## A reserved pickup opens a slot later. Until the customer leaves, batch
## intake must warn before taking just the first device of a final pair.

func projected_seed()->int:
	var calendar:=d.duplicate(true)
	calendar.day=2
	calendar.cursor=5
	calendar.jobs=[{"name":"Maya","kind":"pad","ready":true,"collect_on":2}]
	for n in range(1,1001):
		calendar.seed_value=n
		var list:Array=game.Firm.Streets.arrive(calendar)
		if game.Dispatch.count(list)==5 and list.back().extra:return n
	return 0

func run():
	tech=true
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	shop=game.shop
	expect(game.fixture and shop.save_path==SAVE,"private game")
	folder="res://build/four/batch"+str(root.size.x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	shop.save_path=folder+"appointments.save"
	game.start(tech)
	await frames(3)
	await key(KEY_ESCAPE)
	d=game.d
	d.seed_value=projected_seed()
	expect(d.seed_value>0,"calendar with a final double appointment")
	if errors:return
	good(shop.open())
	good(shop.tick(110.))
	good(shop.accept())
	while d.queue and not errors:good(shop.decline())
	good(shop.batch())
	good(shop.take(1))
	restore_job(1)
	good(shop.store_device())
	good(shop.tick(32.))
	expect(d.pickups.size()==1 and d.jobs.front().ready,"one promised pickup")
	good(shop.close_day(true))
	good(shop.next_day())
	good(shop.open())
	shop.pop_events()
	game.sync_world()
	await skip(97.)
	expect(shop.slots_free()==4 and d.pickups.size()==1 and d.visits.back().extra and shop.waiting().back().extra,"last pair split by the pickup")
	if errors:return
	var family:String=d.visits.back().name
	var first:String=d.visits.back().kind
	var second:String=d.visits.back().extra.kind
	game.persist()
	restore_snapshot()
	await interact("intake")
	await button("Review everyone")
	if errors:return
	await view("01-last-bay")
	var lines:Array=game.ui.body.find_children("*","Label",true,false)
	expect(lines.any(func(l):return family in l.text and "second device" in l.text and l.is_visible_in_tree()),"named owner warned before confirmation")
	var prior:=d.duplicate(true)
	await key(KEY_ESCAPE)
	expect(game.mode=="intake" and d==prior,"cancel keeps the family together")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","can free a bay before committing")
	good(shop.take(d.pickups.front().id))
	good(shop.pay())
	game.sync_world()
	game.persist()
	await frames(3)
	expect(shop.slots_free()==5 and shop.waiting().size()==5,"bay freed")
	await interact("intake")
	await button("Review everyone")
	if errors:return
	await view("02-all-five")
	lines=game.ui.body.find_children("*","Label",true,false)
	expect(not lines.any(func(l):return "second device goes home" in l.text and l.is_visible_in_tree()),"stale warning removed")
	await button("Take all")
	if errors:return
	var both:Array=d.jobs.filter(func(j):return j.name==family)
	expect(d.jobs.size()==5 and both.size()==2 and both[0].kind==first and both[1].kind==second,"accepted both devices exactly once")
	expect(both[0].serial!=both[1].serial and both[0].bay!=both[1].bay,"separate owners' labels and bays")
	print("Capacity ",family," · ",d.seed_value," · ",both[0].serial," + ",both[1].serial)
	game.persist()
	restore_snapshot()
	if errors:return
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("PASS batch ",count," checks, ",buttons_seen," visible buttons")
	quit(0)
