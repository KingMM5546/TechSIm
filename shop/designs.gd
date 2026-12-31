extends RefCounted
## Late career client work. The unlocked week records profit after house costs,
## adjusted for Kit’s credit and repayments. Fees cannot be earned twice.
const Commission=preload("res://lab/commission.gd")
const Growth=preload("res://shop/workshop.gd")
const Route=preload("res://shop/route.gd")

static func fresh()->Dictionary:
	var projects:=[]
	for i in Commission.BRIEFS.size():projects.append(Commission.fresh(i))
	return {"week":0,"projects":projects}

static func earned_week(report:Dictionary)->bool:
	return Route.paid_repair(report) and report.get("bills",0)>=Route.BILL and report.get("net",0)-report.get("credit",0)+report.get("repaid",0)>0

static func record_sunday(d:Dictionary):
	if d.has("designs") and not d.designs.week and earned_week(d.last_week):
		d.designs.week=Route.week(d.day)

static func eligible(d:Dictionary)->bool:
	return d.designs.week>0 and Growth.level(d)>=5 and d.home.tier>=2 and d.gear.get("thermal",false)==true

static func blocked(d:Dictionary)->String:
	if d.phase=="ended":return "The shop has closed."
	if not d.designs.week:return "Finish a profitable week after paying Rosa."
	if Growth.level(d)<5:return "Reach level 5 through customer repairs."
	if d.home.tier<2:return "Install the precision station."
	if not d.gear.has("thermal"):return "Buy the thermal probe from Kit and collect the parcel."
	return ""

static func accepted(d:Dictionary)->int:
	var count:=0
	for r in d.designs.projects:count+=int(r.submitted)
	return count

static func submit(d:Dictionary,i:int)->String:
	if i not in range(Commission.BRIEFS.size()):return "Choose a customer brief."
	var guard:=blocked(d)
	if guard:return guard
	var r:Dictionary=d.designs.projects[i]
	if not Commission.valid(r,i):return "Recheck this parts list."
	var issue:=Commission.missing(r)
	if issue:return issue
	r.submitted=true
	var payment:int=Commission.FEES[i]
	d.cents+=payment
	d.books.design+=payment
	return ""

static func valid(d:Dictionary)->bool:
	var s:Variant=d.get("designs")
	if not s is Dictionary or s.size()!=2 or not s.get("week") is int or not s.get("projects") is Array:return false
	if s.projects.size()!=Commission.BRIEFS.size():return false
	if s.week<0 or s.week*Route.WEEK>=d.day or s.week*Route.WEEK>d.paid_through:return false
	var fee:=0
	for i in s.projects.size():
		var r:Variant=s.projects[i]
		if not Commission.valid(r,i):return false
		if r.submitted:fee+=Commission.FEES[i]
		if not eligible(d) and r!=Commission.fresh(i):return false
	return fee==d.books.design
