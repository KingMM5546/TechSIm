extends "res://tests/shift.gd"
## Play the full ticket round through the UI, starting from a clean fixture.
## Station entry and waiting are accelerated. Device and menu input use the
## same camera projections, click targets and hotkeys as the released build.
const Fit=preload("res://bench/service.gd")
const Catalog=preload("res://shop/catalog.gd")
var key_map:={"driver":KEY_1,"pick":KEY_2,"tweezers":KEY_3,"meter":KEY_4,"hand":KEY_SPACE}
var screenshots:=0
var prefix:="v2/"
var montage:=false
var fast:=false

func snap(id:String):
	if fast and not capture: await frames(2)
	else: await super.snap(prefix+id)
	screenshots+=1

func initialise():
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game=preload("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(9)
	check(game.shop.save_path==path,"isolated save")
	await snap("title")
	await button("Start Tech" if tech else "Start Cozy")
	check(game.d.queue==Catalog.PEOPLE,"five arrivals")
	await snap("start")
	await key(KEY_TAB)
	await snap("board")
	await button("Find a station")
	await snap("map")
	await button("Supply phone")
	check(game.ui.pinned=="phone","pin phone")
	await snap("pinned")
	await key(KEY_ESCAPE)
	await snap("pause")
	await button("Sound & comfort")
	await snap("mixer")
	await button("Next track")
	await button("Reduced motion")
	check(game.reduced and game.cues.track==1,"skip and reduced motion")
	await button("Reduced motion")
	await key(KEY_M)
	check(game.cues.muted,"sound off")
	await key(KEY_M)
	await key(KEY_ESCAPE)
	await button("Continue")
	for i in 5:
		await enter("intake")
		check(game.garage._clients.at_counter(Catalog.PEOPLE[i],false),"at intake "+Catalog.PEOPLE[i])
		await snap("intake_"+str(i))
		await button("Issue")
		check(game.tray_count()==i+1,"tray after "+Catalog.PEOPLE[i])
		if capture: await create_timer(1.521).timeout
	await enter("shelf")
	await snap("full_tray")
	await button("Store drop")
	await snap("five_bays")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	await snap("all_tickets")
	await key(KEY_TAB)

func check_snapshot():
	check(game.save_error.is_empty(),"save succeeded")
	var restored=game.Shop.new()
	restored.save_path=path
	check(restored.load_game().is_empty(),"restore succeeded")
	check(restored.data.stock==game.d.stock and restored.job(game.d.carried).repair==game.shop.job(game.d.carried).repair,"stock & work restored")

func hover_target(at:Vector2):
	var ev:=InputEventMouseMotion.new()
	ev.position=at
	root.push_input(ev,true)
	await frames(2)

func gear_action(id:String):
	if failed: return
	var start:=point(id)
	if failed: return
	var end:=Vector2.INF
	if tech:
		if id.begins_with("bolt") or (id.begins_with("screw") and game.bench.r.stage=="loosen"):
			end=start-Vector2(0.,32.)
		if id in ["old","lint"]: end=start+Vector2(33.,1.)
		if id=="fan_in": end=point("jack")
	await click(start,end)

func dock_action(id:String):
	if failed: return
	check(game.dock.visible,"dock visible "+id)
	var pos:Vector2=game.dock.position+game.dock.TARGETS[id].get_center()
	await click(pos)

func run_test(k:String,id:String):
	await dock_action(id)
	check(game.bench.testing==id,"sweep started "+id)
	if capture and id=="load":
		await create_timer(.52).timeout
		await snap(k+"_sweep")
	for i in 600:
		if game.bench.testing=="": break
		await process_frame
	check(id in game.bench.r.checks,"dock passed "+id)

func consumable(k:String,id:String,supply:String):
	var b=game.bench
	await key(KEY_B)
	check(game.mode=="caddy","supply caddy")
	await snap(k+"_caddy_"+supply)
	await button("Equip   /   "+Catalog.TITLE[supply])
	check(game.mode=="bench" and b.tool==supply,"equipped "+supply)
	var before:int=game.d.stock[supply]
	b.act("inside","",0)
	check(game.d.stock[supply]==before,"misclick preserved "+supply)
	if tech and supply=="swab":
		await click(point(id))
		check(game.d.stock[supply]==before,"short wipe preserved swab")

func do_gear(ticket:int):
	var b=game.bench
	var r:Dictionary=b.r
	var k:String=r.kind
	await snap(k+"_arrived")
	await gear_action("power")
	check(r.stage=="isolate","diagnosed "+k)
	await snap(k+"_warning")
	await dock_action("isolate")
	check(r.stage=="loosen","isolated "+k)
	await key(KEY_X)
	await key(KEY_1)
	await hover_target(point("screw0"))
	await snap(k+"_driver")
	for i in 4:
		for turns in (1 if game.d.powered else 2):
			await gear_action("screw"+str(i))
			if failed: return
	check(r.turns.count(0)==4,"cleared "+k+" panel screws")
	await key(KEY_2)
	await gear_action("rear")
	check(r.stage=="inside","released "+k)
	await key(KEY_SPACE)
	await hover_target(Vector2(0,0))
	await snap(k+"_interior")
	await key(KEY_J)
	await snap(k+"_sheet")
	await key(KEY_J)
	await key(KEY_C)
	await snap(k+"_microscope")
	await key(KEY_C)
	await key(KEY_4)
	await gear_action(Fit.current(r)[0])
	check(b.reading=="0.00 V","probes on "+k)
	var step:=0
	for row in Fit.STEPS[k]:
		var id:String=row[0]
		var tool:String=row[1]
		if tool in Catalog.ITEMS:
			await consumable(k,id,tool)
		elif b.tool!=tool:
			await key(key_map[tool])
		var stock:Dictionary=game.d.stock.duplicate()
		if tool in Catalog.ITEMS or id in ["bolt0","fan_in","strip","refit"]:
			await hover_target(point(id))
			await snap(k+"_use_"+id)
		for n in (2 if tool=="driver" and not game.d.powered else 1):
			await gear_action(id)
			if failed: return
		step+=1
		if tool in Catalog.ITEMS: stock[tool]-=1
		check(r.step==step and game.d.stock==stock,k+" step "+id)
		if failed: return
		if id in ["lift","die","lint","path","tape"]:
			check_snapshot()
			await snap(k+"_after_"+id)
			if id=="die":
				await key(KEY_ESCAPE)
				await key(KEY_ESCAPE)
				await enter("bench")
				b=game.bench
				check(r.step==step and b.r==r,"resume PC under fresh paste")
	await key(KEY_SPACE)
	await gear_action("cover")
	check(r.stage=="tighten","cover refitted "+k)
	await key(KEY_1)
	for i in 4:
		if tech:
			await gear_action("slot"+str(i))
			if i==0: await snap(k+"_held_screw")
		for turns in (1 if game.d.powered else 2):
			await gear_action("screw"+str(i))
			if failed: return
	check(r.stage=="test","fastened "+k)
	await key(KEY_Z)
	await key(KEY_SPACE)
	await dock_action("isolate")
	await gear_action("power")
	check(r.tested and game.shop.receipt(ticket).score==92,"usable "+k)
	await dock_action("load")
	await key(KEY_ESCAPE)
	check(not r.checks and not b.testing,"interrupted test cancelled")
	await run_test(k,"load")
	await run_test(k,"signal")
	await snap(k+"_pass")
	check(game.shop.receipt(ticket).score==100,"perfect "+k)
	check_snapshot()
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	check(game.mode=="walk","left "+k+" bench")

func run():
	var args:=OS.get_cmdline_user_args()
	fast="--fast" in args
	await initialise()
	if failed: return
	if args.has("--first"):
		await key(KEY_ESCAPE)
		await button("Save and quit")
		return
	var order:Array=[1,2,3,4,5]
	if args.has("--gear"): order=[5,4,3]
	for i in order:
		if failed: return
		await enter("shelf")
		await button(Catalog.PEOPLE[i-1])
		check(game.d.carried==i,"carrying "+str(i))
		await snap("holding"+str(i))
		if i==5:
			check(game.goal()[0]=="phone","missing parts guide to phone")
			await enter("phone")
			await snap("store")
			await button("T22 display flex")
			await snap("checkout")
			var money:int=game.d.cents
			await button("Back to catalog")
			check(game.d.cents==money,"cancel order")
			await button("T22 display flex")
			await button("Confirm purchase")
			check(game.d.stock.ribbon==1 and game.d.cents==money-800,"T22 display flex delivered")
			await snap("delivered")
			await key(KEY_ESCAPE)
			check(game.goal()[0]=="bench","stocked guide to bench")
		await enter("bench")
		if i<=2:
			await snap("bench")
			await repair("order"+str(i))
		else: await do_gear(i)
		if failed: return
		await settle(i)
		if i==1:
			await enter("phone")
			await button("Order now")
			check(game.d.powered,"rush driver")
	if order.size()==5:
		check(game.shop.finished(),"round finished")
		check(game.d.cents==31650,"five jobs less rush and flex")
		check(game.d.stock==Catalog.blank(),"starter kit exhausted")
		await key(KEY_TAB)
		await snap("done")
		await key(KEY_TAB)
		await enter("sofa")
		await snap("summary")
		await button("Sleep until")
		check(game.d.queue==Catalog.PEOPLE and game.d.jobs.is_empty() and game.d.history.size()==1,"new round")
		check(game.d.powered and game.d.cents==31650 and game.d.stock==Catalog.blank(),"equipment, cash and supplies carry")
		await key(KEY_TAB)
		await snap("new_round")
		await key(KEY_TAB)
	if order.size()==5:
		var counts:Dictionary=game.cues.played
		for id in ["ticket","paid","intake","pickup_counter"]:
			check(counts.get(id,0)==5,"one "+id+" per customer")
		check(counts.get("supply",0)==1 and counts.get("driver_order",0)==1,"one sound per purchase")
		check(counts.get("cancel",0)==3,"three interrupted sweeps")
		check(not counts.has("select"),"no generic button overlay")
	print("PASS workshop / tech=",tech," screens=",screenshots," cues=",game.cues.played)
	await key(KEY_ESCAPE)
	await button("Save and quit")
