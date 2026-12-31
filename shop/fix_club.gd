extends RefCounted
## Pay for equipment the neighborhood can borrow. Progress comes from real
## pickups. An unfinished pair carries into the next week without a penalty.
const Route=preload("res://shop/route.gd")
const Supply=preload("res://shop/supply.gd")
const Catalog=preload("res://shop/catalog.gd")
const PRICE=[0,24500,45500,68500,96000]
const REFILL=21500
const NAMES=["","Shared hand tools","Precision sets","Meter station","Take-home kits"]
const FOCUS=["","The basics","First-time fixes","Compare the readings","Narrow it down"]
const INTRO=[
	"",
	"Kit has room for a pegboard of loaner tools. Give neighbors a place to start with a driver and a pick.",
	"Stock the next bay with fine tweezers and precision bits so the small jobs can come home too.",
	"Put meters and test leads within reach. Show the block how to back up a hunch with a reading.",
	"Two portable tool cases let neighbors help each other away from the bench."
]
const TARGET=[
	"",
	"Repair by hand and notify on time.",
	"Repair by hand, on time, with no service mistakes.",
	"Work by hand and on time. Record device response before and after. Include an electrical test at intake.",
	"Use up to three intake tests. Include device response and an electrical test. Retest by hand with no mistakes, on time."
]

static func state(d:Dictionary)->Dictionary:
	return d.get("skill",{}).get("club",{})

static func open(d:Dictionary)->bool:
	var club:=state(d)
	return not club.is_empty() and club.served.size()<2

static func expense(sessions:int)->int:
	var cents:=0
	for i in range(1,mini(4,sessions)+1):cents+=PRICE[i]
	return cents+maxi(0,sessions-4)*REFILL

static func focus(session:int)->int:
	return (session-1)%4+1

static func fee(session:int)->int:
	return PRICE[session] if session in range(1,5) else REFILL

static func title(session:int)->String:
	return NAMES[session] if session in range(1,5) else "Open workshop"

static func reserve(d:Dictionary)->int:
	# Even on a paid Sunday, reserve next Sunday's bill. Avoid spending
	# money advanced for parts, including an outstanding emergency tab.
	return Route.BILL+Supply.tab(d)

static func reason(d:Dictionary,session:int)->String:
	if d.phase=="ended":return "This lease has ended."
	if d.home.tier<3:return "Install the twin arms to host the club."
	var club:=state(d)
	if session!=club.get("sessions",0)+1:return "The club has already moved on."
	if open(d):return "Finish the current pair first."
	# The twin arms are the last renovation. Once a club exists, a change
	# in this week's renovation balance means this week's fee was paid.
	if Route.week(d.day)<=club.get("week",1) or (club and d.books.renovation!=d.week_start.renovation):
		return "Opens on Monday after the first rent payment." if not club else "A new session opens on Monday."
	if d.paid_through<Route.WEEK:return "Pay Rosa for the first week."
	var missing:=fee(session)+reserve(d)-int(d.cents)
	if missing>0:return "Save another "+Route.cash(missing)+" beyond the reserve."
	return ""

static func fund(d:Dictionary,session:int)->String:
	var problem:=reason(d,session)
	if problem:return problem
	var cost:=fee(session)
	d.cents-=cost
	d.books.renovation+=cost
	d.skill.club={"stage":mini(session,4),"sessions":session,"week":Route.week(d.day),"served":[],"models":[]}
	return ""

static func gap(d:Dictionary,j:Dictionary,slip:Dictionary)->String:
	if not open(d):return ""
	var club:=state(d)
	if j.serial in club.served:return "Already counted"
	if j.kind in club.models:return "Choose a different model"
	if slip.late:return "Needs an on-time repair"
	var c:Dictionary=j.repair.casefile
	if c.automation:return "Use hand service instead of the robot"
	var goal:=focus(club.sessions)
	if goal in [2,4] and c.mistakes:return "Needs a mistake-free repair"
	if goal>=3:
		if goal==4 and c.before.size()>3:return "Use up to three intake tests"
		var details:Dictionary=c.get("trials",{})
		if not details.has("before") or not details.has("after"):return "Log device response before and after"
		if not (c.before.has("supply") or c.before.has("path") or c.before.has("load")):return "Include an electrical intake test"
	return ""

static func collect(d:Dictionary,j:Dictionary,slip:Dictionary):
	if not open(d) or not j.repair.tested or gap(d,j,slip):return
	var club:=state(d)
	club.served.append(j.serial)
	club.models.append(j.kind)

static func valid(d:Dictionary,base_cost:int)->bool:
	if "club" not in d.skill:return d.books.renovation==base_cost
	var c:Variant=d.skill.club
	if not c is Dictionary or c.size()!=5:return false
	for key in ["sessions","week","stage"]:
		if not c.get(key) is int or c[key]<=0:return false
	for key in ["served","models"]:
		if not c.get(key) is Array or c[key].size()>2:return false
	if c.sessions>=c.week or c.week>Route.week(d.day) or d.home.tier!=3:return false
	if mini(c.sessions,4)!=c.stage or c.served.size()!=c.models.size():return false
	if 2*(c.sessions-1)+c.served.size()>d.books.paid:return false
	if d.books.renovation!=base_cost+expense(c.sessions):return false
	# A first sponsorship may share a week with the workshop upgrades.
	# Later weeks must start with all previous sponsorships accounted for.
	var opening:int=d.week_start.renovation
	if c.week<Route.week(d.day):
		if opening!=d.books.renovation:return false
	elif c.sessions==1:
		if opening>base_cost:return false
	elif opening!=base_cost+expense(c.sessions-1):return false
	for i in c.served.size():
		var serial:Variant=c.served[i]
		var kind:Variant=c.models[i]
		if not serial is int or serial<1 or serial>=d.serial or c.served.count(serial)!=1:return false
		if not kind is String or not Catalog.MODEL.has(kind) or c.models.count(kind)!=1:return false
		if not d.counts.has(kind) or d.counts[kind]<1:return false
		if d.last.get("serial")==serial and d.last.get("kind")!=kind:return false
		for j in d.jobs:
			if j.serial==serial:return false
	return true
