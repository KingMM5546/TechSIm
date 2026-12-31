extends RefCounted
## A service-quality payment belongs to a ticket's first verified shelving.
## The mask is a frozen receipt, so later inspection cannot change the money.
## It is part of service income, never part of the customer's pickup charge.
const Spot=preload("res://bench/spot.gd")
const Parts=preload("res://bench/teardown.gd")
const FOCUS:=1
const PRECISE:=2
const PICK:=4
const COMPOUND:=8
const METER:=16
const REPRODUCED:=32
const MAX_MASK:=63
const PENDING:=-1
const CENTS:=[200,100,200,200,100,200]
const LABELS:=["Focused intake","Pinpoint diagnosis","Clean seam","Double fault","Meter proof","Symptom proven"]
const MAXIMUM:=1000

static func issue(d:Dictionary,j:Dictionary):
	# Mark only new tickets. An imported, previously notified repair could be
	# on the bench again, so never infer eligibility from ready alone.
	if not d.skill.has("bonuses"):
		d.skill.bonuses={"start":j.serial,"total":0,"settled":0,"day_start":0,"week_start":0}
	j.bonus_mask=PENDING

static func _precision_intake(c:Dictionary)->bool:
	return c.engineering and not c.guided and c.before.size()==2 and c.rejected.is_empty()

static func precise(c:Dictionary)->bool:
	return _precision_intake(c) and not c.mistakes

static func proof(r:Dictionary)->bool:
	# Verify a real fault changed. Unplugging and reseating a healthy module
	# also produces an open circuit and must not count as diagnostic evidence.
	var points:Dictionary=r.casefile.get("spots",{})
	var v:int=r.casefile.variant
	for id in points:
		var applies:bool=(id=="td_edge" and v in [1,6]) or (id=="td_wire" and v in [2,5]) or (id=="td_link" and v in [3,5]) or (id=="td_card" and v in [4,6])
		var first:String=points[id][0]
		if not applies and not (v==7 and Parts.seat(r,id) and first=="2.64"):continue
		if Spot.code(id,first)=="IN RANGE":continue
		if Spot.code(id,points[id][1])=="IN RANGE":return true
		# The spare on the tray is also testable. It does not count as the
		# second sample at the installed board location.
	return false

static func _offer(j:Dictionary,score:int,late:bool)->int:
	var r:Dictionary=j.repair
	var c:Dictionary=r.casefile
	if j.group==1 or score<95 or late or c.automation or not r.tested:return 0
	var mask:=0
	if c.before.size() in [1,2,3]:mask|=FOCUS
	if precise(c):mask|=PRECISE
	if r.get("seam_run",false):mask|=PICK
	if c.variant in [5,6]:mask|=COMPOUND
	if proof(r):mask|=METER
	# Evidence comes from two distinct completed on-device checks. Missing
	# data on either side never counts as a recorded good or bad result.
	if c.before.get("response",false) and c.after.get("response",null)==false:mask|=REPRODUCED
	return mask

static func cents(mask:int)->int:
	if mask<=0:return 0
	var result:=0
	for bit in CENTS.size():
		if mask & (1<<bit):result+=CENTS[bit]
	return result

static func _breakdown(mask:int)->Array:
	var found:=[]
	for bit in CENTS.size():
		if mask & (1<<bit):found.append({"name":LABELS[bit],"amount":CENTS[bit]})
	return found

static func describe(j:Dictionary,slip:Dictionary):
	var mask:int=j.get("bonus_mask",0)
	var pending:=mask==PENDING
	if pending:mask=_offer(j,slip.score,slip.late)
	if j.has("bonus_mask"):slip.bonus_mask=mask
	slip.bonus=cents(mask)
	slip.bonus_paid=not pending and mask>0
	slip.bonus_lines=_breakdown(mask)
	slip.bonus_note=" · ".join(slip.bonus_lines.map(func(line):return line.name))

static func notify(d:Dictionary,j:Dictionary,slip:Dictionary)->Dictionary:
	if j.get("bonus_mask",0)!=PENDING or not j.ready or not j.repair.tested:return {}
	j.bonus_mask=slip.bonus_mask
	var amount:int=slip.bonus
	if amount==0:return {}
	d.skill.bonuses.total+=amount
	d.books.service+=amount
	d.cents+=amount
	return {"name":j.name,"serial":j.serial,"amount":amount,"note":slip.bonus_note}

static func settle(d:Dictionary,j:Dictionary):
	if j.has("bonus_mask"):d.skill.bonuses.settled+=cents(j.bonus_mask)

static func roll(d:Dictionary,sunday:bool):
	if not d.has("skill") or not d.skill.has("bonuses"):return
	var tally:Dictionary=d.skill.bonuses
	tally.day_start=tally.total
	if sunday:tally.week_start=tally.total

static func delta(d:Dictionary,span:String)->int:
	var tally:Dictionary=d.get("skill",{}).get("bonuses",{})
	return tally.get("total",0)-tally.get(span,0)

static func _possible(mask:int,tech:bool,variant:int,automatic:bool)->bool:
	if mask<0 or mask>MAX_MASK:return false
	if mask==0:return true
	if automatic or ((mask & PRECISE) and (not tech or not (mask & FOCUS))):return false
	if bool(mask & COMPOUND)!=(variant in [5,6]):return false
	if (mask & METER) and variant==0:return false
	return true

static func _legacy(s:Dictionary)->bool:
	return not s.has("bonus_mask") and s.get("bonus",0)==0 and s.get("bonus_paid",false)==false and s.get("bonus_note","")=="" and s.get("bonus_lines",[])==[]

static func valid(d:Dictionary)->bool:
	# Called after the journal validates job identities, books and repairs.
	if not d.skill.has("bonuses"):
		return _legacy(d.last) and not d.jobs.any(func(j):return j.has("bonus_mask"))
	if not d.skill.bonuses is Dictionary:return false
	var b:Dictionary=d.skill.bonuses
	if b.size()!=5:return false
	for key in ["start","total","settled","day_start","week_start"]:
		if not b.get(key) is int or b[key]<0 or b[key]>1000000000000:return false
		if key!="start" and b[key]%100:return false
	if b.start<1 or b.start>=d.serial:return false
	if b.total>d.books.service or b.total>MAXIMUM*(d.serial-b.start):return false
	if b.settled>MAXIMUM*d.books.paid or b.week_start>b.day_start or b.day_start>b.total:return false
	if b.week_start>d.week_start.service or b.day_start>d.day_start.service:return false
	if b.total-b.week_start>d.books.service-d.week_start.service or b.total-b.day_start>d.books.service-d.day_start.service:return false
	var accounted:int=b.settled
	for j in d.jobs:
		if j.serial<b.start:
			if j.has("bonus_mask"):return false
			continue
		if not j.get("bonus_mask") is int:return false
		var mask:int=j.bonus_mask
		if mask==PENDING:
			if j.ready or j.arrived:return false
			continue
		if j.repair.stage!="test" and not j.repair.reopens:return false
		var c:Dictionary=j.repair.casefile
		if not _possible(mask,d.tech,c.variant,c.automation):return false
		if j.group==1 and mask!=0:return false
		if mask & FOCUS and c.before.size()>3:return false
		# A later inspection can add mistakes to the current grade. The first
		# shelf credit still belongs to the original two-reading intake.
		if mask & PRECISE:
			if not _precision_intake(c) or (c.mistakes and not j.repair.reopens):return false
		if mask & REPRODUCED and not c.before.get("response",false):return false
		# Reopening invalidates the latest readings. The credited intake
		# stays on the ticket and the previous receipt remains immutable.
		if mask & REPRODUCED and j.ready and c.after.get("response",null)!=false:return false
		if mask & PICK and not j.repair.get("seam_run",false):return false
		accounted+=cents(mask)
	if accounted!=b.total:return false
	if d.last:
		var s:Dictionary=d.last
		if s.serial<b.start:return _legacy(s)
		if not s.get("bonus_mask") is int or not _possible(s.bonus_mask,d.tech,s.variant,s.automated):return false
		var amount:=cents(s.bonus_mask)
		if not s.get("bonus") is int or not s.get("bonus_paid") is bool:return false
		if amount>b.settled or s.get("bonus")!=amount or s.get("bonus_paid")!=(amount>0):return false
		var lines:=_breakdown(s.bonus_mask)
		if s.get("bonus_lines")!=lines or s.get("bonus_note")!=" · ".join(lines.map(func(line):return line.name)):return false
	return true
