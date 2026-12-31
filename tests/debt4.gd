extends "res://tests/counter4.gd"
## A pre-reservation save with a carried balance. Two real snapshots are
## made in tests/advance4.gd, once before the loan, once after bench work.
const FIXTURES="res://build/four/advance/"

func restore_credit(label:String):
	var state:=Journal.load_good(FIXTURES+label+".save")
	expect(not state.is_empty() and not state.recovered,"first run advance4 for "+label)
	if errors:return
	d=state.data
	shop.data=d
	game.d=d
	shop.pop_events()
	game.walk()
	game.sync_world()
	game.persist()
	await frames(6)
	restore_snapshot()

func lines()->Array:
	var result:=[]
	for label in game.ui.body.find_children("*","Label",true,false):
		if label.is_visible_in_tree():result.append(label.text)
	return result

func run():
	folder="res://build/four/counter/credit"+(str(root.size.x) if capture else "headless")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(10)
	shop=game.shop
	expect(game.fixture and shop.save_path==SAVE,"private player account")
	shop.save_path=folder+"campaign.save"
	game.start(true)
	game.coach=false
	game.cues.muted=true
	game.apply_preferences()
	await frames(4)
	if game.mode=="intro":await key(KEY_ESCAPE)
	await restore_credit("offer")
	if errors:return
	expect(Supply.tab(d)==930 and not d.cents and d.carried,"prior balance")
	var j:Dictionary=shop.job(d.carried)
	var terms:=Supply.emergency(d,j)
	expect(terms.prior==930 and terms.total==650 and terms.credit,"itemized quote")
	await interact("phone")
	await view("01-call")
	await button("Rush parts")
	await view("02-review")
	if errors:return
	var shown:=lines()
	for line in ["Already on your tab","$9.30","Total owed to Kit","$15.80"]:
		expect(line in shown,"tab displays "+line+" found "+str(shown))
	await key(KEY_ESCAPE)
	expect(Supply.tab(d)==930 and not d.orders,"declining costs nothing")
	await button("Rush parts")
	await button("Put it on my tab")
	if errors:return
	expect(Supply.tab(d)==1580 and d.kit_serial==j.serial and d.kit_carry==930 and not d.stock.swab,"one assigned parcel")
	game.parts.rush_kit(terms)
	expect(d.orders.size()==1 and Supply.tab(d)==1580,"no stale second acceptance")
	restore_snapshot()
	game.garage._process(9.)
	await interact("delivery")
	await view("03-box")
	await button("Collect the order")
	expect(d.stock.swab==1 and not d.orders,"paid stock collected")
	restore_snapshot()
	await restore_credit("claim")
	if errors:return
	expect(Supply.tab(d)==1580 and shop.job(d.carried).serial==j.serial and d.stock.swab==0,"same serviced owner")
	await interact("pickup")
	await view("04-claim",j.name)
	if errors:return
	expect(lines().any(func(line):return "$0.30 still owed" in line),"partial amount preview "+str(lines()))
	await button("Return device")
	await view("05-receipt")
	expect(game.ui.body.get_node("Payment").kit_balance==30,"paid slip shows residual separately")
	expect(Supply.tab(d)==30 and not d.cents and d.last.repaid==1550 and d.last.total==0,"zero payout and partial debt")
	expect(not d.has("kit_serial") and shop.slots_free()==1 and game.mode=="slip","shelf available")
	restore_snapshot()
	await button("Done")
	expect(game.mode=="walk","resume")
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("PASS ",count," legacy phone and repayment checks, ",buttons_seen," buttons, ",highest," / 600")
	quit(0)
