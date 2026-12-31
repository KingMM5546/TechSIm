extends RefCounted
## Commercial service lines. Only the player can book a bench appointment.
## Workshop contracts have their own insured parts allowance and couriers.
## Work in the player's hand, on the original shelf or in the lab is private.
const Catalog=preload("res://shop/catalog.gd")
const Orders=preload("res://campaign/orders.gd")
const Devices=preload("res://specialists/catalog.gd")
const Streets=preload("res://campaign/streets.gd")
const Casebook=preload("res://bench/casebook.gd")
const NAMES=["","Parcel cart","Counter cobot","Transfer line","Precision cell","Flight line"]
const COST=[0,21500,47500,112000,445000,1880000]
const SECONDS=[0.,88.,72.,58.,46.,34.]
const LIMIT=[0,7,11,16,22,30]
const ARCHIVE=12
const STAGES=["Receiving","Diagnosis","Parts","Repair","Verification","Dispatch"]
const SITES=[0,1,1,2,2,2]
const TASK=[
	"",
	"Repairs local mail using your shop’s service history. Parts and courier costs come out of each fee.",
	"Can also take front-door jobs you’ve trained. Switch on reception to hand the queue to the crew.",
	"Handles every local model and port recovery. The new conveyor takes all ordinary drop-offs.",
	"Adds military-grade field instruments. A second bench measures and verifies each shipment.",
	"Adds space hardware and runs all conventional work. Alien instruments always stay with you."]

static func max_tier(c:Dictionary)->int:
	return maxi(0,c.machines-2)

static func label(lot:Dictionary)->String:
	if not lot:return "No shipment"
	return Catalog.MODEL[lot.id] if not lot.tier else Devices.label(lot.id)

static func eligible(d:Dictionary,o:Dictionary)->bool:
	var tier:int=d.career.machines
	return tier>=3 or (tier>=2 and d.skill.training.has(Casebook.lesson_key(o.kind,o.variant)))

static func can_route(d:Dictionary)->bool:
	var c:Dictionary=d.career
	if d.phase!="open" or not c.auto or not c.counter or not d.queue or c.pending:return false
	var o:Dictionary=d.visits.front()
	return eligible(d,o) and (not o.extra or eligible(d,o.extra))

static func prepared(d:Dictionary,o:Dictionary)->Dictionary:
	return {"tier":0,"id":o.kind,"fault":o.variant,"owner":o.name,"roll":o.group,"day":d.day}

static func route(d:Dictionary)->Dictionary:
	# Take the whole family visit together. Staff own the returns as well.
	if not can_route(d):return {}
	var o:Dictionary=d.visits.pop_front()
	d.queue.pop_front()
	var c:Dictionary=d.career
	c.pending.append(prepared(d,o))
	if o.extra:c.pending.append(prepared(d,o.extra))
	return {"name":o.name,"size":c.pending.size()}

static func available(d:Dictionary)->bool:
	var c:Dictionary=d.career
	return c.machines>0 and (c.pending or c.today<LIMIT[c.machines])

static func local_models(d:Dictionary)->Array:
	if d.career.machines>2:return Catalog.MODEL.keys()
	return Catalog.MODEL.keys().filter(func(k):return d.counts.has(k))

static func procedures(d:Dictionary,id:String)->Array:
	if d.career.machines>2:return range(8)
	return range(8).filter(func(i):return d.skill.completed.has(Casebook.lesson_key(id,i)))

static func mail(d:Dictionary)->Dictionary:
	var c:Dictionary=d.career
	var r:=Streets.random_stream(d.seed_value,c.cycles,135442+d.day*7)
	var top:=max_tier(c)
	var tier:int=c.pool
	if tier==-1:tier=top if c.cycles%3==0 else r.randi_range(0,top)
	var list:=local_models(d) if not tier else Devices.models(tier)
	if list.is_empty():return {}
	var id:String=list[r.randi_range(0,list.size()-1)]
	var roll:=r.randi_range(1,2000000000)
	var fault:=0
	if not tier:
		var recipes:=procedures(d,id)
		if not recipes:return {}
		fault=recipes[r.randi_range(0,recipes.size()-1)]
	return {"id":id,"tier":tier,"owner":"","roll":roll,"fault":fault,"day":d.day}

static func duration(c:Dictionary)->float:
	if not c.lot or c.machines==0:return 0.
	return SECONDS[c.machines]+c.lot.tier*5.+(c.lot.roll%9)

static func stage(c:Dictionary)->String:
	if not c.auto:return "Paused"
	if not c.lot:return "Waiting for work" if c.today<LIMIT[c.machines] else "Mail run complete"
	return STAGES[mini(5,floori(c.load*6.0))]

static func value(lot:Dictionary)->Array:
	# Invoiced in whole cents. Operating costs include the matching
	# consumables even when the player hasn't stocked their hand bench.
	var gross:int
	var costs:int
	if not lot.tier:
		gross=Catalog.QUOTES[lot.id]
		costs=1300+floori(gross*.20)
		if lot.fault==0:
			for part in Catalog.KIT[lot.id]:costs+=Catalog.COST[part]
		else:costs+=[0,165,125,175,550,300,715,285][lot.fault]
	else:
		gross=Orders.quote(lot.id,lot.roll)
		costs=roundi(gross*[0.,.48,.49,.52][lot.tier])
	return [gross,mini(costs,gross-450)]

static func margin(d:Dictionary)->Vector2i:
	# Exact bounds across all packages the current mail setting can draw.
	# The magazine ranges use the endpoints of the fourteen possible fees.
	var c:Dictionary=d.career
	var low:=2147483647
	var high:=0
	for tier in max_tier(c)+1:
		if c.pool!=-1 and c.pool!=tier:continue
		for id in (local_models(d) if not tier else Devices.models(tier)):
			for sample in (procedures(d,id) if not tier else [0,13]):
				var invoice:=value({"tier":tier,"id":id,"fault":sample,"roll":sample})
				var net:int=invoice[0]-invoice[1]
				low=mini(low,net)
				high=maxi(high,net)
	return Vector2i(low,high) if high else Vector2i.ZERO

static func _ship(d:Dictionary)->Dictionary:
	var c:Dictionary=d.career
	var lot:Dictionary=c.lot
	var row:=lot.duplicate()
	var v:=value(lot)
	row.merge({"fee":v[0],"cost":v[1],"sent":d.day})
	c.cycles+=1
	c.output[lot.tier]+=1
	c.income+=v[0]
	c.expenses+=v[1]
	c.today+=int(lot.owner=="")
	c.neighbors+=int(lot.owner!="")
	c.records.push_front(row)
	if c.records.size()>ARCHIVE:c.records.pop_back()
	d.cents+=v[0]-v[1]
	d.books.volume+=v[0]
	d.books.inputs+=v[1]
	c.lot={}
	c.load=0.
	return row

static func step(d:Dictionary,seconds:float,allow_counter:bool=true)->Dictionary:
	if not d.has("career") or d.phase!="open" or not is_finite(seconds) or seconds<=0.:return {}
	var c:Dictionary=d.career
	if not c.machines or not c.auto:return {}
	var changes:={}
	if allow_counter and can_route(d):changes.visit=route(d)
	# Menu previews, 'wait for customer' and the system clock never run
	# the equipment. Only foreground play supplies seconds to this method.
	if not c.lot and available(d):
		c.lot=c.pending.pop_front() if c.pending else mail(d)
		changes.loading=true
	if c.lot:
		c.load+=seconds/duration(c)
		if c.load>=1.:changes.shipped=_ship(d)
	return changes

static func switch(d:Dictionary,key:String,input:int)->String:
	var c:Dictionary=d.career
	if not c.machines or d.phase=="ended":return "Install the parcel cart first."
	if key in ["auto","counter"] and input not in [0,1]:return "Select on or off."
	match key:
		"auto":c.auto=bool(input)
		"counter":
			if c.machines<2:return "Install a counter cobot first."
			c.counter=bool(input)
		"pool":
			if input< -1 or input>max_tier(c):return "This line has no fixture for those instruments."
			c.pool=input
		_:return "Choose an available control."
	return ""

static func _valid_lot(d:Dictionary,lot:Dictionary,paid:bool)->bool:
	var c:Dictionary=d.career
	if not c.machines or lot.size()!=(9 if paid else 6):return false
	for key in ["tier","roll","fault","day"]:
		if not lot.get(key) is int:return false
	if not lot.get("id") is String or not lot.get("owner") is String:return false
	if lot.day<1 or lot.day>d.day or lot.tier<0 or lot.tier>max_tier(c) or lot.roll<1 or lot.roll>2000000000:return false
	if lot.tier==0:
		if lot.id not in Catalog.MODEL or lot.fault not in range(8):return false
		if lot.owner:
			if lot.owner not in Catalog.NEIGHBORS or lot.roll>d.cursor:return false
			if not eligible(d,{"kind":lot.id,"variant":lot.fault}):return false
	elif lot.id not in Devices.models(lot.tier) or lot.owner or lot.fault:return false
	if paid:
		if not lot.get("sent") is int or lot.sent<lot.day or lot.sent>d.day:return false
		var v:=value(lot)
		if not lot.get("fee") is int or not lot.get("cost") is int or lot.fee!=v[0] or lot.cost!=v[1]:return false
	return true

static func valid(d:Dictionary)->bool:
	var c:Dictionary=d.career
	if not c.get("lot") is Dictionary or not c.get("pending") is Array or not c.get("records") is Array:return false
	if not c.get("pool") is int or c.pool< -1 or c.pool>max_tier(c):return false
	if not c.get("auto") is bool or not c.get("counter") is bool or (c.counter and c.machines<2):return false
	if not c.get("load") is float or not is_finite(c.load) or c.load<0. or c.load>=1.:return false
	if not c.get("output") is Array or c.output.size()!=4:return false
	var completed:=0
	for i in 4:
		if not c.output[i] is int or c.output[i]<0 or c.output[i]>c.cycles or (c.output[i] and i>max_tier(c)):return false
		completed+=c.output[i]
	if completed!=c.cycles or c.cycles>35*d.day or c.neighbors>c.output[0] or c.neighbors>d.cursor:return false
	if not c.machines and (c.cycles or c.auto or c.load or c.lot or c.pending or c.counter):return false
	if c.today>LIMIT[c.machines] or c.today>c.cycles-c.neighbors or c.pending.size()>2:return false
	if c.load>0. and not c.lot:return false
	if c.lot and not _valid_lot(d,c.lot,false):return false
	for lot in c.pending:
		if not lot is Dictionary or not _valid_lot(d,lot,false) or not lot.owner:return false
	if c.records.size()!=mini(ARCHIVE,c.cycles) or c.income!=d.books.volume or c.expenses!=d.books.inputs:return false
	var rest:int=c.cycles-c.records.size()
	var returned:int=c.neighbors
	var fees:int=c.income
	var inputs:int=c.expenses
	var out:Array=c.output.duplicate()
	var last:int=d.day
	for row in c.records:
		if not row is Dictionary or not _valid_lot(d,row,true) or row.sent>last:return false
		last=row.sent
		fees-=row.fee
		inputs-=row.cost
		out[row.tier]-=1
		returned-=int(not row.owner.is_empty())
	if out.min()<0 or returned<0 or returned>out[0]:return false
	return fees>=rest*2900 and fees<=rest*300000 and inputs>=rest*1000 and inputs<=fees and (rest or fees==0)

