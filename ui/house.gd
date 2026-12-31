extends RefCounted
## The wall switch advances the calendar. Staying late leaves the job,
## inventory and cash in the same run until the player starts tomorrow.
const Route=preload("res://shop/route.gd")
const Supply=preload("res://shop/supply.gd")
const Sheet=preload("res://ui/counter4.gd")
var g
var ui
var shop
var phrases:=[
	"Coffee for me. The sunny cushion for you.",
	"I can hear Kit’s van already. Let’s see what came in.",
	"Half a week down. Think they’ll bring us anything strange today?",
	"Everyone on this street seems to know your name now, Bean.",
	"One more day before Rosa stops by. Better check the till.",
	"Rent day. Let’s make this work, buddy."
]

func attach(game):
	g=game
	ui=g.ui
	shop=g.shop

func morning_line() -> String:
	if shop.rent_due():return phrases.back()
	if Supply.manifest(g.d):return phrases[1]
	if g.d.day%Route.WEEK==1:return "Another week with our own front door. We did it, Bean."
	return phrases[(g.d.day-2)%Route.WEEK]

func door():
	if g.d.phase=="morning":
		var error:String=shop.open()
		ui.pinned=""
		if not error:g.garage.watch_shutter()
		# The walking HUD already shows the next stop with directions on.
		var welcome:="" if g.coach else "Open for repairs. First stop, the drop-off counter."
		g.commit(error,g.walk,welcome,"door_open")
		if shop.rent_due():ui.paper.speak("Rosa",g.speech("Rosa",1))
		return
	if g.d.phase=="closed":summary();return
	g.cues.play("wall_click")
	var left:int=g.d.visits.size()-g.d.queue.size()
	var crowd:int=g.d.queue.size()
	var active:Dictionary=shop.job(g.d.carried)
	var waiting:bool=crowd or left or is_finite(shop.next_eta())
	var tested:bool=active and active.repair.tested and not active.ready
	var heading:="Close for the day?"
	if waiting:heading="Still open"
	elif shop.rent_due():heading="Rosa is here"
	elif tested:heading="One last step"
	g.page((preload("res://campaign/firm.gd").SITES[g.garage.site] if g.garage.site else "Garage")+"   ·   "+Route.weekday(g.d.day),heading,1,486)
	g.mode="door"
	if waiting:
		ui.line("Meet the remaining neighbors before you lower the door.")
		if crowd:Sheet.text_row(ui,"At drop-off",str(crowd))
		if left:Sheet.text_row(ui,"Drop-offs on the way",str(left))
		if g.d.pickups:Sheet.text_row(ui,"At pickup",str(g.d.pickups.size()))
		if crowd:ui.action("Show me drop-off",g.desk.pin.bind("intake"))
		if is_finite(shop.next_eta()):g.counter._arrival_option()
	elif shop.rent_due():
		ui.line("Settle the house bill at the parcel table before closing.")
		Sheet.cash(ui,"Due today",Route.BILL,true)
		if shop.rent_remaining():Sheet.text_row(ui,"Still needed",g.cash(shop.rent_remaining()),false,true)
		var parcel:bool=not Supply.manifest(g.d).is_empty()
		if parcel:ui.line("Collect Kit’s delivery first.",16)
		ui.action("Show me the parcel table",g.desk.pin.bind("delivery" if parcel else "rent"))
	elif tested:
		ui.line("Store the tested device on the shelf to notify "+active.name+".")
		ui.action("Find the shelf",g.desk.pin.bind("shelf"))
	else:
		var report:Dictionary=shop.daily()
		Sheet.text_row(ui,"Paid repairs",str(report.paid))
		Sheet.text_row(ui,"Devices staying overnight",str(g.d.jobs.size()))
		Sheet.cash(ui,"Net today",report.net,true,true)
		ui.rule()
		if g.d.pickups:
			ui.line("Someone is waiting at pickup. If you close now, their payment waits until tomorrow.",16,ui.RUST)
			ui.action("Show me pickup",g.desk.pin.bind("pickup"))
			ui.slim("Reschedule pickups and close",close.bind(true))
		else:
			ui.line("You can still finish repairs and order supplies after closing.")
			ui.action("Close the store" if g.garage.site else "Lower the garage door",close.bind(false))
	Sheet.back(g)

func close(later:bool):
	var error:String=shop.close_day(later)
	if error:
		g.cues.play("error")
		ui.toast(error,false)
		return
	g.mode="closing"
	g.back=Callable()
	g.sync_world()
	g.garage.watch_shutter()
	g.garage.set_active(true)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui.clear()
	g.cues.play("door_close")
	g.beat_left=.15 if g.reduced else 1.85
	g.persist()

func lines(report:Dictionary)->Array:
	# Service already includes shelf bonuses, including those on tickets
	# with a pickup on another day. Keep the two cash events distinct.
	var bonus:int=report.get("bonus",0)
	var entries:=[
		["Repair fees   ×   %d"%report.paid,report.service-bonus],
		["Bonuses on notification",bonus],
		["Tips",report.tips],
		["Design fees",report.design],
		["Neighborhood sponsorships",report.get("sponsor",0)],
		["Specialist fees",report.get("special",0)],
		["Production fees",report.get("volume",0)],
		["Crew costs and materials",-report.get("inputs",0)],
		["Business investments",-report.get("capital",0)],
		["Renovation",-report.renovation],
		["Replacement parts",-report.bench],
		["Tester hire",-report.hire],
		["Kit’s supplies",-report.stock],
		["Tools and testers",-report.gear],
		["Rush delivery",-report.rush],
		["Parts added to Kit’s tab",report.credit],
		["Repaid to Kit",-report.repaid],
		["Rent and power",-report.bills]
	]
	return entries.filter(func(entry):return entry[1]!=0)

func _evening(title:String):
	g.page("%s   ·   Day %d   ·   Week %d"%[Route.weekday(g.d.day),g.d.day,Route.week(g.d.day)],title,1,491)
	ui.backdrop("dusk",1)
	ui.body.add_theme_constant_override("separation",6)
	g.mode="summary"

func week_profit(report:Dictionary)->int:
	# Same rule as Designs.earned_week. Count supplies once, when ordered.
	return report.net-report.credit+report.repaid

func summary():
	_evening("Lights out")
	var report:Dictionary=shop.daily()
	var entries:=lines(report)
	Sheet.cash(ui,"Opening cash",report.start)
	ui.rule()
	if entries.size()<=6:
		for entry in entries:Sheet.cash(ui,entry[0],entry[1],false,true)
	else:
		var spent:=0
		var income:=0
		for entry in entries:
			if entry[1]<0:spent+=entry[1]
			else:income+=entry[1]
		Sheet.cash(ui,"Cash in",income,false,true)
		Sheet.cash(ui,"Total spent",spent)
	if not entries:ui.line("No money changed hands today.",16)
	ui.rule()
	Sheet.cash(ui,"Closing cash",report.balance,true)
	if g.d.paid_through==g.d.day:
		var week:Dictionary=shop.weekly()
		var jobs:="1 return" if week.paid==1 else "%d returns"%week.paid
		if week.get("special",0) or week.get("volume",0):
			jobs="1 local pickup" if week.paid==1 else "%d local pickups"%week.paid
		var profit:=week_profit(week)
		var result:="Weekly profit" if profit>0 else ("Weekly loss" if profit<0 else "Break-even week")
		Sheet.cash(ui,result+"   ·   "+jobs,profit,false,true)
		ui.line("Rent paid. You and Bean have another week here.",16,ui.GREEN,ui.medium)
	else:
		var remaining:int=shop.rent_remaining()
		Sheet.text_row(ui,"Sunday bill  ·  "+g.cash(Route.BILL),g.cash(remaining)+" to go" if remaining else "Covered",false,remaining>0)
	if Supply.manifest(g.d,false):ui.line("Kit has a delivery for you tomorrow morning.",16,ui.SUB)
	if g.d.jobs:Sheet.text_row(ui,"Devices staying overnight",str(g.d.jobs.size())+" / "+str(Route.BAYS))
	var start:Button=ui.action("Start "+Route.weekday(g.d.day+1),advance)
	var options=ui.row()
	ui.small_button(options,"Keep working after hours",g.navigate(g.walk))
	var books:Button=ui.small_button(options,"Cash breakdown",breakdown)
	Sheet.quiet(ui,books)
	start.grab_focus()

func breakdown(week:=false):
	_evening("Cash breakdown")
	g.back=summary
	ui.body.add_theme_constant_override("separation",4)
	var report:Dictionary=shop.weekly() if week else shop.daily()
	var tabs=ui.row()
	Sheet.tab(ui,tabs,"Today",breakdown,not week)
	Sheet.tab(ui,tabs,"This week",breakdown.bind(true),week)
	Sheet.cash(ui,"Opening cash",report.start)
	for entry in lines(report):Sheet.cash(ui,entry[0],entry[1],false,true)
	ui.rule()
	Sheet.cash(ui,"Net change",report.net,false,true)
	Sheet.cash(ui,"Closing cash",report.balance,true)
	if week and report.bills and (report.credit or report.repaid):
		Sheet.cash(ui,"Profit excluding Kit’s tab",week_profit(report),false,true)
	Sheet.back(g,"Back")

func advance():
	var err:String=shop.next_day()
	if err:ui.toast(err,false);return
	g.cues.play("sleep")
	g.persist()
	g.morning()

func sofa():
	var homecoming:bool=g.d.has("career") and g.d.career.done.has("beacon") and not g.d.career.homecoming
	if g.d.phase=="closed" and not homecoming:summary();return
	g.page("Home   ·   "+Route.weekday(g.d.day),"Bean’s spot",1,455)
	ui.line("One ear goes up. Bean hasn’t worked a single day here and somehow still needs a break.",17,ui.INK)
	ui.rule()
	if g.d.paid_through>=g.d.day:Sheet.text_row(ui,"Sunday bill","Paid")
	else:Sheet.cash(ui,"Sunday bill",Route.BILL)
	Sheet.cash(ui,"In the till",g.d.cents)
	ui.line("Start the day at the switch beside the couch." if shop.closed() else "Use the switch by the couch to close up.",16)
	if homecoming:ui.action("Sit with Bean",g.career.homecoming)
	if g.Firm.biscuit(g.d):ui.action("Give Bean a biscuit",treat,not homecoming,not g.d.carried)
	ui.action("Give Bean a scratch",scratch,not homecoming and not g.Firm.biscuit(g.d),not g.d.carried)
	ui.slim("Show me the garage switch",g.desk.pin.bind("door"))
	Sheet.back(g)

func treat():
	var reason:String=g.Firm.offer_biscuit(g.d)
	if reason:ui.toast(reason,false);return
	g.cues.play("bean")
	g.milestone("dog")
	g.persist()
	g.walk()
	g.garage.lounge.pet()
	g.garage.living.activity.start("treat")
	ui.toast(["Bean checks your other pocket.","Two crumbs. One very happy dog.","Bean gives the jar a five-star review."][g.d.day%3])

func scratch():
	g.cues.play("bean")
	g.garage.pet_bean()
	g.milestone("dog")
	g.walk()
	ui.toast("Bean leans in for another scratch.")

func rent():
	if not shop.rent_due():ui.toast("Rent’s already taken care of.");return
	g.cues.play("accounts")
	g.page("Sunday bill   ·   Week %d"%Route.week(g.d.day),"Rosa",g.counter._side("Rosa",1),473)
	g.mode="rent"
	var shortage:int=shop.rent_remaining()
	var slot:=1 if shortage else 0
	g.say("Rosa",g.speech_id("Rosa",slot),"rent/"+str(slot))
	Sheet.dialogue(ui,"Rosa",g.speech("Rosa",slot),"You have until closing." if shortage else "")
	ui.rule()
	Sheet.cash(ui,"House and garage",Route.RENT)
	Sheet.cash(ui,"Power",Route.POWER)
	Sheet.cash(ui,"Due today",Route.BILL,true)
	ui.rule()
	Sheet.cash(ui,"In the till",g.d.cents)
	if shortage:
		Sheet.text_row(ui,"Still needed",g.cash(shortage),true,true)
		if g.d.pickups:ui.line(g.d.pickups.front().name+" is already waiting for pickup.",16)
		elif g.d.visits or g.d.jobs:ui.line("Finish a repair today for same-day pickup.",16)
		elif g.d.get("career",{}).get("active",{}):ui.line("Finish your specialist case to collect its fee. Press F4 while walking.",16)
		elif g.d.phase=="open" and g.d.get("career",{}).get("optics",0) and not g.Firm.Orders.intake_closed(g.d):ui.line("You can take a specialist case today. Press F4 while walking.",16)
		elif g.d.phase=="open" and g.d.get("career",{}).get("machines",0) and (g.d.career.lot or g.Firm.Line.available(g.d)):ui.line("The crew can still ship repairs. Check Automation in F4.",16)
		else:ui.line("No more repairs are booked today.",16)
		ui.action("Keep working",g.navigate(g.walk))
		if shop.ending_error().is_empty() and not g.d.pickups:
			var discuss:Button=ui.slim("Discuss ending the lease",leaving)
			Sheet.quiet(ui,discuss)
	else:
		Sheet.cash(ui,"Cash after payment",g.d.cents-Route.BILL)
		ui.action("Pay Rosa    ·    "+g.cash(Route.BILL),pay_rent)
		Sheet.back(g)

func pay_rent():
	if g.mode!="rent":return
	var err:String=shop.pay_rent()
	if err:ui.toast(err,false);return
	var side:int=g.counter._side("Rosa",1)
	g.sync_world()
	g.cues.play("rent")
	g.persist()
	g.page("Rent receipt   ·   Week %d"%Route.week(g.d.day),"Another week at home",side,500)
	g.mode="rent_paid"
	g.say("Rosa",g.speech_id("Rosa",2))
	Sheet.dialogue(ui,"Rosa",g.speech("Rosa",2))
	ui.rule()
	Sheet.cash(ui,"House and power paid",Route.BILL)
	Sheet.cash(ui,"Cash left",g.d.cents,true)
	if g.d.paid_through<=21:ui.line("There’s a card from Rosa under the picture by the couch.",16)
	ui.action("Thanks, Rosa",g.navigate(g.walk))

func leaving():
	g.page("End the run","Hand back your keys?",0,497)
	g.back=rent
	ui.line("You’re "+g.cash(shop.rent_remaining())+" short. Handing back the keys ends this run permanently.",18,ui.INK)
	ui.action("Stay and keep working",g.navigate(g.walk))
	var stop:Button=ui.slim("Hand back the keys and end this run",surrender)
	stop.add_theme_color_override("font_color",ui.RUST)

func surrender():
	g.commit(shop.surrender(),game_over,"","shortfall")

func game_over():
	g.page("Lease ended   ·   Week %d"%Route.week(g.d.day),"A new start",0,495)
	ui.backdrop("dusk")
	g.mode="ended"
	g.back=Callable()
	ui.line("You turned in the garage keys. You and Bean are staying with family for a little while.")
	Sheet.text_row(ui,"Paid repairs",str(g.d.books.paid))
	Sheet.text_row(ui,"Shortfall",g.cash(shop.rent_remaining()),true,true)
	ui.line("A new run starts with "+g.cash(Route.OPENING)+", the input dock and your hand tools.")
	ui.action("Start a new Cozy run",g.start.bind(false))
	ui.slim("Start a new Engineering run",g.start.bind(true))
	Sheet.back(g,"Quit",g.quit_game)
