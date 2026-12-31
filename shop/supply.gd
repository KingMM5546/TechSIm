extends RefCounted
## The phone quotes and takes payment. Only a collected parcel changes
## equipment or stock. A delivered power driver still has to be equipped.
const Catalog = preload("res://shop/catalog.gd")
const Service = preload("res://bench/service.gd")
const Route = preload("res://shop/route.gd")
const GEAR := ["signal","audio","thermal","display","driver","lens"]
const PRICE := {"inputs":0, "signal":1200,"audio":1400,"thermal":1700,"display":2200,"driver":2500,"lens":1800}
const USE := {
	"inputs":"Controllers, mice, keyboards and handhelds",
	"signal":"Radios, routers and mobile phones",
	"audio":"Tape players, speakers and synthesizers",
	"thermal":"Consoles, computers and graphics cards",
	"display":"TVs, cameras, e-readers and tablets",
	"driver":"One click turns the screw. Equip it after collection.",
	"lens":"A wider field of view under your microscope"
}
const RUSH := 500
const RENTAL := 600
# One essential kit and a trip, never equipment or cash.
const MAX_TAB := 1425

static func title(key:String) -> String:
	if key=="driver": return "Electric screwdriver"
	if key=="lens": return "Wide microscope lens"
	return Catalog.TITLE.get(key,Catalog.TESTER_NAME.get(key,""))

static func use(key:String) -> String:
	return USE.get(key, Catalog.USE.get(key,""))

static func cost(key:String) -> int:
	return PRICE.get(key,Catalog.COST.get(key,0))

static func planned(d:Dictionary,key:String) -> int:
	var n:=0
	for parcel in d.orders:
		n+=parcel.items.get(key,0)
	return n

static func capacity(d:Dictionary,key:String) -> int:
	if key in GEAR: return 0 if d.gear.has(key) or planned(d,key)>0 else 1
	if key in Catalog.ITEMS: return Catalog.CAP[key]-d.stock[key]-planned(d,key)
	return 0

static func subtotal(cart:Dictionary) -> int:
	var total:=0
	for key in cart: total+=cart[key]*cost(key)
	return total

static func check(d:Dictionary,cart:Dictionary,rush:bool) -> String:
	if d.phase=="ended": return "This lease has ended."
	if cart.is_empty(): return "Choose something to order."
	for key in cart:
		if key not in GEAR and key not in Catalog.ITEMS: return "That item isn’t stocked."
		if not cart[key] is int or cart[key]<=0: return "Check the quantity."
		if cart[key]>capacity(d,key):
			if key in GEAR: return title(key)+" is already here or on the way."
			return "That won’t fit in the caddy. Check the quantities."
		if key=="driver" and d.books.paid==0: return "Finish one paid repair to order the electric driver."
	if d.cents < subtotal(cart)+(RUSH if rush else 0): return "You’re short on cash. Try a smaller order."
	return ""

static func order(d:Dictionary,cart:Dictionary,rush:bool) -> String:
	var error:=check(d,cart,rush)
	if error: return error
	var charge:=RUSH if rush else 0
	for key in cart:
		var line:int=cost(key)*cart[key]
		d.books["gear" if key in GEAR else "stock"]+=line
		d.bought[key]=d.bought.get(key,0)+cart[key]
		charge+=line
	d.books.rush+=RUSH if rush else 0
	d.cents-=charge
	d.orders.append({"day":d.day+int(not rush),"items":cart.duplicate()})
	return ""

static func manifest(d:Dictionary,now:=true) -> Dictionary:
	var out:={}
	for p in d.orders:
		if (p.day<=d.day)!=now: continue
		for key in p.items: out[key]=out.get(key,0)+p.items[key]
	for j in d.jobs:
		if now and j.loan=="ordered":
			out["loan:"+str(j.id)]=1
	return out

# A delivery can be a purchased tester for the shop or a loan tied to
# exactly one ticket. A shipment due tomorrow still permits a rental today.
static func tester_pending(d:Dictionary,j:Dictionary)->bool:
	if j.loan=="ordered":return true
	var key:String=Catalog.TESTER[j.kind]
	return j.loan!="collected" and not d.gear.has(key) and manifest(d).has(key)

static func collect(d:Dictionary) -> String:
	if d.phase=="ended": return "This lease has ended."
	var ready:=manifest(d)
	if ready.is_empty(): return "You have no parcels waiting."
	for key in ready:
		if key in GEAR: d.gear[key]=true
		elif key in Catalog.ITEMS: d.stock[key]+=ready[key]
	for j in d.jobs:
		if j.loan=="ordered": j.loan="collected"
	d.orders=d.orders.filter(func(p):return p.day>d.day)
	return ""

# Once all five instruments are in the shop a fresh ticket can still
# use Kit's reference unit. Never add the charge for an owned instrument
# unless the player explicitly confirmed a reference loan.
static func reference_available(d:Dictionary,j:Dictionary) -> bool:
	if not j or not d.has("skill") or d.phase=="ended" or j.loan or j.ready:return false
	if j.repair.stage!="diagnose" or not j.repair.casefile.before.is_empty():return false
	if j.repair.casefile.diagnosed or j.repair.casefile.automation:return false
	if d.skill.cell.get("serial",-1)==j.serial:return false
	for key in Catalog.TESTER_NAME:
		if not d.gear.has(key):return false
	return true

static func rent_for(d:Dictionary,j:Dictionary,reference:=false) -> String:
	if j.is_empty() or d.phase=="ended": return "Choose a repair ticket first."
	var key:String=Catalog.TESTER[j.kind]
	if reference:
		if not reference_available(d,j):return "Choose a fresh job before recording any readings."
	elif d.gear.has(key) or j.loan: return "You already have access to this tester."
	if manifest(d).has(key): return "Your tester is arriving today. Collect the parcel."
	j.loan="ordered"
	return ""

static func devices(d:Dictionary,j:Dictionary) -> Dictionary:
	var gear:Dictionary=d.gear.duplicate()
	if j:
		var tester:String=Catalog.TESTER[j.kind]
		if j.loan=="ordered":gear.erase(tester)
		elif j.loan=="collected":gear[tester]=true
	return gear

static func needed(j:Dictionary) -> Array:
	if j.repair.get("casefile",{}).get("variant",0)!=0: return []
	var items:Array=Catalog.KIT[j.kind].duplicate()
	for key in Service.consumed(j.repair): items.erase(key)
	return items

static func missing(d:Dictionary,j:Dictionary) -> Array:
	var items:=needed(j)
	var stock:Dictionary=d.stock.duplicate()
	var out:=[]
	for key in items:
		if stock[key]>0: stock[key]-=1
		else: out.append(key)
	return out

static func tab(d:Dictionary) -> int:
	return d.books.credit - d.books.repaid

# Store the serial, never a bay or owner name. A pair may share a name and
# a freed bay may be reassigned before an outstanding tab is paid off.
static func reserved(d:Dictionary)->Dictionary:
	var serial:int=d.get("kit_serial",0)
	if serial:
		for j in d.jobs:
			if j.serial==serial:return j
	return {}

static func reserved_error(d:Dictionary,j:Dictionary)->String:
	if not j or not d.has("kit_serial") or d.kit_serial==j.serial:return ""
	var owner:=reserved(d)
	if not owner or owner.ready:return ""
	var held:=needed(owner)
	var here:Dictionary=d.stock
	for item in needed(j):
		if held.has(item) and here.get(item,0)<=held.count(item):
			return "Kit reserved the "+title(item).to_lower()+" for "+owner.name+" in bay %02d. Finish that repair first."%owner.bay
	return ""

# Older careers can lack a reservation. A rough return can also leave a
# small balance. Only extend that tab if the entire shelf is stuck or the
# last Sunday arrival has gone. A paid parcel for tomorrow can be pulled
# forward when rent prevents the day from ending.
static func stranded(d:Dictionary)->bool:
	var sunday:bool=d.day%Route.WEEK==0 and d.day>d.paid_through and d.phase=="open" and not d.visits
	if d.has("kit_serial") or d.pickups or manifest(d):return false
	if not sunday and (d.jobs.size()!=Route.BAYS or d.orders):return false
	for other in d.jobs:
		if other.ready or missing(d,other).is_empty():return false
	return not d.jobs.is_empty()

# A player can be left with five jobs needing parts and no spendable cash.
# Kit can advance ONE ticket's missing supplies against the next return.
# Already-paid units move out of tomorrow's box without a second charge.
static func emergency(d:Dictionary,j:Dictionary) -> Dictionary:
	if not j or j.id!=d.carried: return {}
	return express_quote(d,j)

# Preview the actual counter terms without taking a ticket out of its bay.
static func express_quote(d:Dictionary,j:Dictionary) -> Dictionary:
	if not j or d.phase=="ended": return {}
	var here:=manifest(d)
	var later:=manifest(d,false)
	var items:={}
	var move:={}
	var buy:={}
	for key in missing(d,j):
		if here.get(key,0):
			here[key]-=1
			continue
		items[key]=items.get(key,0)+1
		if later.get(key,0):
			later[key]-=1
			move[key]=move.get(key,0)+1
		else:
			buy[key]=buy.get(key,0)+1
	if not items: return {}
	var cost_now:=subtotal(buy)+RUSH
	var credit:bool=d.cents<cost_now
	var owed:=tab(d)
	# Only a pre-reservation career can have an unassigned tab. Do not
	# strand it over a few cents. Keep the old cost and cover at most
	# one complete kit. It is reserved until payment just like a new one.
	if credit and (cost_now>MAX_TAB or owed>MAX_TAB or (owed>0 and not stranded(d))):return {}
	if not credit and not move: return {} # normal order is available
	for k in buy:
		if buy[k]>capacity(d,k): return {}
	var terms:={"items":items,"move":move,"buy":buy,"total":cost_now,"credit":credit,"serial":j.serial}
	if credit and owed:terms.prior=owed
	return terms

static func express(d:Dictionary,j:Dictionary,quote:Dictionary) -> String:
	var terms:=emergency(d,j)
	if not terms or terms!=quote: return "Check the kit and price again."
	for key in terms.move:
		var remaining:int=terms.move[key]
		for p in d.orders:
			if p.day<=d.day or not p.items.has(key): continue
			var units:int=mini(remaining,p.items[key])
			p.items[key]-=units
			if p.items[key]==0: p.items.erase(key)
			remaining-=units
			if remaining==0: break
	d.orders=d.orders.filter(func(p):return not p.items.is_empty())
	for key in terms.buy: d.bought[key]=d.bought.get(key,0)+terms.buy[key]
	d.books.rush+=RUSH
	d.books.stock+=subtotal(terms.buy)
	if terms.credit:
		var old:=tab(d)
		if old+terms.total>MAX_TAB:
			# Keep the historical ceiling to validate old day/week balances
			# and receipts even after the reservation has closed.
			d.kit_carry=maxi(old,d.get("kit_carry",0))
		d.books.credit+=terms.total
		d.kit_serial=j.serial
	else: d.cents-=terms.total
	d.orders.append({"day":d.day,"items":terms.items.duplicate()})
	return ""

static func valid(d:Dictionary) -> bool:
	if d.has("kit_carry") and (not d.kit_carry is int or d.kit_carry<=0 or d.kit_carry>MAX_TAB or d.books.credit<=MAX_TAB):return false
	if tab(d)>MAX_TAB and not d.has("kit_serial"):return false
	if d.has("kit_serial"):
		if not d.kit_serial is int or d.kit_serial<=0 or tab(d)<=0:return false
		var owner:=reserved(d)
		if not owner or not Catalog.KIT[owner.kind] or owner.repair.get("casefile",{}).get("variant",0)!=0:return false
	if not d.gear.has("inputs") or (d.powered and not d.gear.has("driver")): return false
	for key in d.gear:
		if not PRICE.has(key) or not d.gear[key] is bool or not d.gear[key]: return false
	for key in d.bought:
		if not (key in GEAR or key in Catalog.ITEMS) or not d.bought[key] is int or d.bought[key]<1 or d.bought[key]>100000000: return false
	for p in d.orders:
		if not p is Dictionary or not p.get("day") is int or p.day<1 or p.day>d.day+1: return false
		if not p.get("items") is Dictionary or p.items.is_empty(): return false
		for key in p.items:
			if key not in d.bought or not p.items[key] is int or p.items[key]<1 or p.items[key]>10: return false
	var gear_cost:=0
	var stock_cost:=0
	for key in GEAR:
		var received:int=int(d.gear.has(key))+planned(d,key)
		if received>1 or received!=d.bought.get(key,0): return false
		gear_cost+=cost(key)*received
	if d.stock.size()!=Catalog.ITEMS.size() or d.used.size()!=Catalog.ITEMS.size(): return false
	var in_use:=Catalog.blank()
	for j in d.jobs:
		for key in Service.consumed(j.repair): in_use[key]+=1
	for key in Catalog.ITEMS:
		if not d.stock.get(key) is int or not d.used.get(key) is int or d.used[key]<0: return false
		if d.stock[key]<0 or d.stock[key]+planned(d,key)>Catalog.CAP[key]: return false
		var purchased:int=d.bought.get(key,0)
		if Catalog.INITIAL[key]+purchased != d.used[key]+d.stock[key]+planned(d,key)+in_use[key]: return false
		stock_cost+=cost(key)*purchased
	if d.has("kit_serial"):
		# Every outstanding unit must be here or in today's parcel.
		var arriving:=manifest(d)
		for key in missing(d,reserved(d)):
			if arriving.get(key,0)<1:return false
			arriving[key]-=1
	return d.books.gear==gear_cost and d.books.stock==stock_cost and d.books.rush%RUSH==0
