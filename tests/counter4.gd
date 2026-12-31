extends "res://tests/build2.gd"
## Focus, panel transitions and receipts in the real main scene. Travel,
## servicing and waits are compressed. The controls use native input events.
const W=preload("res://shop/workshop.gd")
const D=preload("res://bench/diagnosis.gd")
const Supply=preload("res://shop/supply.gd")
const Comparison=preload("res://ui/upgrade_view.gd")
var highest:=0.
var selected:=""
var checks:=0
var d:Dictionary
var shop

func good(error:String):
	expect(error=="",error)

func find_button(prefix:String)->Button:
	for b in game.ui.modal.find_children("*","Button",true,false):
		if b.text.strip_edges().begins_with(prefix):return b
	return null

func inside_modal()->bool:
	var f:=root.gui_get_focus_owner()
	return is_instance_valid(f) and f.is_visible_in_tree() and game.ui.modal.is_ancestor_of(f)

func fits(b:Button)->bool:
	var face:Font=b.get_theme_font("font")
	var width:float=face.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
	var inset:float=b.get_theme_stylebox("normal").get_margin(SIDE_LEFT)
	for row in b.get_children():
		if row is HBoxContainer and row.get_child_count()>0:
			var available:float=row.get_child(0).global_position.x-b.global_position.x-inset
			if width+3.>available:return false
	return width<=b.size.x-7.

func reconciles(rows:Array,total:int)->bool:
	var value:=0
	for line in rows:value+=line[1]
	return value==total

func view(label:String,who:=""):
	await snap(label)
	if errors:return
	var ui=game.ui
	var h:float=ui.body.get_combined_minimum_size().y
	highest=maxf(highest,h)
	print("Panel ",label," body ",h," board ",ui.board.get_global_rect())
	expect(h<=600.,label+" body taller than 600")
	expect(inside_modal(),label+" focus outside modal")
	expect(not ui.scroll.get_v_scroll_bar().visible,label+" hidden rows")
	expect(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"pointer available")
	for button_node in ui.modal.find_children("*","Button",true,false):
		if button_node.is_visible_in_tree():expect(fits(button_node),"label touches price or icon "+button_node.text)
	if who:
		var head:Vector2=game.garage.visitor_point(who)
		if head.x>=0.:
			print(who," at ",head)
			expect(not ui.board.get_global_rect().grow(18.).has_point(head),"conversation covers "+who)
	if game.mode=="slip":
		var receipt:Control=game.ui.body.get_node("Payment")
		expect(not receipt.problems,"text fails to fit "+str(receipt.problems))
		var expected:int=receipt.slip.total+receipt.slip.get("sponsor",0)
		expect(reconciles(receipt.costs,expected),"pickup due backed by ledger")
		expect(not reconciles(receipt.costs,expected+1),"negative control catches rounding drift")
	checks+=1

func restore_job(id:int):
	var j:Dictionary=shop.job(id)
	var r:Dictionary=j.repair
	for probe in ["supply","response","path","visual","load"]:
		expect(D.observe(r,probe)[0],"intake reading")
		if D.ready(r):break
	expect(D.hypothesis(r,r.casefile.variant)[0],"selected cause")
	if r.stage=="isolate":expect(Fit.apply(r,"isolate","hand",true,false,"",1.,-1,d.stock)[0],"isolate")
	good(W._process_job(r,d.stock,2))
	r.casefile.automation=false
	if r.has("kind"):expect(Fit.apply(r,"isolate","hand",false,false,"",1.,-1,{})[0],"reconnect")
	for probe in D.requirements(r):expect(D.observe(r,probe)[0],"verification")
	good(shop.commit_repair())
	game.persist()
	expect(r.tested and Journal.valid(d),"repaired fixture valid")

func restore_snapshot():
	var copy=game.Shop.new()
	copy.save_path=shop.save_path
	good(copy.load_game())
	expect(copy.data.jobs==d.jobs and copy.data.cents==d.cents and copy.data.books==d.books,"save reflects actions")

func intake_route():
	await interact("door")
	historic_schedule()
	await skip(6.)
	await interact("intake")
	await view("11_maya","Maya")
	expect(root.gui_get_focus_owner()==find_button("Accept repair"),"intake focus")
	var pos:Vector3=game.garage.body.position
	await key(KEY_W)
	expect(game.garage.body.position==pos,"modal blocks walking")
	await key(KEY_TAB)
	expect(inside_modal() and root.gui_get_focus_owner()!=find_button("Accept repair"),"Tab navigates modal")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk" and not d.jobs,"cancel keeps offer")
	await interact("intake")
	await key(KEY_ENTER)
	expect(d.jobs.size()==1 and game.mode=="walk","Enter takes one ticket")
	await skip(55.)
	if OS.get_cmdline_user_args().has("--same-day"):
		# Keep travel within one day to exercise the bonus on the second job.
		d.visits.front().same=true
	await interact("intake")
	await view("12_pair","Eli")
	await button("Review everyone")
	await view("13_many","Eli")
	await key(KEY_ESCAPE)
	expect(game.mode=="intake" and d.jobs.size()==1,"return from batch review")
	await button("Review everyone")
	await button("Take all")
	expect(d.jobs.size()==5 and shop.tray_count()==5,"separate tickets including pair")
	await interact("shelf")
	await view("14_tray")
	await button("Store the whole")
	await view("14_shelf")
	await button("01")
	expect(d.carried==1,"exact bay")

func service_route(id:int,send_now:bool):
	var j:Dictionary=shop.job(id)
	var label:="18_maya" if id==1 else "19_eli"
	restore_job(id)
	if errors:return
	var r:Dictionary=shop.receipt(id)
	var cash:int=d.cents
	expect(r.total==4375 and r.bonus==0 if id==1 else r.bonus>0,"service estimate")
	await interact("shelf")
	await view(label+"_notify")
	await button("Preview Shop Slip")
	await view(label+"_preview")
	expect(d.cents==cash and not j.ready,"preview cannot pay")
	await key(KEY_ESCAPE)
	expect(game.mode=="shelf","preview returns to shelf")
	await button("Store and notify")
	expect(d.cents==cash+r.bonus and j.ready,"first successful shelf pays exactly one bonus")
	game.counter.store_device()
	expect(d.cents==cash+r.bonus,"stale shelf action rejected")
	restore_snapshot()
	if not send_now:return
	await skip(20.)
	await interact("pickup")
	await view(label+"_empty",j.name)
	expect(not find_button("Return device"),"no payment without matching ticket")
	await key(KEY_ESCAPE)
	await interact("shelf")
	await view(label+"_claim")
	expect(root.gui_get_focus_owner()==find_button("%02d"%id),"focus on claim")
	await button("%02d"%id)
	await interact("pickup")
	await view(label+"_return",j.name)
	expect(find_button("Return device").text.ends_with(game.cash(r.total+r.get("sponsor",0))),"complete pickup amount")
	await button("Return device")
	await view(label+"_slip")
	expect(d.cents==cash+r.bonus+r.total+r.get("sponsor",0) and d.last.total==r.total,"only unpaid amount credited")
	expect(d.last.bonus_paid==(r.bonus>0),"shelf credit retained")
	game.counter.pay()
	expect(d.cents==cash+r.bonus+r.total+r.get("sponsor",0) and d.books.paid==id,"duplicate pickup blocked")
	await button("Done")
	restore_snapshot()

func phone_route():
	await interact("phone")
	await view("20_shop")
	await button("Tools")
	await view("20_tools")
	await button("Electric")
	await view("20_driver")
	await key(KEY_ESCAPE)
	expect(game.mode=="phone" and root.gui_get_focus_owner()==find_button("Electric"),"Esc restores product row")
	await button("Electric")
	await button("Add to cart")
	await button("Testers")
	await button("Signal")
	await button("Add to cart")
	await button("Review cart")
	await view("21_checkout")
	var before:int=d.cents
	await button("Rush now")
	await view("21_rush")
	expect(game.parts.rush and d.cents==before,"draft delivery is free to change")
	await key(KEY_ESCAPE)
	expect(game.mode=="phone" and d.cents==before,"checkout cancel")
	await button("Review cart")
	await button("Tomorrow")
	await button("Buy for")
	expect(d.cents==before-3700 and not d.powered and not d.gear.has("driver"),"one overnight order charged")
	game.parts.buy()
	expect(d.cents==before-3700 and d.orders.size()==1,"duplicate purchase rejected")
	restore_snapshot()
	await interact("phone")
	await button("Testers")
	await button("Audio analyzer")
	await button("Add to cart")
	await view("21_second_cart")
	expect(d.cents==before-3700 and d.orders.size()==1,"draft does not alter paid order")
	await button("Review cart")
	await button("Remove")
	await button("View deliveries")
	await view("21_paid")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","phone exits")
	await interact("door")
	await view("22_door")
	await button("Lower the garage")
	game.garage._process(2.1)
	game._process(2.1)
	await view("22_night")
	await button("Cash breakdown")
	await view("22_breakdown")
	await button("This week")
	await view("22_week")
	var report:Dictionary=shop.weekly()
	var total:int=report.start
	for entry in game.house.lines(report):total+=entry[1]
	expect(total==d.cents and report.bonus>0,"bonuses counted once")
	await key(KEY_ESCAPE)
	await button("Start Tuesday")
	if game.mode=="intro":await key(KEY_ESCAPE)
	game.garage._process(9.)
	await interact("delivery")
	await view("23_drop","Kit")
	await button("Collect the order")
	await view("23_choice")
	expect(d.gear.has("driver") and not d.powered,"collection keeps manual driver")
	await button("Equip the electric")
	expect(d.powered,"explicit equip")
	restore_snapshot()

func run():
	tech=not OS.get_cmdline_user_args().has("--cozy")
	selected=("engineering" if tech else "cozy")+("_"+str(root.size.x) if capture else "_headless")
	if OS.get_cmdline_user_args().has("--review"):selected+="_review"
	folder="res://build/four/counter/"+selected+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(10)
	shop=game.shop
	expect(game.fixture and shop.save_path==SAVE,"fixture isolated")
	shop.save_path=folder+"campaign.save"
	game.start(tech)
	await frames(3)
	await key(KEY_ESCAPE)
	d=game.d
	expect(game.mode=="walk","first morning")
	print("Actual window ",root.size," logical ",root.content_scale_size," normal motion ",not game.reduced)
	var narrow:=Button.new()
	narrow.clip_text=true
	narrow.text="Text too wide for this button"
	narrow.size.x=20.
	expect(not fits(narrow),"negative control detects clipped labels")
	narrow.free()
	await intake_route()
	if errors:return
	await service_route(1,true)
	if errors:return
	await interact("shelf")
	await button("02")
	game.reduced=true
	game.apply_preferences()
	await service_route(2,OS.get_cmdline_user_args().has("--same-day"))
	if errors:return
	await phone_route()
	if errors:return
	await preload("res://tests/mixer_exit4.gd").finish_scene(game)
	await frames(4)
	print("Checked ",checks," views, ",buttons_seen," buttons. Max body ",highest," / 600. Scrolled ",tall)
	print("PASS ",count," counter and household checks")
	quit(0)
