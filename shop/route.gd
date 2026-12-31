extends RefCounted
## A ticket's serial stays stable when a new job reuses the same shelf bay.
const Catalog = preload("res://shop/catalog.gd")
const New = preload("res://shop/new_devices.gd")
const Dispatch=preload("res://shop/dispatch.gd")
const SHOP_ACCOUNTS:=["sponsor","special","volume","inputs","capital"]
const BAYS := 5
const WEEK := 7
const DAY_SECONDS := 1500.0
const OPENING := 1200
const RENT := 16500
const POWER := 1500
const BILL := RENT + POWER
# The first pass introduces all twenty repairable designs. Later weeks mix
# the order, while still bringing at least one input-dock job per full day.
const FIRST_PASS := [
	"pad","mouse","radio","keyboard","console",
	"pc","player","router","arcade","camera",
	"tv","speaker","handheld","phone","tablet",
	"laptop","reader","synth","mini","gpu"
]
const QUICK := ["pad","mouse","keyboard","arcade","handheld"]
const QUESTIONS := {
	"pad":"I knocked it off the couch last night. No light, nothing. Did I kill it?",
	"console":"It sounds like a hair dryer. Halfway through a game it just shuts off.",
	"pc":"My PC keeps overheating. I don’t even have anything open. What am I doing wrong?",
	"tv":"I can hear the weather report just fine. The picture’s all stripes, though."
}
const WEEKDAYS := ["Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday"]

static func weekday(day:int) -> String:
	return WEEKDAYS[(day-1)%WEEK]

static func week(day:int) -> int:
	return floori(float(day-1)/WEEK)+1

static func cash(amount:int,trim_zeroes:=false) -> String:
	var value:=absi(amount)
	var digits:=str(floori(value/100.))
	for i in range(digits.length()-3,0,-3):
		digits=digits.insert(i,",")
	var fraction:="" if trim_zeroes and value%100==0 else ".%02d"%(value%100)
	return ("−" if amount<0 else "")+"$"+digits+fraction

static func complaint(kind:String) -> String:
	return QUESTIONS.get(kind, New.LINES.get(kind,""))

static func new_day(d:Dictionary) -> Array:
	if d.has("career"):return preload("res://campaign/streets.gd").arrive(d)
	if d.has("skill"): return Dispatch.from_door(d)
	var busy := {}
	var vacancies:int = BAYS - d.jobs.size()
	for j in d.jobs:
		busy[j.name]=true
		if j.ready and j.collect_on<=d.day: vacancies+=1
	# Some days have fewer bookings. Cancellations never cost reputation.
	var count := mini(vacancies, [5,5,5,5,3,5,4][(d.day-1)%WEEK])
	var batch := []
	var index:int = d.cursor
	var roll := RandomNumberGenerator.new()
	roll.seed = d.seed_value + d.day * 3541
	var clock := 2.0
	var choices := FIRST_PASS.duplicate()
	var shuffled := index >= FIRST_PASS.size()
	var guaranteed := roll.randi_range(0,maxi(0,count-1))
	for slot in count:
		var name_index := (index + int(d.day>4)*roll.randi_range(0,14))%Catalog.NEIGHBORS.size()
		while busy.has(Catalog.NEIGHBORS[name_index]):
			name_index = (name_index+1)%Catalog.NEIGHBORS.size()
		var who:String = Catalog.NEIGHBORS[name_index]
		busy[who]=true
		var kind:String
		if index<FIRST_PASS.size():
			kind=FIRST_PASS[index]
		elif shuffled and slot==guaranteed:
			var fallback:=QUICK.filter(func(k): return choices.has(k))
			kind=fallback[roll.randi_range(0,fallback.size()-1)]
		else:
			kind=choices[roll.randi_range(0,choices.size()-1)]
		choices.erase(kind)
		var same_day:bool = index==0 or (index>0 and index%5==3) or d.day%WEEK==0
		batch.append({"name":who,"kind":kind,"at":clock,"same":same_day})
		index+=1
		clock+=roll.randf_range(9.0,18.0) if d.day>1 else 9.0
	return batch

static func clean_ledger(business:=false) -> Dictionary:
	var result:={"service":0, "tips":0, "gear":0, "stock":0, "rush":0, "hire":0,
		"bills":0, "renovation":0, "design":0, "bench":0, "paid":0, "late":0, "credit":0, "repaid":0}
	if business:
		for key in SHOP_ACCOUNTS:result[key]=0
	return result

static func paid_repair(book:Dictionary)->bool:
	return book.get("paid",0)>0 or book.get("special",0)>0 or book.get("volume",0)>0

static func balance(book:Dictionary) -> int:
	var extra:int=book.get("sponsor",0)+book.get("special",0)+book.get("volume",0)-book.get("inputs",0)-book.get("capital",0)
	return OPENING + extra + book.service + book.tips + book.design - book.gear - book.stock - book.rush - book.hire - book.bills + book.credit - book.repaid - book.renovation - book.bench

static func delta(d:Dictionary,base:Dictionary) -> Dictionary:
	var report := clean_ledger(d.has("career"))
	for k in report: report[k] = d.books[k] - base[k]
	report.start=balance(base)
	report.balance=d.cents
	report.net=d.cents-report.start
	return report
