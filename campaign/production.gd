extends RefCounted
## This screen pauses the shift. A queue choice changes the NEXT package.
## The floor and the controls use the exact same in-flight manifest.
const Firm=preload("res://campaign/firm.gd")
const Line=preload("res://campaign/line.gd")
const Orders=preload("res://campaign/orders.gd")
const Devices=preload("res://specialists/catalog.gd")
const POOLS=["Mixed run","Street repairs","Contraband","Field service","Orbital lab"]

func draw(u,keep:=""):
	u.intro(3)
	var c:Dictionary=u.c
	var n:int=c.machines
	if not n:
		u.title("Store equipment","Automation")
		u.picture("corner",60,226,600,337)
		u.kicker("Small shop    /    First installation",706,225,517)
		u.head(Line.NAMES[1],704,263,511,35)
		u.text(Line.TASK[1],706,339,485,115,19,u.INK)
		u.text("At home, use Garage upgrades to sort tickets, turn screws and train the twin arms.",706,468,490,106,17)
		u.button("Review parcel cart",u.review.bind("machines",1,u.automation),705,585,272,48,true)
		u.button("Garage upgrades",u.g.renovation.work,990,585,226,48)
		u.finish_controls()
		return
	var left:int=Line.LIMIT[n]-c.today
	u.title("Installation %d / 5   ·   %s"%[n,Firm.SITES[Line.SITES[n]]],Line.NAMES[n])
	if n<5:u.button("Upgrade   ·   "+Line.NAMES[n+1],u.review.bind("machines",n+1,u.automation),876,130,341,47)
	else:u.right("All conventional work unlocked",851,133,364,38,17,u.GREEN)
	u.box(60,220,572,333,u.SHELL,14)
	var name:="Ready for mail" if left else "No parcels queued"
	var source:="Production line"
	if c.lot:
		name=Line.label(c.lot)
		source=c.lot.owner if c.lot.owner else Orders.TIERS[c.lot.tier]+"   ·   Mail"
	elif c.pending:
		name=Line.label(c.pending.front())
		source="Next up   ·   "+str(c.pending.front().owner)
	u.kicker(source,85,241,373)
	u.head(name,83,269,513,29)
	if c.lot:
		u.right("%d%%"%floori(c.load*100.),462,238,144,33,18,u.GREEN)
		u.bar(85,333,519,c.load,7)
	else:u.rule(85,336,519)
	var run_state:String=Line.stage(c)
	if c.auto and not c.lot and c.pending:run_state="Drop-off waiting"
	if u.d.phase!="open":run_state="Closed for the night" if u.d.phase=="closed" else "Open the doors to start"
	u.stats(run_state,("%d s left"%ceili((1.-c.load)*Line.duration(c))) if c.lot else "",85,356,519,true)
	u.stats("Mail remaining today",str(left)+" / "+str(Line.LIMIT[n]),85,404,519)
	u.stats("Shipped so far",str(c.cycles),85,441,519)
	u.stats("Total after costs",u.dollars(c.income-c.expenses),85,478,519,true)
	u.button("Pause line" if c.auto else "Run line",_switch.bind(u,"auto",int(not c.auto)),60,565,279,47,true)
	u.button("Shipping log",logbook.bind(u,0),351,565,281,47)
	u.text("The clock pauses here. Work resumes during open shifts." if c.auto else "The line is paused. Choose Run line to restart it.",60,634,573,59,17)
	u.kicker("Reception",674,221,498)
	var detail:="You handle walk-ins. The cart takes mail for models you’ve repaired. Install the counter cobot to share the front desk."
	var front:="Reception locked"
	if n>=2:
		if not c.auto:
			front="Paused   ·   Switch to manual" if c.counter else "Manual   ·   Staff when the line resumes"
			detail="Reception pauses with the line. Choose Run line to resume staff pickups and drop-offs. Your accepted tickets stay yours." if c.counter else "You handle arrivals. To get help, enable reception and start the line. Staff will take eligible drop-offs."
		elif not c.counter:
			front="Manual   ·   Let staff take arrivals"
			detail="You handle new drop-offs and pickups. The crew keeps processing mail and tickets they already accepted."
			if n==2:detail="You handle arrivals. Staff can take a visit if you’ve repaired each fault by hand at 95% or better."
		else:
			front="Staffed   ·   Switch to manual"
			detail="Staff take new drop-offs and return their repairs. You keep your tickets. Crew jobs count toward Planning Ahead. Personal repair goals require your own work."
			if n==2:detail="Staff take visits you’ve trained for. Each fault needs a hand repair at 95% or better. Other visits stay with you."
	u.text(detail,675,258,535,92,18,u.INK)
	var counter:Button=u.button(front,_switch.bind(u,"counter",int(not c.counter)),675,348,539,44,false,n>=2)
	u.rule(675,421,538)
	u.kicker("Next mail run",675,440,489)
	var route_note:="Changes start with the next parcel. Alien repairs stay with you."
	if Line.max_tier(c)==0:route_note="Install the transfer line at Tramworks to take specialist mail."
	elif left==0:route_note="Today’s mail has shipped. Choose tomorrow’s route."
	u.text(route_note,675,474,535,58,17)
	var pool:int=c.pool+1
	var focus:Button=counter if keep=="counter" else null
	if Line.max_tier(c)>0:
		var prev:Button=u.button("Previous",_pool.bind(u,-1),675,531,117,44)
		u.words(POOLS[pool],793,531,303,44,18,u.GREEN,u.ui.medium,HORIZONTAL_ALIGNMENT_CENTER)
		var next:Button=u.button("Next",_pool.bind(u,1),1097,531,117,44)
		if keep=="previous":focus=prev
		if keep=="next":focus=next
	else:u.words("Street repairs only at Pine & Third.",675,528,540,49,18,u.GREEN)
	var net:=Line.margin(u.d)
	var range_text:String=u.dollars(net.x)
	if net.x!=net.y:range_text+=" – "+u.dollars(net.y)
	u.stats("Net per parcel",range_text,675,599,539,true)
	if Firm.Survey.paid(c):
		var p:=Firm.Survey.progress(u.d)
		if not p.manual and p.sent<p.qty:
			u.words("School   ·   %s    %d / %d shipped"%[Orders.TIERS[p.tier],p.sent,p.qty],676,643,548,34,17,u.GREEN if c.pool==p.tier else u.GOLD)
	u.finish_controls(focus)

func _switch(u,key:String,n:int,keep:=""):
	var why:=Line.switch(u.d,key,n)
	if u.reject(why):return
	u.g.persist()
	u.g.sync_world()
	draw(u,keep if keep else key)

func _pool(u,by:int):
	var pool:=posmod(int(u.c.pool)+1+by,Line.max_tier(u.c)+2)-1
	_switch(u,"pool",pool,"previous" if by<0 else "next")

func logbook(u,page:int):
	u.intro(3,u.automation)
	var c:Dictionary=u.c
	u.title("Most recent repairs" if page else "Most recent returns","Shipping log" if page==0 else "Specialist fees")
	u.button("Production",logbook.bind(u,0),817,133,188,45,page==0)
	u.button("My repairs",logbook.bind(u,1),1018,133,198,45,page==1)
	var entries:Array=c.records if page==0 else c.slips
	for tuple in [["Day",60,82],["Device",146,337],["Origin",490,280],["Fee",794,116],["Costs" if not page else "Change",937,137],["Net",1105,109]]:
		u.kicker(tuple[0],tuple[1],221,tuple[2])
	u.rule(60,254,1155)
	if not entries:
		u.text("Your first receipt will appear here.",60,282,972,58,19)
	for i in entries.size():
		var r:Dictionary=entries[i]
		var y:=261.+i*31.
		var id:String=Line.label(r) if not page else Devices.label(r.id)
		var source:String=Orders.TIERS[r.tier]
		var fee:int=r.fee if not page else r.quote
		var expense:int=r.cost if not page else fee-r.earned
		if not page and r.owner:source=r.owner
		if page and r.id==Orders.LAST:source="Deep Sky Lab grant"
		u.words(str(r.sent),60,y,72,30,16,u.FADE)
		u.words(id,146,y,339,30,17)
		u.words(source,490,y,289,30,16,u.FADE)
		u.right(u.dollars(fee),749,y,108,30,16)
		u.right(u.dollars(-expense),893,y,144,30,16,u.FADE)
		u.right(u.dollars(fee-expense),1078,y,135,30,17,u.GREEN)
	u.rule(60,639,1158)
	u.text("Costs cover materials, handling and delivery." if not page else "Fee changes reflect your diagnosis and adjustments.",60,662,881,46,17)
	u.finish_controls()
