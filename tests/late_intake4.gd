extends "res://tests/counter4.gd"
## On a real calendar, find a two-item visit with one late sponsor offer
## and one that is still eligible. Include the single ticket that follows.
const Events=preload("res://campaign/streets.gd")

func schedules()->int:
	var trial:=d.duplicate(true)
	# Known calendar witness. Keep checking the generated visits and sponsor rules.
	for seed_number in [12768]:
		trial.seed_value=seed_number
		var visits:=Events.arrive(trial)
		if visits.size()<4:continue
		var pair:Dictionary=visits[1]
		var solo:Dictionary=visits[2]
		if not pair.extra or not pair.same or pair.extra.same or not solo.same:continue
		if Events.pledge(trial,pair) and Events.pledge(trial,pair.extra) and Events.pledge(trial,solo):return seed_number
	return 0

func text_lines()->Array:
	var lines:=[]
	for item in game.ui.body.find_children("*","Label",true,false):
		if item.is_visible_in_tree():lines.append(item.text)
	return lines

func visible_terms(title:String,items:Array,after:bool):
	await view(title)
	if errors:return
	var late_count:=0
	var offers:=0
	for item in items:
		if after and tech and item.same:late_count+=1
		elif Events.pledge(d,item):offers+=1
	var list:=text_lines()
	var show:=list.filter(func(t):return "Past due" in t).size()
	var incentives:=list.filter(func(t):return " sponsor" in t).size()
	expect(incentives==offers,title+" eligible grants "+str(offers)+" got "+str(incentives))
	expect(show==late_count,title+" late warnings "+str(late_count)+" got "+str(show))
	if items.size()>1:expect(list.any(func(t):return "Sponsor pays" in t)==(offers>0),"accurate batch note")
	if late_count:expect(list.any(func(t):return "5 REP" in t),"reputation cost shown")
	print(title," due now ",show,", sponsored ",incentives)

func run():
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	shop=game.shop
	expect(game.fixture and shop.save_path==SAVE,"private profile")
	folder="res://build/four/terms"+str(root.size.x)+("-timed/" if tech else "-cozy/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	shop.save_path=folder+"desk.save"
	game.start(tech)
	await frames(3)
	await key(KEY_ESCAPE)
	d=game.d
	d.seed_value=schedules()
	expect(d.seed_value>0,"timed offers seed")
	if errors:return
	good(shop.open())
	good(shop.tick(115.))
	good(shop.decline())
	game.sync_world()
	await skip(20.)
	var pair:Dictionary=shop.offer()
	expect(pair.extra.size()>0 and pair.same and not pair.extra.same,"first two grants")
	await interact("intake")
	await visible_terms("01-before",[pair,pair.extra],false)
	if errors:return
	await key(KEY_ESCAPE)
	await skip(1501.-d.time)
	expect(d.time>=1500. and game.mode=="walk","still open after five")
	await interact("intake")
	await visible_terms("02-late-pair",[pair,pair.extra],true)
	if errors:return
	await button("Review everyone")
	await visible_terms("03-all",shop.waiting(),true)
	if errors:return
	await key(KEY_ESCAPE)
	await button("Accept both")
	if errors:return
	expect(d.jobs.size()==2 and shop.late(d.jobs[0])==tech and not shop.late(d.jobs[1]),"keep both with the shown promises")
	await skip(12.)
	var next:Dictionary=shop.offer()
	await interact("intake")
	await visible_terms("04-single",[next],true)
	if errors:return
	await button("Accept repair")
	if errors:return
	expect(d.jobs.size()==3 and shop.late(d.jobs[2])==tech,"late work available")
	game.persist()
	restore_snapshot()
	if errors:return
	print("Seed ",d.seed_value,", Tech ",tech,". PASS intake after five ",count," checks")
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	quit(0)
