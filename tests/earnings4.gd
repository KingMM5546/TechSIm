extends "res://tests/counter4_edges.gd"
## A week still includes Sunday after hours. Exercise public shop commands,
## compressed servicing and the playable receipt, summary and station panels.
func planned_ahead()->bool:
	return d.skill.get("merits",{}).get("flags",{}).get("patient",false)

func advance_day():
	good(shop.close_day())
	good(shop.next_day())
	expect(Journal.valid(d),"valid overnight ledger")

func has_label(copy:String)->bool:
	for node in game.ui.modal.find_children("*","Label",true,false):
		if node.text.contains(copy):return true
	return false

func award_record()->Dictionary:
	for row in shop.achievements.rows():
		if row.id=="patient":return row
	return {}

func sunday_award():
	await restart()
	for day in 6:
		fixture_day(2)
		advance_day()
	fixture_day(0)
	good(shop.pay_rent())
	expect(not planned_ahead(),"rent alone does not finish the week")
	if errors:return
	good(shop.close_day())
	expect(not planned_ahead(),"closing the door still permits orders")
	game.house.summary()
	await view("00-profitable")
	expect(has_label("Weekly profit") and has_label("12 returns"),"profitable week with no Sunday repairs")
	await button("Keep working")
	good(shop.order({"driver":1},true))
	good(shop.collect())
	game.persist()
	restore_snapshot()
	good(shop.next_day())
	expect(not planned_ahead() and d.last_week.rush==Supply.RUSH,"Sunday after-hours rush disqualifies week one")
	for day in 6:
		fixture_day(0)
		advance_day()
	var idle=game.Shop.new()
	idle.data=d.duplicate(true)
	good(idle.open())
	good(idle.pay_rent())
	good(idle.tick(100.))
	while idle.data.queue:good(idle.decline())
	good(idle.close_day())
	good(idle.next_day())
	expect(not idle.data.skill.merits.flags.has("patient"),"rent without a paid repair does not qualify")
	# Pay early. A later return on the same Sunday still counts this week.
	good(shop.open())
	good(shop.pay_rent())
	expect(not planned_ahead() and not shop.weekly().paid,"no paid repairs yet")
	good(shop.tick(90.))
	var v:Dictionary=shop.offer()
	v.kind="pad"
	v.variant=0
	good(shop.accept())
	while d.queue:good(shop.decline())
	good(shop.take(1))
	restore_job(1)
	good(shop.store_device())
	good(shop.tick(20.))
	good(shop.take(1))
	good(shop.pay())
	good(shop.close_day())
	good(shop.order({"lens":1},false))
	expect(not planned_ahead(),"save before Monday cannot publish an early award")
	game.persist()
	restore_snapshot()
	expect(not award_record().earned,"profile waits for completed week")
	good(shop.next_day())
	expect(planned_ahead() and d.last_week.paid==1 and not d.last_week.rush,"one late-Sunday return and free delivery qualify")
	game.persist()
	var award:=award_record()
	expect(award.earned,"qualifying week recorded")
	good(shop.order({"signal":1},true))
	expect(planned_ahead() and d.last_week.rush==0 and shop.weekly().rush==Supply.RUSH,"Monday belongs to the new week")
	game.persist()
	restore_snapshot()
	expect(award_record()==award,"later changes retain original unlock date")
	var readback=game.Shop.new()
	readback.save_path=shop.save_path
	good(readback.load_game())
	expect(readback.data.skill.merits.flags.has("patient") and readback.data.last_week.rush==0,"reload preserves the completed week")
	expect(shop.next_day()!="" and planned_ahead(),"duplicate next day rejected")
	print("Sunday orders, early rent, late pickup, saved records and Monday boundaries passed")

func receipts_and_books():
	await restart()
	fixture_day(1)
	expect(d.cents==5575 and d.last.total==4375 and d.last.xp==9,"Maya fee, tip and first procedure")
	expect(game.renovation.xp_goal(d)=="29 XP to Lv 3","countdown after first level-up")
	game.counter.slip(d.last,true,game.walk)
	await view("01-first")
	var first_perk:=false
	for label in game.ui.body.find_children("*","Label",true,false):
		if label.text.contains("$32") and label.text.contains("1 XP included"):
			first_perk=label.get_line_count()==1
	expect(first_perk,"restoration price and first procedure XP fit on one line")
	await button("Done")
	game.renovation.work()
	await view("02-upgrades")
	expect(has_label("29 XP to Lv 3"),"same progress target at the workshop")
	await button("Experience")
	await view("03-levels")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	for i in 6:
		advance_day()
		fixture_day(1 if i<3 else 0)
	expect(d.cents-Route.BILL==2200,"four perfect returns leave $22")
	good(shop.order({"display":1},false))
	good(shop.pay_rent())
	good(shop.close_day())
	game.persist()
	expect(shop.daily().net==-20200 and game.house.week_profit(shop.weekly())==-1200,"cash today and profit this week differ")
	game.house.summary()
	await view("04-sunday")
	expect(has_label("Weekly loss") and has_label("4 returns") and has_label(Route.cash(-1200)),"Sunday shows adjusted profit and return count")
	await button("Cash breakdown")
	await button("This week")
	await view("05-books")
	await key(KEY_ESCAPE)
	await button("Start Monday")
	expect(d.day==8 and d.designs.week==0 and planned_ahead(),"rent covered without a profitable week")
	for amount in [-1,0,1]:
		var week:={"net":amount+300,"bills":Route.BILL,"paid":4,"credit":500,"repaid":200}
		expect(game.house.week_profit(week)==amount and game.Shop.Designs.earned_week(week)==(amount>0),"exclude tab movements from profit")
	for i in W.LEVELS.size():
		var sample:={"skill":{"xp":W.LEVELS[i]}}
		var target:="Top level" if i+1==W.LEVELS.size() else "%d XP to Lv %d"%[W.LEVELS[i+1]-W.LEVELS[i],i+2]
		expect(game.renovation.xp_goal(sample)==target,"exact threshold "+target)

func station_offer():
	await restart()
	for day in 12:
		fixture_day(4)
		if shop.rent_due():good(shop.pay_rent())
		advance_day()
		if d.day>=8 and W.level(d)>=5:break
	for tier in [1,2,3]:good(W.renovate(d,tier))
	good(shop.open())
	good(shop.tick(90.))
	var v:Dictionary=shop.offer()
	v.kind="pad"
	v.variant=0
	good(shop.accept())
	good(shop.take(1))
	var j:Dictionary=shop.job(1)
	for id in ["supply","response"]:expect(D.observe(j.repair,id)[0],"manual intake")
	expect(D.hypothesis(j.repair,0)[0],"diagnosed repeat")
	game.walk()
	game.persist()
	await go_upgrades()
	await button("Run workshop equipment")
	await view("06-station")
	expect(has_label("skip bench bonuses"),"full automation discloses trade-off")
	await button("Repeat a trained")
	expect(d.skill.cell.task==2,"full procedure selected")
	expect(W.advance(d,25.).begins_with("Bay"),"trained arms finish")
	good(shop.take(1))
	for id in D.requirements(j.repair):expect(D.observe(j.repair,id)[0],"verify machine work by hand")
	good(shop.commit_repair())
	good(shop.store_device())
	var r:Dictionary=shop.receipt(1)
	expect(r.automated and r.bonus==0 and r.total==4375 and r.xp>0,"machine keeps fee, tip and XP without bench bonus")
	expect(Journal.valid(d),"valid automated receipt")

func run():
	tech=true
	folder="res://build/four/earnings4/"+str(OS.get_process_id())+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(10)
	shop=game.shop
	expect(game.fixture and shop.save_path==SAVE,"fixture isolated")
	shop.save_path=folder+"campaign.save"
	print("Earnings seed 27014, window ",root.size,", evidence ",folder)
	await sunday_award()
	if errors:return
	await receipts_and_books()
	if errors:return
	await station_offer()
	if errors:return
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("PASS ",count," earnings checks across ",checks," panels")
	quit(0)
