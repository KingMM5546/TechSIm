extends RefCounted
## The contract desk offers information known to the sender. Hidden causes
## and the player's live instrument state never select the preview picture.
const Firm=preload("res://campaign/firm.gd")
const Orders=preload("res://campaign/orders.gd")
const Lab=preload("res://specialists/catalog.gd")
const Crew=preload("res://campaign/line.gd")
const NAMES=["","Contraband","Field service","Orbital lab","First contact"]
const ORIGINS=["","Port recovery","Survey corps","Flight lab","Deep sky lab"]
const INTRO=[
	"",
	"Confiscated electronics released for repair and return to their owners.",
	"Retired military-grade field equipment for a civilian weather survey.",
	"Space program hardware sent down for flight qualification.",
	"Artifacts from the crater. No two recoveries give exactly the same readings."]
const CONTACT=Orders.LAST

func _plate(u,id:String,x:float,y:float,w:float,h:float):
	# The contract portrait is a clean shot of the same interactive rig.
	u.picture("instruments/"+id,x,y,w,h)

func draw(u,n:int):
	u.intro(2)
	var c:Dictionary=u.c
	var d:Dictionary=u.d
	u.title("Specialist bench","Contracts")
	var active:String=c.active.ticket.id if c.active else ""
	var resume:Button
	if active:
		resume=u.button("Resume   ·   "+Lab.label(active),u.case_file.bind(active),842,132,378,49,true)
	elif c.optics<4:
		var next:int=c.optics+1
		u.button(Firm.OPTICS[next]+"    "+u.dollars(Firm.GEAR_PRICE[next]),u.review.bind("optics",next,u.contracts),834,132,386,49)
	elif Orders.ready(c) and not c.done.has(CONTACT):
		resume=u.button("Open unmarked parcel",u.case_file.bind(CONTACT),842,132,378,49,true)
	else:
		u.right("All instruments installed",860,134,360,44,18,u.GREEN)
	for i in range(1,5):
		var detail:="  ·  "+str(Orders.breadth(c,i))+" / 3" if c.optics>=i else ""
		u.button(NAMES[i]+detail,u.show_group.bind(i),60.+(i-1)*293.,199.,281.,42.,n==i,true,16)
	if n>c.optics:
		var actual:int=c.optics+1
		var title:String=Firm.OPTICS[n]
		u.picture(Firm.PLATES[n] if n<4 else "works",60,270,604,340)
		u.kicker(ORIGINS[n]+"    /    Equipment needed",709,280,507,u.GOLD)
		u.head(title,707,312,500,33)
		u.text(INTRO[n],710,382,482,91,18,u.INK)
		u.text("Next instrument   ·   "+Firm.OPTICS[actual]+"\n"+u.dollars(Firm.GEAR_PRICE[actual])+" plus your house reserve.",710,477,490,74,17)
		var buy:Button=u.button("Review equipment",u.review.bind("optics",actual,u.contracts),710,562,271,48,true)
		u.button("Locations",u.locations,993,562,221,48)
		u.finish_controls(resume if resume else buy)
		return
	var models:=Lab.models(n)
	var first:Button
	for i in 3:
		var x:=60.+393.*i
		var id:String=models[i]
		var offer:Dictionary=c.active.ticket if active==id else Orders.offer(d,id)
		var completed:int=c.done.get(id,0)
		var work_name:=Lab.label(id)
		u.box(x,255,374,335,u.SHELL,13)
		_plate(u,id,x,255,374,193)
		u.head(work_name,x+16,446,342,24)
		u.text(Lab.description(id,offer.roll),x+17,488,340,66,17,u.INK)
		var state:="On the bench" if id==active else ("Restored × %d"%completed if completed else "New model")
		u.words(state,x+18,552,178,34,16,u.GREEN if active==id or completed else u.GOLD)
		u.right(u.dollars(offer.quote),x+192,552,162,34,18,u.INK)
		var b:Button=u.button("Resume" if active==id else "Review case",u.case_file.bind(id),x,600,374,46,active==id)
		b.accessibility_name=work_name+"   "+b.text
		if not first and not completed:first=b
	u.text(INTRO[n],61,661,817,50,16)
	var intake:="One case on the bench at a time"
	if d.tech and d.phase=="open":
		intake="Intake reopens tomorrow" if Orders.intake_closed(d) else "New cases until 5 PM"
		intake=u.g.shop.clock_text()+"   ·   "+intake
	u.right(intake,850,656,369,35,16,u.FADE)
	u.finish_controls(resume if resume else first)

func case_page(u,id:String):
	u.intro(2,u.contracts)
	var d:Dictionary=u.d
	var c:Dictionary=u.c
	var current:bool=not c.active.is_empty() and c.active.ticket.id==id
	var o:Dictionary=c.active.ticket if current else Orders.offer(d,id)
	if not o:
		u.contracts()
		return
	var station:=2 if o.tier>=3 else 1
	var at_store:bool=c.site>=station
	var visit:=station if not at_store else int(c.site)
	var quote:="Research grant" if id==CONTACT else "Standard fee"
	u.title(Orders.sender(o),Lab.label(id))
	_plate(u,id,60,218,575,325)
	u.kicker("Note inside the case" if id==CONTACT else "Customer report",682,213,507)
	u.text("“"+Lab.description(id,o.roll)+"”",682,249,524,101,21,u.INK)
	u.kicker(Firm.OPTICS[o.tier],682,349,520)
	u.text(Lab.forecast(id,o.roll),682,386,525,91,18)
	u.stats(quote,u.dollars(o.quote),682,479,532)
	var slips:=Orders.corrections(c,o)
	var rate:=("With %d correction"%slips+("s" if slips>1 else "")) if slips else "First try, no slips"
	u.stats(rate,u.dollars(Orders.payment(o.quote,slips,d.tech)),682,514,532,not slips,slips>0)
	var detail:="Corrections stay on this case if you return it. More mistakes may reduce the fee again." if slips else "A wrong diagnosis or a failed adjustment reduces the fee. The customer pays after verification."
	if id==CONTACT:
		detail="The Deep Sky Lab funds verified readings. Corrections lower the grant and stay on file if you repack the beacon."
	u.text(detail,60,569,546,82,17)
	var action:Button
	var message:=""
	if current and Lab.solved(c.active.state):
		action=u.button("File readings and claim grant" if id==CONTACT else "Return verified instrument",u.settle,681,604,530,51,true)
	elif c.active and not current:
		var a:String=c.active.ticket.id
		action=u.button("Review "+Lab.label(a),u.case_file.bind(a),681,604,530,51,true)
		message="One instrument is already on the bench."
	elif d.carried:
		action=u.button("Find the shelf",u.g.desk.pin.bind("shelf"),681,604,530,51,true)
		message="Put down the device you’re carrying first."
	elif not current and Orders.intake_closed(d):
		message="Intake closed at 5 PM. New cases arrive tomorrow."
		action=u.button("Find the closing switch",u.g.desk.pin.bind("door"),681,604,530,51,true)
	elif not at_store:
		action=u.button("Travel to "+Firm.SITES[visit],u.travel.bind(visit,"specialist"),681,604,530,51,true)
		message="Use the specialist bench in your store."
	elif not current and d.phase!="open":
		message="New deliveries need an open store."
		action=u.button("Go to the switch",u.g.desk.pin.bind("door"),681,604,530,51,true)
	elif current:
		action=u.button("Resume repair",u.run_case,681,604,303,51,true)
		u.button("Repack beacon" if id==CONTACT else "Return unfinished",_confirm.bind(u,id,o.roll),994,604,217,51)
		message=Lab.progress(c.active.state)
	else:
		action=u.button("Unpack beacon" if id==CONTACT else "Receive instrument",u.new_case.bind(id,o.roll),681,604,530,51,true)
	if message:u.words(message,682,556,533,34,17,u.GOLD)
	u.finish_controls(action)

func _confirm(u,id:String,roll:int):
	var prev:Callable=u.case_file.bind(id)
	u.intro(2,prev)
	_plate(u,id,61,170,569,320)
	u.kicker("Repack beacon" if id==CONTACT else "Return unfinished",674,198,536,u.GOLD)
	u.head(Lab.label(id),673,246,526,32)
	var detail:="You won’t be paid. Your physical work will be lost, and any corrections stay on this case. For a break, leave it on your bench."
	if id==CONTACT:
		detail="Repacking clears your work. Corrections still count against the grant. To save your progress, leave the beacon on your bench."
	if Orders.intake_closed(u.d):
		detail="Intake is closed. You can finish this case now or keep it for tomorrow. Giving it up erases the repair without payment."
		if id==CONTACT:
			detail="Repacking clears your work. Corrections stay on file and intake is closed until tomorrow. Keep the beacon to continue now."
	u.text(detail,675,332,499,187,20,u.INK)
	u.button("Keep the case",prev,676,530,252,50,true)
	u.button("Repack and reset" if id==CONTACT else "Return without payment",u.cancel_case.bind(id,roll),938,530,278,50)
	u.finish_controls()

func receipt(u,slip:Dictionary):
	var chosen:Callable=u.contracts
	var word:="More work"
	if slip.id==CONTACT:
		chosen=u.story.bind("signal",u.overview)
		word="Listen"
	elif Firm.next(u.d)[0]!="work":
		chosen=u.overview
		word="See what’s next"
	u.intro(2,chosen)
	var grant:bool=slip.id==CONTACT
	var status:="Signal verified" if grant else "Verified and returned"
	u.title(status+"    /    "+ORIGINS[slip.tier],Lab.label(slip.id))
	_plate(u,slip.id,60,221,563,318)
	u.kicker("Service receipt",676,219,526)
	u.stats("Research grant" if slip.id==CONTACT else "Standard fee",u.dollars(slip.quote),676,266,539)
	var bonus:int=slip.earned-slip.quote
	var adjustment:="Precision bonus" if not slip.slips else ("No bonus   ·   1 correction" if slip.slips==1 else "Rework   ×   "+str(slip.slips))
	u.stats(adjustment,("+" if bonus>0 else "")+u.dollars(bonus),676,305,539)
	u.rule(676,352,540)
	u.stats("Collected",u.dollars(slip.earned),676,373,539,true)
	u.stats("In the till",u.dollars(u.d.cents),676,414,539)
	# Each sender has three regular models. The unmarked parcel is unique.
	var n:int=u.c.done.size() if grant else Orders.breadth(u.c,slip.tier)
	var total:=Lab.Kit.DATA.size() if grant else Lab.models(slip.tier).size()
	u.kicker("Specialist collection" if grant else "Models restored",676,489,490)
	u.right("%d / %d"%[n,total],1087,488,128,28)
	u.bar(676,534,540,float(n)/total)
	var note:="The calibration record and the last test are going back with the instrument."
	if grant:
		note="The lab paid for the readings. There’s no return address on the beacon, so I’m taking it home."
	u.text(note,60,568,543,101,18)
	u.button(word,chosen,676,591,302,51,true)
	u.button("Back to shop",u.g.walk,989,591,228,51)
	u.finish_controls()
