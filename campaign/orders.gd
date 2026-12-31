extends RefCounted
## One physical specialist case follows the player between shifts. All three
## jobs in a chapter can be compared before signing. Returning an unsolved
## item preserves the same conditions and earned corrections. Conventional
## offers rotate at dawn. The final beacon is one physical artifact.
const Route=preload("res://shop/route.gd")
const Devices=preload("res://specialists/catalog.gd")
const Streets=preload("res://campaign/streets.gd")
const TIERS=["Street repairs","Contraband","Field service","Orbital lab","First contact"]
const SENDERS=[
	[],
	["Wren   /   Port recovery","Fran   /   Lost property","Cleo   /   Bonded stores"],
	["Dev   /   Survey corps","Ellis   /   Surplus office","Opal   /   Field station"],
	["Tori   /   Flight systems","Jae   /   Payload lab","Miro   /   Solar division"],
	["Miro   /   Crater team","Jae   /   Deep sky lab","Wren   /   Recovery vessel"]]
const BASE=[0,16500,42900,144000,610000]
const STEP=[0,500,1100,4200,22500]
const LAST="beacon"
const ARCHIVE=10

static func valid_id(id:Variant)->bool:
	return id is String and (id==LAST or not Devices.label(id).is_empty())

static func tally(c:Dictionary,tier:int)->int:
	var count:=0
	for id in Devices.models(tier):count+=c.done.get(id,0)
	return count

static func breadth(c:Dictionary,tier:int)->int:
	var count:=0
	for id in Devices.models(tier):count+=int(c.done.has(id))
	return count

static func all_models(c:Dictionary,tier:int)->bool:
	return breadth(c,tier)==Devices.models(tier).size()

static func ready(c:Dictionary)->bool:
	return c.optics==4 and all_models(c,4) and c.machines==5 and c.output[3]>0

static func quote(id:String,roll:int)->int:
	var tier:=Devices.tier(id)
	if id==LAST:return 4850000
	return BASE[tier]+STEP[tier]*(roll%14)

static func offer(d:Dictionary,id:String,day:=0)->Dictionary:
	if not valid_id(id):return {}
	var c:Dictionary=d.career
	var tier:=Devices.tier(id)
	if tier>c.optics:return {}
	if id==LAST and (not ready(c) or id in c.done):return {}
	var date:int=d.day if not day else day
	if not day and id==LAST and c.get("rework",{}).has(id):date=c.rework[id].day
	var seq:int=c.done.get(id,0)+1
	var r:=Streets.random_stream(d.seed_value,date,hash([id,seq]))
	var roll:=r.randi_range(1,2000000000)
	return {"id":id,"day":date,"roll":roll,"index":seq,"tier":tier,"quote":quote(id,roll)}

static func sender(o:Dictionary)->String:
	return "Unknown   /   No return address" if o.id==LAST else SENDERS[o.tier][o.roll%3]

# The shop door can stay open for existing promises. The lab courier
# stops taking new commissions when the timed shift ends. This concerns
# admission only. Historical quotes and accepted work must remain valid.
static func intake_closed(d:Dictionary)->bool:
	return d.phase=="open" and d.tech and d.time>=Route.DAY_SECONDS

static func problem(d:Dictionary,id:String,roll:int)->String:
	if d.phase=="ended":return "This lease has ended."
	var c:Dictionary=d.career
	if c.active:return "Clear the specialist bench before accepting another case."
	if d.carried:return "Put the device in your hand on its shelf first."
	if d.phase!="open":return "Open for business before receiving a new delivery."
	if intake_closed(d):return "Specialist intake closed at 5 PM. New cases arrive tomorrow."
	var o:=offer(d,id)
	if not o or o.roll!=roll:return "Check the new manifest before accepting this case."
	if c.site==0 or (o.tier>=3 and c.site!=2):return "Take this case at Tramworks." if o.tier>=3 else "Visit a store to receive this case."
	return ""

static func sign(d:Dictionary,id:String,roll:int)->String:
	var err:=problem(d,id,roll)
	if err:return err
	var state:=Devices.fresh(id,roll,d.tech)
	if not Devices.valid(state):return "This instrument needs a new transit case."
	d.career.active={"ticket":offer(d,id),"state":state}
	return ""

static func bench_error(d:Dictionary)->String:
	var c:Dictionary=d.career
	if d.phase=="ended":return "This lease has ended."
	if not c.active:return "Choose a case from the manifest."
	if d.carried:return "Put the device in your hand on its shelf first."
	if c.active.ticket.tier>=3 and c.site!=2:return "Your instrument is in the lab at Tramworks."
	if not c.site:return "Visit your store to use the specialist bench."
	return ""

# Only distinct wrong diagnoses or unfinished module adjustments count.
# Returning a case resets its physical work, never the same ticket's cost.
static func history(c:Dictionary,ticket:Dictionary)->Dictionary:
	var note:Dictionary=c.get("rework",{}).get(ticket.id,{})
	# A two-field beacon reservation carries identity only, no costs.
	return note if note.has("slips") and note.day==ticket.day and note.roll==ticket.roll else {}

static func record(c:Dictionary,ticket:Dictionary)->Dictionary:
	var old:=history(c,ticket)
	var work:Dictionary=c.active.state if c.active and c.active.ticket==ticket else {}
	return {"day":ticket.day,"roll":ticket.roll,
		"slips":int(old.get("slips",0))|int(work.get("slips",0)),
		"refused":int(old.get("refused",0))|int(work.get("refused",0))}

static func corrections(c:Dictionary,ticket:Dictionary)->int:
	var prior:=record(c,ticket)
	return Devices.Kit.count(prior.refused)+Devices.Kit.count(prior.slips)

static func dawn(c:Dictionary):
	if not c.has("rework"):return
	for id in c.rework.keys():
		if id!=LAST and (not c.active or c.active.ticket.id!=id):c.rework.erase(id)

static func give_back(d:Dictionary,id:String,roll:int)->String:
	var a:Dictionary=d.career.active
	if not a or a.ticket.id!=id or a.ticket.roll!=roll:return "That case has already left."
	if d.phase=="ended":return "This lease has ended."
	if Devices.solved(a.state):return "File your readings to claim the grant." if id==LAST else "Send back the verified case to collect the fee."
	var c:Dictionary=d.career
	if id!=LAST and a.ticket.day!=d.day:
		if c.has("rework"):c.rework.erase(id)
	elif id==LAST or corrections(c,a.ticket):
		if not c.has("rework"):c.rework={}
		var note:=record(c,a.ticket)
		# This is the same physical parcel even without a wrong call.
		# Ordinary, unworked instruments can still rotate at dawn.
		if id==LAST and not note.refused and not note.slips:
			c.rework[id]={"day":note.day,"roll":note.roll}
		else:c.rework[id]=note
	a.clear()
	return ""

static func payment(price:int,slips:int,tech:bool)->int:
	# Identifying a fault without a wrong call is worth 15–20 percent.
	# Rework never puts the player in debt or requires a clean restart.
	var rate:=120 if tech else 115
	if slips:rate=maxi(65,100-(slips-1)*(8 if tech else 5))
	return roundi(price*rate/100.0)

static func settle(d:Dictionary)->String:
	if d.phase=="ended":return "This lease has ended."
	var c:Dictionary=d.career
	var a:Dictionary=c.active
	if not a or not Devices.solved(a.state):return "Verify the instrument before collecting payment."
	if not valid_active(d):return "The job and the transit case no longer match."
	var s:Dictionary=a.state
	var slips:=corrections(c,a.ticket)
	var earned:=payment(a.ticket.quote,slips,d.tech)
	if c.has("rework"):c.rework.erase(s.id)
	c.done[s.id]=a.ticket.index
	c.personal+=1
	c.perfect+=int(not slips)
	c.collected+=earned
	d.books.special+=earned
	d.cents+=earned
	var receipt:Dictionary=a.ticket.duplicate()
	receipt.merge({"earned":earned,"sent":d.day,"slips":slips})
	c.slips.push_front(receipt)
	if c.slips.size()>ARCHIVE:c.slips.pop_back()
	c.active={}
	return ""

static func valid_active(d:Dictionary)->bool:
	var c:Dictionary=d.career
	var a:Dictionary=c.active
	if a.is_empty():return true
	if a.size()!=2 or not a.get("state") is Dictionary or not a.get("ticket") is Dictionary:return false
	var s:Dictionary=a.state
	var o:Dictionary=a.ticket
	if not Devices.valid(s) or s.tech!=d.tech or not o.get("day") is int or o.day<1 or o.day>d.day:return false
	return o==offer(d,s.id,o.day) and s.roll==o.roll

static func valid_rework(d:Dictionary)->bool:
	var c:Dictionary=d.career
	if not c.has("rework"):return true
	if not c.rework is Dictionary or c.rework.size()>13:return false
	for id in c.rework:
		if not valid_id(id):return false
		var note:Variant=c.rework[id]
		if not note is Dictionary:return false
		var reserved:bool=id==LAST and note.size()==2
		if not reserved and note.size()!=4:return false
		if not note.get("day") is int or not note.get("roll") is int:return false
		if not reserved and (not note.get("refused") is int or not note.get("slips") is int):return false
		if note.day<1 or note.day>d.day:return false
		var held:bool=c.active and c.active.ticket.id==id
		if held and c.active.ticket.day!=note.day:return false
		if not held and note.day!=d.day and id!=LAST:return false
		var o:=offer(d,id,note.day)
		if not o or o.roll!=note.roll:return false
		if reserved:continue
		var actual:=Devices.Kit.faults(id,note.roll)
		if note.refused<0 or note.refused>254 or note.refused%2 or (note.refused&(1<<actual)):return false
		if note.slips<0 or (note.slips&actual)!=note.slips or not (note.slips or note.refused):return false
	return true

static func valid(d:Dictionary)->bool:
	var c:Dictionary=d.career
	if not c.get("done") is Dictionary or not c.get("active") is Dictionary or not c.get("slips") is Array:return false
	if c.done.size()>13 or c.slips.size()!=mini(ARCHIVE,c.personal) or c.perfect>c.personal:return false
	var sum_n:=0
	var floor_income:=0
	var upper:=0
	for id in c.done:
		if not valid_id(id) or Devices.tier(id)>c.optics:return false
		var n:Variant=c.done[id]
		if not n is int or n<1 or n>1000000:return false
		if id==LAST and (n!=1 or not ready(c)):return false
		sum_n+=n
		floor_income+=n*payment(quote(id,0),10,d.tech)
		upper+=n*payment(quote(id,13),0,d.tech)
	if sum_n!=c.personal or c.collected<floor_income or c.collected>upper or c.collected!=d.books.special:return false
	var subsequent:int=d.day
	var subtotal:=0
	var perfect:=0
	var remaining:Dictionary=c.done.duplicate()
	for item in c.slips:
		if not item is Dictionary or item.size()!=9 or not valid_id(item.get("id")):return false
		for key in ["day","tier","index","roll","quote","sent","earned","slips"]:
			if not item.get(key) is int:return false
		if item.roll<1 or item.roll>2000000000 or item.index<=0 or item.tier!=Devices.tier(item.id):return false
		if item.index!=remaining.get(item.id,0) or item.day<1 or item.day>item.sent or item.sent>subsequent:return false
		var roll:=Streets.random_stream(d.seed_value,item.day,hash([item.id,item.index])).randi_range(1,2000000000)
		if item.roll!=roll or item.quote!=quote(item.id,roll) or item.slips not in range(10):return false
		if item.earned!=payment(item.quote,item.slips,d.tech):return false
		# Only the repacked beacon keeps its earlier serial across days.
		# Other work can be completed between its arrival and its grant.
		subsequent=item.sent if item.id==LAST else item.day
		subtotal+=item.earned
		perfect+=int(not item.slips)
		remaining[item.id]-=1
	if subtotal>c.collected or perfect>c.perfect or c.perfect-perfect>c.personal-c.slips.size():return false
	if c.personal<=ARCHIVE and subtotal!=c.collected:return false
	return valid_active(d) and valid_rework(d)
