extends RefCounted
const Catalog=preload("res://shop/catalog.gd")
const TEMPER=["Needs it today","Flexible on timing","Wants a warranty","Needs it for work","Watching the budget"]
const PATIENCE=[1,3,2,1,2]
const BUDGET=[1,1,2,3,0]
const STEP=200

# The ticket retains the customer's portion. The sponsor pays separately
# at this same handoff. Shelf bonuses were booked at notification time.
static func collected(r:Dictionary)->int:
	return r.total+r.get("sponsor",0)

static func maximum(id:int)->int:
	return BUDGET[id-1]

static func quote(id:int,terms:int)->int:
	return Catalog.QUOTES[Catalog.kind(id)]+STEP*terms

static func due(ticket:Dictionary)->int:
	return ticket.day+int(ticket.get("terms",0)<0)

static func late(ticket:Dictionary,day:int,closed:bool)->bool:
	var deadline:=due(ticket)
	return day>deadline or (day==deadline and closed)

static func result(score:int,quote_cents:int,is_late:bool)->Dictionary:
	var grade:="Unacceptable"
	var response:="I can't accept this workmanship."
	var fee:=0
	var tip:=0
	if score>=99:
		grade="Perfect"
		fee=quote_cents
		tip=roundi(quote_cents*.25)
		response="Like new. You’ve earned every penny."
	elif score>=95:
		grade="Exceptional"
		fee=quote_cents
		if not is_late: tip=roundi(quote_cents*.10)
		response="That feels great again."
	elif score>=80:
		grade="Good"
		fee=quote_cents
		response="Thank you for getting it working again."
	elif score>=60:
		grade="Disappointing"
		fee=roundi(quote_cents*.5)
		response="The power’s back, but did you check everything?"
	return {"score":score,"grade":grade,"fee":fee,"adjustment":fee-quote_cents,"tip":tip,
		"total":fee+tip,"late":is_late,"reputation":-5 if is_late else 0,"response":response}

static func slip(ticket:Dictionary,day:int,is_late:bool)->Dictionary:
	var pad:=Catalog.kind(ticket.id)=="pad"
	var terms:int=ticket.get("terms",0)
	var loss:int=ticket.get("loss",0)
	var values:Array=ticket.repair.checks
	var checked:=["left","right","dpad","buttons"].all(func(control): return control in values) if pad else values.has("load")
	var led:=values.has("led" if pad else "signal")
	var care:=maxi(0,(20 if ticket.repair.routed else 4)-loss)
	var reassembly:=30-maxi(0,loss-20)
	var verification:=2+(7 if checked else 0)+(1 if led else 0)
	var receipt:=result(40+reassembly+care+verification,quote(ticket.id,terms),is_late)
	receipt.merge({"id":ticket.id,"name":ticket.name,"day":day,"connection":40,"reassembly":reassembly,
		"care":care,"verification":verification,"routed":ticket.repair.routed,"checked":checked,"led":led})
	# Omit these on legacy receipts, including whole archives of standard work.
	if terms: receipt.terms=terms
	if loss: receipt.loss=loss
	return receipt

static func valid_options(record:Dictionary,id:int)->bool:
	var terms:Variant=record.get("terms",0)
	var loss:Variant=record.get("loss",0)
	return terms is int and terms>=-1 and terms<=maximum(id) and loss is int and loss>=0 and loss<=40 and loss%2==0
