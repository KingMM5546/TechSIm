extends "res://tests/build2.gd"
## Navigate the actual business book by pointer, F4, Tab and Esc. Checkpoints
## come exclusively from fully paid transaction runs in tests/career4.gd.
const Firm=preload("res://campaign/firm.gd")
const Line=preload("res://campaign/line.gd")
const Special=preload("res://specialists/catalog.gd")
var findings:=[]
var inspected:=0
var state_root:="res://build/four/routes/"

func snap(label:String):
	if errors:return
	await super(label)
	if game.mode not in ["memory","career"]:return
	var scene:Control=game.ui.modal
	var rect:=Rect2(-1,-1,1282,722)
	var interactive:=[]
	for node in scene.find_children("*","Control",true,false):
		if not node.is_visible_in_tree() or not node.has_meta("bounds"):continue
		var area:Rect2=node.get_global_rect()
		var intended:Rect2=node.get_meta("bounds")
		inspected+=1
		expect(rect.encloses(area),"screen "+node.text)
		if node is Button:
			var face:Font=node.get_theme_font("font")
			var px:int=node.get_theme_font_size("font_size")
			var width:=face.get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			if width>area.size.x-10.:findings.append([label,node.text,width,area.size.x])
			for other in interactive:expect(not other.intersects(area),"intersecting buttons "+node.text)
			interactive.append(area)
		if not intended.grow(1.1).encloses(area):
			findings.append([label,node.text,area,intended])
		if node is Label and node.autowrap_mode!=TextServer.AUTOWRAP_OFF:
			var needed:float=node.get_minimum_size().y
			if needed>intended.size.y+1.:findings.append([label,node.text,needed,intended.size.y])
	expect(is_instance_valid(game.ui.first) and game.ui.first.is_inside_tree(),"button focus")

func restore_game(id:String):
	if errors:return
	var f:=FileAccess.open(state_root+id+".bin",FileAccess.READ)
	expect(f!=null,"prepare checkpoints using career4 first")
	if errors:return
	var item:Dictionary=f.get_var()
	f.close()
	expect(Journal.valid(item),"clean checkpoint "+id)
	game.shop.data=item
	game.shop.events.clear()
	game.d=item
	game.d.story=true
	game.ui.pinned=""
	game.walk()
	game.persist()
	await frames(3)
	expect(game.garage.site==item.career.site,"matches location after resuming "+id)

func check_amounts():
	for pair in [[0,"$0.00"],[100,"$1.00"],[99999,"$999.99"],[100000,"$1,000.00"],[-110507,"−$1,105.07"],[129423293,"$1,294,232.93"]]:
		expect(game.cash(pair[0])==pair[1] and game.career.dollars(pair[0])==pair[1].trim_suffix(".00"),"Consistent amounts "+pair[1])

func featured_opening():
	check_amounts()
	# No transaction or reroll. Preview both kickoff card layouts, then
	# return to this private fixture's exact original calendar.
	var original:int=game.d.seed_value
	var seen:={}
	for seed_value in range(1,100):
		game.d.seed_value=seed_value
		var event:Array=Firm.Streets.FESTIVALS[Firm.Streets.festival(game.d)]
		var lesson:bool="pad" in event[2]
		if seen.has(lesson):continue
		seen[lesson]=true
		game.career.overview()
		await snap("01a-exception" if lesson else "01b-festival")
		var labels:Array=game.ui.modal.find_children("*","Label",true,false)
		expect(labels.any(func(l):return l.is_visible_in_tree() and "90% or better" in l.text and ("Maya" in l.text)==lesson),"First customer grant exception matches the event")
		if seen.size()==2:break
	game.d.seed_value=original
	game.career.overview()
	await frames(2)
	expect(seen.size()==2,"Review both first-day grant cards")

func reviews():
	context="welcome"
	await button("Start Engineering")
	await key(KEY_ESCAPE)
	await key(KEY_F4)
	await snap("01-home")
	await featured_opening()
	await button("See the store")
	await snap("02-savings")
	await key(KEY_ESCAPE)
	await button("Locations")
	await snap("03-places")
	await button("Contracts")
	await snap("04-no-lab")
	await button("Automation")
	await snap("05-no-line")
	await button("Memories")
	await snap("06-no-album")
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","back from book")
	await key(KEY_ESCAPE)
	await snap("07-pause")
	await button("Career and travel")
	await key(KEY_ESCAPE)
	expect(game.mode=="pause","career to pause")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	await snap("08-map")
	await button("Career and travel")
	await key(KEY_ESCAPE)
	expect(game.mode=="board","planner return")
	await key(KEY_TAB)
	good_purchase_guard()

func good_purchase_guard():
	var d:Dictionary=game.d
	expect(not d.career.deeds and not d.career.optics and not d.career.machines and not d.books.capital,"no preview purchase")

func moving():
	await restore_game("deeds-1")
	var wallet:int=game.d.cents
	await key(KEY_F4)
	await snap("09-go")
	await button("Locations")
	await button("Review purchase")
	await snap("10-offer")
	expect(game.ui.first.text=="Back" and game.ui.first.has_focus(),"confirmation defaults to Back")
	await button("Buy for")
	await snap("11-corner")
	expect(game.d.cents==wallet-Firm.SITE_COST[1] and game.mode=="memory","paid deed")
	await button("View picture")
	expect(game.cues.instruction=="scene_corner","first scene narration")
	await snap("12-full")
	await frames(8)
	expect(not game.cues.narration.playing,"art viewer silences story")
	await key(KEY_ESCAPE)
	expect(not game.cues.narration.playing,"return to story does not auto-restart it")
	await key(KEY_F3)
	expect(game.cues.narration.playing and game.cues.instruction=="scene_corner","story replay via F3")
	await button("Continue")
	await snap("13-owned")
	await button("Travel here")
	expect(game.mode=="walk" and game.garage.site==1,"travel into corner")
	await frames(15)
	await snap("14-corner")
	await key(KEY_TAB)
	await snap("15-map")
	await button("Pin a destination")
	await snap("16-pin")
	await button("Specialist bench")
	expect(game.ui.pinned=="specialist" and game.mode=="walk","real specialist directions")
	await key(KEY_F4)
	await button("Contracts")
	await button("Review equipment")
	await snap("17-reader")
	await button("Install for")
	await snap("18-freight")
	await button("Continue")
	await snap("19-cases")
	await button("Review case")
	await snap("20-case")
	await key(KEY_ESCAPE)
	await button("Automation")
	await button("Review parcel")
	await button("Install for")
	await snap("21-cart")
	expect(visible_note("You handle walk-ins."),"mail only at first installation")
	expect(game.ui.note.visible and game.ui.note.position.y>655.,"installation feedback clears navigation")
	await key(KEY_ESCAPE)
	var lot:Dictionary=game.d.career.lot
	expect(not lot.is_empty(),"crew receives work")
	await key(KEY_F4)
	await button("Automation")
	await button("Pause line")
	await key(KEY_ESCAPE)
	var phase:float=game.d.career.load
	await frames(10)
	expect(game.d.career.load==phase and not game.d.career.auto,"paused through exit")
	game.persist()
	check_data()

func visible_note(needle:String)->bool:
	for label in game.ui.modal.find_children("*","Label",true,false):
		if label.is_visible_in_tree() and needle in label.text:return true
	return false

# Each tab is built anew. Check both the actual counter state and the wording
# shown after a click, including a stopped line with a staffed counter.
func counter_states(postgame:bool):
	var c:Dictionary=game.d.career
	var staff:bool=c.counter
	var running:bool=c.auto
	var progress:float=c.load
	var balance:int=game.d.cents
	var started:float=game.d.time
	if postgame:await button("Automation")
	if not c.auto:await button("Run line")
	if not c.counter:await button("Manual")
	if errors:return
	var turn:=0
	var batch:="42a-overview-" if postgame else ("22a-counter-" if c.machines==2 else "29b-reception-")
	for pair in [[true,true],[true,false],[false,false],[false,true]]:
		if c.auto!=pair[0]:await button("Run line" if not c.auto else "Pause line")
		if c.counter!=pair[1]:await button("Manual" if not c.counter else ("Staffed" if c.auto else "Paused"))
		if errors:return
		expect(c.auto==pair[0] and c.counter==pair[1],"counter and line state")
		if not c.pending and not c.lot and c.today==Firm.Line.LIMIT[c.machines]:
			expect(visible_note("No parcels queued") and not visible_note("Shipment pending"),"empty line after last shipment")
		if postgame:await button("Overview")
		var match_copy:=["Staff take new drop-offs","You handle new drop-offs","You handle arrivals","Reception pauses with the line"]
		if c.machines==2:
			match_copy[0]="Staff take visits you’ve trained for."
			match_copy[1]="You handle arrivals. Staff can take a visit"
		if postgame:match_copy=["Staff can take new visits.","You’re on reception. The crew handles mail.","You’re on reception. The line is paused.","The line and reception are paused."]
		expect(visible_note(match_copy[turn]),"state-correct guidance "+str(pair))
		if c.machines>=3 and turn==0 and not postgame:
			expect(visible_note("Crew jobs count toward Planning Ahead.") and visible_note("Personal repair goals require your own work."),"business and personal achievement rules")
		if errors:return
		await snap(batch+str(turn))
		if postgame:await button("Automation")
		turn+=1
	if c.counter!=staff:await button("Manual" if not c.counter else ("Staffed" if c.auto else "Paused"))
	if c.auto!=running:await button("Run line" if not c.auto else "Pause line")
	if postgame:await button("Overview")
	expect(c.counter==staff and c.auto==running and progress==c.load and balance==game.d.cents and started==game.d.time,"settings preserve payment and work")

func expansion():
	await restore_game("deeds-2")
	await key(KEY_F4)
	await snap("22-mile")
	expect(game.d.career.machines==2,"first shop counter")
	await button("Automation")
	await counter_states(false)
	if errors:return
	await button("Locations")
	await button("Review purchase")
	await button("Buy for")
	await snap("23-works")
	await key(KEY_ESCAPE)
	await button("Travel here")
	expect(game.garage.site==0,"home from current store")
	await key(KEY_F4)
	await button("Locations")
	for b in game.career.buttons:
		if b.accessibility_name.begins_with("Tramworks"):
			await click(b.get_global_rect().get_center())
			break
	expect(game.garage.site==2,"travel into works")
	await frames(9)
	await snap("24-works")
	await key(KEY_TAB)
	await snap("25-map")
	await button("Pin a destination")
	await snap("26-directions")
	await key(KEY_TAB)
	await restore_game("machines-5")
	await key(KEY_F4)
	await button("Automation")
	await snap("27-expanded")
	await button("Upgrade")
	await snap("28-upgrade")
	await button("Install for")
	await snap("29-production")
	if not game.d.career.counter:await button("Manual")
	expect(game.d.career.counter,"trained reception")
	await button("Pause line")
	await snap("29a-pause")
	var front:Array=game.ui.modal.find_children("*","Button",true,false)
	expect(front.any(func(b):return b.is_visible_in_tree() and b.text.begins_with("Paused   ·   Switch")) and not Line.can_route(game.d),"paused reception clearly marked")
	await button("Run line")
	expect(game.d.career.auto and game.d.career.counter,"reception resumes with line")
	await counter_states(false)
	if errors:return
	await button("Shipping log")
	await snap("30-shipped")
	await button("My repairs")
	await snap("31-signed")
	await key(KEY_ESCAPE)
	var origin_pool:int=game.d.career.pool
	await button("Previous")
	await snap("32-filter")
	expect(game.ui.first.text=="Previous" and game.ui.first.has_focus(),"focus follows selected filter")
	await button("Next")
	expect(game.ui.first.text=="Next" and game.ui.first.has_focus() and game.d.career.pool==origin_pool,"select without stopping equipment")
	await button("Contracts")
	await snap("33-late")
	for i in 4:
		await button(Firm.Orders.TIERS[i+1])
		await snap("files"+str(i+1))
		await button("Review case")
		await snap("item"+str(i+1))
		await key(KEY_ESCAPE)
	await button("Memories")
	await snap("34-album")
	await button("Read the story")
	await snap("35-arrival")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	game.persist()
	check_data()

func ending():
	await restore_game("tier-3")
	expect(game.shop.tick(Firm.Route.DAY_SECONDS-game.d.time)=="","Advance to five")
	expect(Firm.Orders.intake_closed(game.d),"Timed intake closes at five")
	await key(KEY_F4)
	await button("Contracts")
	await snap("36-active")
	await button("Resume")
	await snap("37-job")
	await button("Return unfinished")
	await snap("38-return")
	await button("Keep the case")
	await key(KEY_ESCAPE)
	await button("Locations")
	await button("Travel here")
	expect(game.d.career.active.state.id=="iris","work stays reserved")
	await restore_game("endless")
	if game.d.time<Firm.Route.DAY_SECONDS:expect(game.shop.tick(Firm.Route.DAY_SECONDS-game.d.time)=="","Advance to five")
	await key(KEY_F4)
	await button("Contracts")
	await snap("38a-closed")
	await button("Review case")
	await snap("38b-intake")
	var waiting:Array=game.ui.modal.find_children("*","Button",true,false)
	expect(waiting.any(func(b):return b.text=="Find the closing switch"),"after hours offers a route to close")
	expect(not waiting.any(func(b):return b.text=="Receive instrument"),"no unpaid fresh intake after five")
	await key(KEY_ESCAPE)
	await key(KEY_F4)
	await restore_game("after")
	await key(KEY_F4)
	await snap("39-home")
	await key(KEY_ESCAPE)
	await interact("sofa")
	await snap("40-bean")
	await button("Sit with Bean")
	await snap("41-end")
	await button("Keep playing")
	expect(game.mode=="walk" and game.d.career.homecoming,"endless")
	await key(KEY_F4)
	await snap("42-postgame")
	await counter_states(true)
	if errors:return
	if not Firm.Orders.intake_closed(game.d):
		expect(game.shop.tick(Firm.Route.DAY_SECONDS-game.d.time)=="","reach end of shift")
		await button("Overview")
	expect(visible_note("New cases open tomorrow.") and not visible_note("Take an alien case"),"endless late intake copy")
	expect(visible_note("After hours") and not visible_note("Open for business"),"clocked out")
	await snap("42b-evening")
	while not errors and game.d.queue:expect(game.shop.decline()=="","finish outstanding meetings")
	if game.shop.rent_due():expect(game.shop.pay_rent()=="","pay rent")
	if errors:return
	expect(game.shop.close_day(true)=="","postgame close")
	expect(game.shop.next_day()=="","new morning")
	await button("Overview")
	expect(visible_note("Before opening") and not visible_note("Open for business"),"morning status before opening")
	await snap("42c-morning")
	await button("Memories")
	await snap("43-memories")
	for i in 8:
		await button("%02d"%(i+1))
		await button("Read the story")
		await snap("memory"+str(i+1))
		var id:String=game.career.active_story
		var line:Array=preload("res://audio/player_lines.gd").LINES["scene_"+id]
		var words:Array=game.career.Album.STORIES[id]
		expect(line[0]==words[2]+" "+words[3],"story copy matches speech "+id)
		expect(game.cues.instruction=="scene_"+id and game.cues.narration.playing,"speaking "+id)
		await key(KEY_ESCAPE)
		await frames(7)
		expect(not game.cues.narration.playing,"cancel story on departure "+id)
		if id=="signal":
			# Reopen the same page without the optional award, as in an old save.
			var receipt:bool=game.d.career.get("first_controller",false)
			game.d.career.erase("first_controller")
			await button("Read the story")
			await snap("memory7-unknown")
			expect(visible_note("Three little pulses.") and not visible_note("Maya"),"only recall verified work")
			await key(KEY_F3)
			expect(game.cues.narration.playing and game.cues.instruction=="scene_signal","replay the short reading")
			await key(KEY_ESCAPE)
			if receipt:game.d.career.first_controller=true
			await frames(7)
	game.read_aloud=false
	await button("Read the story")
	await key(KEY_F3)
	expect(not game.cues.narration.playing,"silent subtitles respected")
	await key(KEY_ESCAPE)
	game.read_aloud=true
	await key(KEY_ESCAPE)
	expect(game.mode=="walk","back from story")
	game.persist()
	check_data()

func reference_loan():
	await restore_game("endless")
	if errors:return
	var d:Dictionary=game.d
	var shop=game.shop
	for action in ["auto","counter"]:expect(Line.switch(d,action,0)=="","take manual visits")
	expect(shop.close_day(true)=="" and shop.next_day()=="" and shop.open()=="","day after homecoming")
	while is_finite(shop.next_eta()) and not errors:expect(shop.wait_for_next()=="","normal arrivals")
	expect(shop.accept_all()=="","accept tickets")
	if shop.tray_count():expect(shop.batch()=="","store tray")
	expect(shop.take(1)=="","carry bay one")
	if errors:return
	var j:Dictionary=shop.job(1)
	var owned:Dictionary=d.gear.duplicate()
	var funds:int=d.cents
	expect(game.Supply.reference_available(d,j),"eligible despite full ownership")
	shop.pop_events()
	game.sync_world()
	game.persist()
	await interact("phone")
	await button("Testers")
	await button("Borrow for one job")
	await snap("40-reference-list")
	if errors:return
	for b in game.ui.modal.find_children("*","Button",true,false):
		if not b.text.begins_with("#"):continue
		var face:Font=b.get_theme_font("font")
		var w:=face.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
		var secondary:Array=b.find_children("*","Label",true,false)
		var cap:float=b.get_global_rect().position.x+16.+w
		for t in secondary:
			expect(t.get_global_rect().position.x>=cap,"price gap "+b.text+" and "+t.text)
	await button(game.number(j))
	await snap("41-reference")
	expect(game.ui.first.text=="Keep using mine for free" and game.ui.first.has_focus(),"free choice by default")
	await key(KEY_ENTER)
	expect(game.mode=="walk" and not j.loan and funds==d.cents,"no charge on decline")
	await interact("phone")
	await button("Testers")
	await button("Borrow for one job")
	await button(game.number(j))
	await button("Borrow reference")
	expect(game.mode=="walk" and j.loan=="ordered" and game.held_goal(j)[0]=="delivery","wait for loan delivery")
	expect(d.cents==funds and not d.books.hire and d.gear==owned,"no charge on order")
	check_data()
	for place in ["walk","bench","instruments"]:
		if place=="bench":await interact("bench")
		if place=="instruments":await key(KEY_G)
		if errors:return
		game.cues.speaker.stop()
		await key(KEY_F3)
		var voice=game.guide_voice
		expect(voice.visible and "drop-off" in voice._caption and game.cues.instruction=="tester_delivery","reference loan F3 "+place)
		if place!="walk":expect(game.bench.tester_ordered and not game.bench.has_tester(),"owned meter held back during reference order")
		if place=="instruments":expect(game.bench.dock_open and game.dock.instruments.now()=="missing","collection required at Tests")
	await leave_bench()
	game.garage._process(9.)
	expect(game.garage.delivery_ready(),"Kit reached the parcel table")
	if errors:return
	await interact("delivery")
	await snap("42-reference-kit")
	await button("Collect the order")
	expect(j.loan=="collected" and shop.equipment(1)==owned and not d.books.hire and d.cents==funds,"collected without charge")
	expect(game.guide_voice.context() not in ["tester_delivery","gear"],"no repeat instruction after reference collection")
	check_data()

func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--routes-at="):state_root=arg.trim_prefix("--routes-at=")+"/"
	folder="res://build/four/business"+str(DisplayServer.window_get_size().x)+"/"
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(7)
	if "--reference-only" in OS.get_cmdline_user_args():
		await button("Start Engineering")
		await key(KEY_ESCAPE)
		await reference_loan()
	elif not smoke:
		await reviews()
		if not errors:await moving()
		if not errors:await expansion()
		if not errors:await ending()
		if not errors:await reference_loan()
	else:
		await reviews()
	print("Inspected ",inspected," controls, layout findings ",findings.size())
	for item in findings.slice(0,20):print("Layout ",item)
	if not errors:expect(findings.is_empty(),"layout findings")
	if not errors:await finish()
