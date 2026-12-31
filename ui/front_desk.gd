extends RefCounted
## An appointment can contain two devices belonging to the same person.
## The serial stays with the repair even after a numbered bay is reused.
const Catalog=preload("res://shop/catalog.gd")
const Supply=preload("res://shop/supply.gd")
const Route=preload("res://shop/route.gd")
const Price=preload("res://shop/pricing.gd")
const Fasteners=preload("res://bench/fasteners.gd")
const Dispatch=preload("res://shop/dispatch.gd")
const Diagnosis=preload("res://bench/diagnosis.gd")
const Growth=preload("res://shop/workshop.gd")
const Sheet=preload("res://ui/counter4.gd")
var g
var ui
var shop

func attach(game):
	g=game
	ui=g.ui
	shop=g.shop

func _side(name:String,usual:int) -> int:
	var head:Vector2=g.garage.visitor_point(name)
	if head.x<0.: return usual
	return -1 if head.x>642 else 1

func wait_next():
	var err:String=shop.wait_for_next()
	if err:
		ui.toast(err,false)
		return
	g.sync_world()
	g.receive_events()
	g.cues.play("quick_wait")
	var here:String=g.garage.station()
	var next_pickup:bool=g.d.pickups and (here=="pickup" or not g.d.queue or shop.slots_free()==0)
	var station:="pickup" if next_pickup else "intake"
	if here!=station:
		ui.pinned=station
		g.walk()
		var who:String=g.d.pickups.front().name if next_pickup else g.d.queue.front()
		ui.toast(who+" is waiting at "+g.STATIONS[station].to_lower()+".")
	elif next_pickup: pickup()
	else: intake()

func _arrival_option():
	var delay:float=shop.next_eta()
	if is_finite(delay):
		ui.slim("Meet the next neighbor now    ·    Skip %d s"%ceili(delay),wait_next,true)

func _tester(key:String)->String:
	if g.d.gear.has(key): return "On your bench"
	if Supply.manifest(g.d).has(key): return "Collect at drop-off"
	if Supply.planned(g.d,key): return "Arrives tomorrow"
	return "Buy or borrow"

# The calendar's pledge remains tied to the offer. At the counter, quote
# only grants the player can still earn at the current shift time.
func _possible_award(item:Dictionary)->int:
	return 0 if shop.late_offer(item) else g.Firm.Streets.pledge(g.d,item)

func _offer_row(item:Dictionary,show_owner:bool):
	var row:HBoxContainer=ui.row()
	ui.picture(row,item.kind,74,52)
	var copy:=Sheet.stack(row,1)
	var who:String=item.name+"  ·  " if show_owner else ""
	var tester:String=Catalog.TESTER[item.kind]
	var deadline:String=("5 PM " if g.d.tech else "Pickup ")+("today" if item.same else "tomorrow")
	var late:bool=shop.late_offer(item)
	if late:deadline="Past due   ·   −5 REP"
	var gear:String=Supply.title(tester)+(" ready" if g.d.gear.has(tester) else " needed")
	if Supply.manifest(g.d).has(tester):gear=Supply.title(tester)+" ordered"
	ui.text_block(copy,who+Catalog.MODEL[item.kind]+"  ·  "+Dispatch.symptom(item),16,ui.INK,ui.medium)
	var award:=_possible_award(item)
	ui.text_block(copy,gear+"  ·  "+deadline,15,ui.RUST if late else ui.SUB,ui.normal)
	# Keep the conditional grant with the quote. Long instrument names
	# and deadlines should never separate a sponsor amount from its label.
	var price:=Sheet.stack(row,1)
	price.size_flags_horizontal=Control.SIZE_SHRINK_END
	ui.label(price,g.cash(Catalog.QUOTES[item.kind]),17,ui.GREEN,ui.mono,HORIZONTAL_ALIGNMENT_RIGHT)
	if award:ui.label(price,"+$%d sponsor"%int(award/100.),15,ui.GREEN,ui.normal,HORIZONTAL_ALIGNMENT_RIGHT)

func _terms(v:Dictionary):
	var fee:int=Catalog.QUOTES[v.kind]
	var tester:String=Catalog.TESTER[v.kind]
	var timing:="today" if v.same else "tomorrow"
	Sheet.product(ui,v.kind,Catalog.MODEL[v.kind],Catalog.DEVICE[v.kind])
	ui.rule()
	Sheet.cash(ui,"Quoted fee at pickup",fee,true)
	var award:=_possible_award(v)
	if award: Sheet.cash(ui,"Local sponsor   ·   90+ by hand, on time",award,false,true)
	Sheet.cash(ui,"Perfect repair tip  ·  99–100%",Price.result(100,fee,false).tip,false,true)
	Sheet.text_row(ui,Supply.title(tester),_tester(tester))
	if not g.d.gear.has(tester) and not Supply.manifest(g.d).has(tester):
		ui.line("Call Kit to borrow one. "+g.cash(Supply.RENTAL)+" comes out of this repair.",16,ui.SUB)
	ui.rule()
	if g.d.tech:
		var late:bool=shop.late_offer(v)
		ui.line(("Past due" if late else "Notify by 5 PM "+timing)+"   ·   Late work costs 5 REP",16,ui.RUST if late else ui.SUB,ui.medium)
	else:
		ui.line("Paid at pickup"+(" today." if v.same else " from tomorrow."),16,ui.SUB,ui.medium)

func intake(nearby:=false):
	if g.d.queue and not nearby and not g.await_counter(g.d.queue.front(),false): return
	g.cues.play("intake")
	var v:Dictionary=shop.offer()
	var free:int=shop.slots_free()
	var space:="%d of %d bays free"%[free,Route.BAYS]
	if not v:
		g.page("Service counter   ·   "+space,"Drop-off",1,455)
		if shop.closed():
			if g.d.phase!="morning":ui.line("Closed for the day. Use the wall switch to review the books.")
			elif g.garage.site:ui.line("Open the store at the wall switch.")
			else:ui.line("Open the garage at the switch by the couch.")
		elif g.d.visits:
			ui.line("Your next customer is on the way.")
			_arrival_option()
		elif g.d.pickups:
			ui.line("No more drop-offs today. "+g.d.pickups.front().name+" is at pickup.")
			ui.action("Show me pickup",g.desk.pin.bind("pickup"))
		else:
			ui.line("No more drop-offs today. Finish a repair or close up at the wall switch.")
		Sheet.back(g)
		return
	g.page("Drop-off   ·   "+space,v.name,_side(v.name,1),510)
	g.mode="intake"
	g.say(v.name,g.speech_id(v.name,0),"in/"+v.name)
	var two:bool=not v.extra.is_empty()
	var words:String=g.speech(v.name,0)
	# Maya's voiced opening already states what happened.
	if v.group!=1:words+=" "+Dispatch.complaint(v,Route.complaint(v.kind))
	if two:words+=" I’ve got one more with me."
	Sheet.dialogue(ui,v.name,words)
	if two:
		ui.body.add_theme_constant_override("separation",6)
		ui.rule()
		_offer_row(v,false)
		_offer_row(v.extra,false)
		ui.rule()
		if _possible_award(v) or _possible_award(v.extra):ui.line("Sponsor pays for 90% or better, by hand and on time.",15,ui.GREEN)
		if g.d.tech:ui.line("Notify by the time shown. Late work costs 5 REP per ticket.",15)
		ui.line("Each repair takes a bay. Pick one and the other goes home.",16)
		if free>1:
			var total:int=Catalog.QUOTES[v.kind]+Catalog.QUOTES[v.extra.kind]
			ui.action("Accept both repairs    ·    "+g.cash(total),issue.bind(false,true))
		if free>0:
			var choose=ui.row()
			ui.small_button(choose,"First only",issue)
			ui.small_button(choose,"Second only",issue.bind(false,false,true))
	else:
		_terms(v)
		if free>0:ui.action("Accept repair    ·    #%02d"%g.d.serial,issue)
	if free<=0:
		ui.line("No free bays. Return a device or pass on this job.",16,ui.RUST,ui.medium)
	elif free>1 and g.d.queue.size()>1:
		ui.slim("Review everyone waiting    ·    %d repairs"%shop.waiting().size(),review_waiting)
	var row=ui.row()
	var pass_button:Button=ui.small_button(row,"Pass on this job",pass_job)
	var leave:Button=ui.small_button(row,"Back",g.navigate(g.walk))
	Sheet.quiet(ui,pass_button)
	Sheet.quiet(ui,leave)
	if free<=0:leave.grab_focus()

func review_waiting():
	g.cues.play("review_many")
	var waiting:Array=shop.waiting()
	var n:=waiting.size()
	if not n:intake(true);return
	g.page("Drop-off   ·   %d bays free"%shop.slots_free(),"Take %d repairs?"%n,_side(waiting.front().name,1),588)
	g.back=intake.bind(true)
	ui.body.add_theme_constant_override("separation",6)
	var total:=0
	for v in waiting:
		_offer_row(v,true)
		total+=Catalog.QUOTES[v.kind]
	ui.rule()
	Sheet.cash(ui,"Combined quotes",total,true)
	if waiting.any(func(item):return _possible_award(item)>0):ui.line("Sponsor pays for 90% or better, by hand and on time.",15,ui.GREEN)
	# If the last free bay cuts through a pair, accepting the whole
	# preview takes only the first ticket. Warn before either is committed.
	var last:Dictionary=waiting.back()
	if last.get("extra",{}):
		ui.line("One bay for "+last.name+". The second device goes home.",16,ui.RUST,ui.medium)
	var hint:String="Borrow missing testers for "+g.cash(Supply.RENTAL)+" per job at the yellow phone."
	if g.d.tech:
		hint+=" Late work costs 5 REP per ticket."
	ui.line(hint,16)
	ui.action(("Take all %d to the shelf" if g.d.skill.sort else "Take all %d to the tray")%n,issue.bind(true))
	Sheet.back(g,"Back")

func issue(all_waiting:=false,pair:=false,second_only:=false):
	if g.mode!="intake" and not (all_waiting and g.mode=="panel"):return
	var before:int=g.d.jobs.size()
	var err:String=shop.accept_all() if all_waiting else shop.accept(pair,second_only)
	var count:int=g.d.jobs.size()-before
	var note:="Accepted %d repairs. Visit the shelf to choose one."%count if count>1 else "Ticket issued. Take another order or visit the shelf."
	ui.paper.talk_time=0.
	g.commit(err,g.walk,note,"ticket")

func pass_job():
	if g.mode!="intake":return
	var v:Dictionary=shop.offer()
	if not v:return
	ui.paper.talk_time=0.
	g.commit(shop.decline(),g.walk,v.name+" will try someone else. No penalty.","pass_job")

func status(j:Dictionary) -> String:
	if not j:return "Available"
	if j.id==g.d.carried:return "In hand"
	if Growth.busy(g.d,j):return "Paused" if g.d.skill.cell.paused else "In fixture"
	if j.tray:return "On tray"
	if j.arrived:return "At pickup" if j.ready else "Retest"
	if j.ready:
		if j.collect_on>g.d.day:return "Tomorrow"
		if g.d.phase=="morning" or j.arrival<0:return "Due today"
		return "On the way"
	if j.repair.stage=="diagnose":
		var key:String=Catalog.TESTER[j.kind]
		if shop.equipment(j.id).has(key):return "New"
		if Supply.tester_pending(g.d,j):return "Collect tester"
		return "Needs tester"
	return "In progress"

func _bay(j:Dictionary,id:int):
	if not j:
		var row:HBoxContainer=ui.row()
		row.custom_minimum_size.y=43
		ui.label(row,"  %02d    "%id,16,ui.DIM,ui.mono)
		ui.label(row,"Available",16,ui.SUB,ui.normal)
		return
	var active:bool=j.id==g.d.carried
	var enabled:bool=not active and not Growth.busy(g.d,j)
	var first:bool=g.d.pickups and g.d.pickups.front().id==id
	var button:=Sheet.list_action(ui,"%02d"%id,take.bind(id),55,first or active,enabled)
	button.add_theme_font_override("font",ui.mono)
	var row:=Sheet.row_content(button,46)
	ui.picture(row,j.kind,62,45)
	var info:=Sheet.stack(row,0)
	ui.text_block(info,j.name+"   ·   "+Catalog.MODEL[j.kind],17,ui.INK,ui.medium)
	var ticket:="Ticket #%02d"%j.serial
	if g.d.tech and not j.ready:ticket+="   ·   "+("Overdue" if shop.late(j) else "5 PM "+("today" if j.due<=g.d.day else "tomorrow"))
	ui.text_block(info,ticket,14,ui.RUST if shop.late(j) and not j.ready else ui.SUB,ui.normal)
	ui.label(row,status(j),16,ui.GREEN if first or active else ui.SUB,ui.medium)
	if enabled:ui.label(row,"›",22,ui.SUB,ui.medium)
	if first and enabled and not g.d.carried and not shop.tray_count():button.grab_focus()

func shelf():
	g.page("Workshop   ·   %d of %d bays in use"%[g.d.jobs.size(),Route.BAYS],"Device shelf",1,524)
	g.mode="shelf"
	ui.body.add_theme_constant_override("separation",5)
	var held:Dictionary=shop.job(g.d.carried)
	if held:
		var ready:bool=held.repair.tested and not held.ready
		if held.repair.tested:
			var receipt:Dictionary=shop.receipt(held.id)
			var detail:String="At pickup  "+g.cash(Price.collected(receipt))
			if receipt.bonus:
				detail=("Bonus paid  " if receipt.bonus_paid else "Bonus now  +")+g.cash(receipt.bonus)+"    ·    "+detail
			ui.line(detail,16,ui.GREEN,ui.medium)
		var row=ui.row()
		ui.small_button(row,"Store and notify" if ready else "Store in bay %02d"%held.id,store_device,true)
		if held.repair.tested:ui.small_button(row,"Preview Shop Slip",g.navigate(slip.bind(shop.receipt(held.id),false,shelf),"slip"))
		if ready and g.d.jobs.size()>1:ui.line("Switching devices also notifies "+held.name+".",15)
	elif shop.tray_count():
		ui.slim("Store the whole tray    ·    %d"%shop.tray_count(),batch,true)
	if g.d.pickups:
		var claim:Dictionary=g.d.pickups.front()
		var task:String="Bring "+claim.name+"’s device to pickup." if claim.id==g.d.carried and held.ready else "%s is waiting for bay %02d."%[claim.name,claim.id]
		ui.line(task,16,ui.GREEN,ui.medium)
	elif not held:
		ui.line("Choose a device. Loose parts stay with its ticket." if g.d.jobs else "Accept a repair at the drop-off counter.",16)
	for id in range(1,Route.BAYS+1):
		_bay(shop.job(id),id)
	Sheet.back(g)

func batch():
	g.commit(shop.batch(),shelf,"Tray sorted into the matching bays.","tray")

func take(id:int):
	var j:Dictionary=shop.job(id)
	if not j:return
	# The HUD already shows the owner's name, model and ticket. Use the
	# short notice only for an appointment or a missing piece of gear.
	var err:String=shop.take(id)
	var message:=""
	if not err:
		if j.ready or not shop.equipment(id).has(Catalog.TESTER[j.kind]):
			message=g.held_goal(j)[1]
	g.commit(err,g.walk,message,"pickup")

func store_device():
	var j:Dictionary=shop.job(g.d.carried)
	if not j:return
	var notify:bool=j.repair.tested and not j.ready
	var err:String=shop.store_device()
	var message:="Device and loose parts stored."
	if notify:
		message=j.name+(" will come by tomorrow." if j.collect_on>g.d.day else " is coming to pick it up.")
		if j.arrived:message=j.name+" is ready at pickup."
	g.commit(err,g.walk,message,"notify" if notify else "laydown")

func pickup(nearby:=false):
	if g.d.pickups and not nearby and not g.await_counter(g.d.pickups.front().name,true):return
	g.cues.play("pickup_counter")
	if not g.d.pickups:
		g.page("Service counter   ·   Returns","Pickup",-1)
		ui.line("Store a tested repair on the shelf to notify its owner.")
		for j in g.d.jobs:
			if j.ready:Sheet.text_row(ui,g.number(j),status(j))
		if not shop.closed():_arrival_option()
	else:
		var j:Dictionary=shop.job(g.d.pickups.front().id)
		g.page("Pickup   ·   Bay %02d   ·   Ticket #%02d"%[j.id,j.serial],j.name,_side(j.name,-1),487)
		g.mode="pickup"
		g.say(j.name,g.speech_id(j.name,1,j.serial),"out/"+str(j.serial))
		Sheet.dialogue(ui,j.name,g.speech(j.name,1,j.serial))
		Sheet.product(ui,j.kind,Catalog.MODEL[j.kind],Catalog.DEVICE[j.kind])
		ui.rule()
		if not j.ready:
			var needs_test:bool=not j.repair.tested
			var to_bench:bool=needs_test and g.d.carried==j.id
			if needs_test:
				ui.line("This repair was reopened. Retest it and put it on the shelf before handing it back.")
			else:
				ui.line("Retest passed. Choose Store and notify at the shelf, then bring it back here.")
			ui.action("Show me the bench" if to_bench else "Show me the shelf",g.desk.pin.bind("bench" if to_bench else "shelf"))
		elif g.d.carried!=j.id:
			var carrying:Dictionary=shop.job(g.d.carried)
			if carrying:ui.line("You’re holding ticket #%02d."%carrying.serial,16,ui.RUST,ui.medium)
			ui.line("Bring ticket #%02d from bay %02d to this counter."%[j.serial,j.id])
			ui.slim("Show me the shelf",g.desk.pin.bind("shelf"),true)
		else:
			var r:Dictionary=shop.receipt(j.id)
			ui.body.add_theme_constant_override("separation",6)
			Sheet.text_row(ui,r.grade+" repair","%d%%"%r.score,true)
			Sheet.cash(ui,"Service fee",r.fee)
			if r.tip:Sheet.cash(ui,"Tip",r.tip,false,true)
			if r.get("sponsor",0):Sheet.cash(ui,"Local sponsor",r.sponsor,false,true)
			if r.hire:Sheet.cash(ui,"Tester hire",-r.hire)
			if r.materials:Sheet.cash(ui,"Replacement parts",-r.materials)
			if r.repaid:
				var left:=Supply.tab(g.d)-int(r.repaid)
				var paid:String="Paid to Kit" if not left else "To Kit   ·   "+g.cash(left)+" still owed"
				Sheet.cash(ui,paid,-r.repaid)
			if r.bonus_paid:ui.line("Already received "+g.cash(r.bonus)+" when you notified "+j.name+".",16,ui.SUB)
			ui.line("At 60–79%, the fee is halved. Practice is free." if r.score>=60 and r.score<80 else "Returning the device makes the score final.",15)
			var income:=Price.collected(r)
			ui.action("Return device and collect    "+g.cash(income) if income else "Return device    ·    $0 after costs",pay)
	Sheet.back(g)

func pay():
	if g.mode!="pickup":return
	ui.paper.talk_time=0.
	var err:String=shop.pay()
	g.commit(err,func():slip(g.d.last,true,g.walk),"","paid")
	if not err:g.say(g.d.last.name,g.d.last.voice)

func slip(r:Dictionary,paid:bool,return_to:Callable):
	if not r:return
	var heading:String="Shop slip   ·   "+g.number(r)+"   ·   "+("Paid" if paid else "Estimate")
	g.page(heading,Catalog.MODEL[r.kind],_side(r.name,-1) if paid else 0,570)
	g.mode="slip"
	ui.body.add_theme_constant_override("separation",5)
	g.back=return_to
	var receipt=preload("res://ui/payment.gd").new()
	receipt.name="Payment"
	ui.body.add_child(receipt)
	receipt.setup(g,r,paid)
	if paid:
		var level:=Growth.level(g.d)
		var level_up:bool=g.d.skill.xp-r.xp<Growth.LEVELS[level-1]
		var milestones:PackedStringArray=[]
		if level_up:
			var perk:String=Growth.PERKS[level-1]
			if level==2:perk="Restore the garage  ·  "+g.cash(Growth.COST[1]).trim_suffix(".00")
			milestones.append("Level %d  ·  "%level+perk)
		if r.trained:milestones.append("Procedure learned"+("  (%d XP included)"%r.training_xp if r.get("training_xp",0) else ""))
		var club:=Growth.Club.state(g.d)
		if club and r.serial in club.served:
			milestones.append("Fix Club   ·   "+("Session complete" if club.served.size()==2 else "First model returned"))
		if milestones:ui.line("   ·   ".join(milestones),15,ui.GREEN,ui.medium)
		if r.serial==1 and r.has("bonus_mask") and not r.bonus:
			ui.line("Future repairs earn bonuses. Press F4 while walking to see what’s next.",15)
		var card:="Card in your planner" if g.d.skill.visits.get(r.name,0) in [1,2,3] else ""
		Sheet.dialogue(ui,r.name,r.response,card,true)
	else:
		var ticket:Dictionary=shop.serial(r.serial)
		if not r.routed:ui.line("You can still guide the wire into its channel. Reopen, route and retest before pickup.",16)
		elif r.mistakes:ui.line("Service mistakes stay on this ticket. Retesting won’t erase them.",16)
		elif ticket and not ticket.ready:ui.line("Store the device on the shelf to notify "+r.name+".",16)
		else:ui.line("The score becomes final when you hand back the device.",16)
		if ticket and Growth.Club.open(g.d):
			var gap:=Growth.Club.gap(g.d,ticket,r)
			ui.line("Fix Club   ·   "+(gap if gap else "Counts at pickup"),16,ui.SUB if gap else ui.GREEN)
	ui.action("Done" if paid else "Back",g.navigate(return_to))

func _club_order(j:Dictionary,receipt:Dictionary)->String:
	if receipt:
		var gap:=Growth.Club.gap(g.d,j,receipt)
		return gap if gap else "Counts at pickup"
	var club:=Growth.Club.state(g.d)
	if j.kind in club.models:return "Model already logged. Choose a different model."
	var goal:=Growth.Club.focus(club.sessions)
	if goal==3:return "By hand, on time. Log an electrical test at intake and response before and after."
	if goal==4:return "Up to 3 intake tests. Include response and an electrical test. By hand, on time, no mistakes."
	return Growth.Club.TARGET[goal]

func work_order():
	var j:Dictionary=shop.job(g.d.carried)
	var r:Dictionary=j.repair
	var club_open:bool=not g.practice.active and Growth.Club.open(g.d)
	var receipt:Dictionary=shop.receipt(j.id) if r.tested else {}
	g.overlay("order","order")
	ui.page("Practice   ·   Bench notes" if g.practice.active else "Repair ticket   ·   "+g.number(j),Catalog.MODEL[j.kind],1,485)
	ui.body.add_theme_constant_override("separation",4 if club_open else 6)
	ui.line("“"+Dispatch.complaint(j,Route.complaint(j.kind))+"”",17,ui.INK)
	if g.practice.active:
		Sheet.text_row(ui,"Practice","Engineering" if g.d.tech else "Cozy")
		Sheet.text_row(ui,"Leave and review","Esc from the bench")
	else:
		Sheet.cash(ui,"Quoted fee",j.quote)
		if g.d.tech:
			Sheet.text_row(ui,"Notify by","Day %d   ·   5 PM"%j.due, false,shop.late(j))
		else:
			Sheet.text_row(ui,"Pickup",("Today" if j.same else "From tomorrow") if j.day==g.d.day else "When ready")
	if club_open:ui.line("Fix Club   ·   "+_club_order(j,receipt),15,ui.GREEN)
	if not g.practice.active and j.group>1 and j.get("bonus_mask",0)==-1 and not r.casefile.automation and not shop.late(j) and not r.tested:
		var name:String=preload("res://ui/meters/console.gd").RESPONSE[j.kind]
		if r.stage=="diagnose" and not r.casefile.before.get("response",false):
			ui.line("Bonus +$2   ·   Record a fault with "+name+" and pass it after repair. Finish by hand, on time at 95%+.",15,ui.SUB)
		elif r.casefile.before.get("response",false):
			ui.line("Fault recorded   ·   Pass "+name+" after repair for +$2. Finish by hand, on time at 95%+.",15,ui.SUB)
	var key:String=Catalog.TESTER[j.kind]
	var equipment:="Borrowed" if j.loan=="collected" else ("On bench" if g.bench.has_tester() else "Needed")
	if g.bench.tester_ordered:equipment="Collect at drop-off"
	Sheet.text_row(ui,Supply.title(key),equipment)
	ui.rule()
	ui.line("Screw guide    ·    "+Fasteners.bit(r),17,ui.INK,ui.medium)
	for i in 4:
		Sheet.text_row(ui,"%s    %s"%[["TL","TR","BL","BR"][i],Fasteners.describe(r,i)],["In tray","Partway","Seated"][r.turns[i]])
	ui.line("Same thread and length? Either screw fits.",15)
	ui.rule()
	var needed:=Diagnosis.requirements(r)
	var passed:int=needed.filter(func(id):return not r.casefile.after.get(id,true)).size()
	if r.casefile.diagnosed:Sheet.text_row(ui,"Verification","%d of %d"%[passed,needed.size()])
	if r.tested:
		Sheet.text_row(ui,"Provisional  ·  %d%%"%receipt.score,receipt.grade if g.practice.active else g.cash(Price.collected(receipt))+" at pickup",true)
		if not g.practice.active and receipt.bonus:
			Sheet.cash(ui,"Bonus paid" if receipt.bonus_paid else "Bonus on notification",receipt.bonus)
	var row=ui.row()
	ui.small_button(row,"Measurements",g.notes.report)
	if r.casefile.get("spots",{}):ui.small_button(row,"Probe log",g.notes.trace_log)
	ui.small_button(row,"My notes" if not r.casefile.has("ideas") else "Edit notes",g.notebook.open)
	ui.action("Return to bench",g.navigate(g.return_to_bench))
