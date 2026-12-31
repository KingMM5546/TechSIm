extends RefCounted
## A shift of up to five devices. Commands return an empty string on success, otherwise a
## player-facing rejection. A job retains its original bay number, including
## when the device is temporarily on the tray or in the player's hand.
## Only the bench may edit a carried job's repair and the shared layout.
## Call commit_repair after an action, before saving or handing off a device.

const Catalog = preload("res://shop/catalog.gd")
const Service = preload("res://bench/service.gd")
const Repair = preload("res://bench/repair.gd")
const Gear=preload("res://shop/equipment.gd")
const Books=preload("res://shop/accounts.gd")
const Price=preload("res://shop/pricing.gd")
const Cell=preload("res://shop/cell.gd")
const Products=preload("res://lab/products.gd")
const Mail=preload("res://service/mail.gd")
const Decor=preload("res://garage/decor.gd")
const CUSTOMERS := Catalog.PEOPLE
const DEFAULT_PATH := "user://shift_v3.save"
const M02_PATH := "user://shift_v2.save"
const PREVIOUS_PATH := "user://shift_v1.save"
const DAY_SECONDS := 1500.0
const OPENING_CASH := 1200
const QUOTE := 3500
const DRIVER_PRICE := 2500
const RUSH_FEE := 500
const FORMAT := 3
const RECENT_ROUNDS := 12
const MAX_SAVE_SIZE := 8 * 1024 * 1024
const CONTROLS := ["left", "right", "dpad", "buttons"]
const MODULES := ["battery", "motor_l", "motor_r", "board"]
const TOOLS := ["driver", "pick", "tweezers", "insert"]

var save_path := DEFAULT_PATH
var imported := false
var data: Dictionary = {}


func begin(tech: bool, layout: Dictionary, limit:=5) -> String:
	if limit not in [2,5]:
		return "Choose a valid ticket count."
	if not _valid_layout(layout):
		return "Check the tool slots before opening the shop."
	data = {
		"version": FORMAT, "tech": tech, "day": 1, "time": 0.0, "elapsed": 0.0,
		"cents": OPENING_CASH, "rep": 50, "powered": false, "ordered": false,
		"driver_cost": 0, "queue": CUSTOMERS.slice(0,limit), "pickups": [],
		"delays": _delays(limit), "limit": limit, "stock": Catalog.INITIAL.duplicate(),
		"purchased": Catalog.blank(), "history": [], "archive": _archive(limit),
		"carried": 0, "jobs": [], "layout": layout.duplicate(true), "last": {}
	}
	_start_business(data)
	return ""

func _start_business(d:Dictionary):
	Gear.start(d)
	d.cell=Cell.fresh()
	d.lab=Products.fresh()
	d.mail=Mail.fresh()
	d.decor=Decor.fresh()
	d.bids=0
	Books.start(d)

func has_upgrade(id:String)->bool:
	return Gear.installed(data,id)

func shop_level()->int:
	return Gear.level(data)

func week_number()->int:
	return data.books.weeks+1

func design_unlocked()->bool:
	return not data.books.ended and shop_level()>=4 and has_upgrade("UP29") and data.books.wins>0

func product(command:Dictionary)->String:
	if not design_unlocked(): return "Reach level 4, install the design station and finish a profitable week."
	var before:=Products.net(data.lab)
	var reason:=Products.apply(data.lab,data.day,maxi(0,data.cents-reserve()),command,has_upgrade("UP31"))
	if reason: return reason
	data.cents+=Products.net(data.lab)-before
	return ""

func equipment(id:String,rush:bool)->String:
	if data.books.ended: return "This shop has closed."
	if id=="UP01": return buy(rush)
	var reason:=Gear.requirement(data,id)
	if reason: return reason
	var cost:=Gear.price(id,rush)
	if data.cents<cost+reserve(): return "Keep enough for missing service parts."
	data.cents-=cost
	data.gear[id]={"placed":data.day,"arrival":data.day+int(not rush)}
	return ""

func pack(key:String,rush:bool)->String:
	if data.books.ended: return "This shop has closed."
	if key not in Gear.MATERIAL and key not in Gear.TOOLS: return "Choose a listed item."
	if key in data.pending: return "One is already due tomorrow."
	if Gear.is_replacement(key) and data.life[key]>=Gear.TOOLS[key][1]: return "This tool is still new."
	if key in Gear.MATERIAL and data.material[key]>=Gear.MATERIAL[key][3]*6: return "This bin is full."
	if data.cents<Gear.pack_price(key,rush)+reserve(): return "Keep enough for missing service parts."
	Gear.debit(data,key,rush)
	return ""

func wear(tool:String)->String:
	if data.books.ended or tool not in Gear.TOOLS: return ""
	if tool.begins_with("bit") and has_upgrade("UP02"):
		data.bit_half=not data.bit_half
		if data.bit_half: return ""
	var name:String=Gear.TOOLS[tool][0]
	if data.life[tool]>0:
		data.life[tool]-=1
		if data.life[tool]==0: return name+" worn out. Order a replacement before your next use."
		if data.life[tool]==3: return name+" has three uses left."
		return ""
	if data.carried and tool!="probes":
		var j:=job(data.carried)
		j.loss=mini(40,int(j.get("loss",0))+2)
		return name+" slipped. Damage recorded on this ticket."
	return name+" worn. Replace it at the phone."

func _delays(count:int)->Array:
	var delays:=[]
	for i in count:
		delays.append(randi_range(10,30))
	return delays


func finished()->bool:
	return data.jobs.size()==data.limit and data.jobs.all(func(j): return j.paid)


func fresh_order()->Dictionary:
	var kind:=Catalog.kind(data.jobs.size()+1)
	return Repair.fresh() if kind=="pad" else Service.fresh(kind)


func remaining_supplies()->Dictionary:
	var demand:=Catalog.blank()
	for i in data.limit:
		for key in Catalog.KIT[Catalog.kind(i+1)]:
			demand[key]+=1
	for j in data.jobs:
		for key in Service.consumed(j.repair):
			demand[key]-=1
	return demand


func shortage(only_ticket:=0)->Array:
	var missing:=[]
	var demand:=remaining_supplies()
	if only_ticket:
		var ticket:=job(only_ticket)
		if not ticket: return []
		demand=Catalog.blank()
		for key in Catalog.KIT[Catalog.kind(ticket.id)]:
			if key not in Service.consumed(ticket.repair):
				demand[key]=1
	for key in Catalog.ITEMS:
		if demand[key]>data.stock[key]: missing.append(key)
	return missing


func reserve()->int:
	var value:=0
	var demand:=remaining_supplies()
	for key in Catalog.ITEMS:
		value+=maxi(0,demand[key]-data.stock[key]-int(key in data.scheduled)-int(data.cell.hold.get(key,0)))*Catalog.price(key)
	return value


func supply_error(key:String,rush:=true)->String:
	if data.books.ended: return "This shop has closed."
	if key not in Catalog.ITEMS: return "Choose a listed supply."
	if key in data.scheduled: return "A delivery is already due tomorrow."
	if data.stock[key]+data.cell.hold.get(key,0)>=Catalog.CAP[key]: return "This bin is full."
	var cost:=Books.price(key,rush)
	if data.cents<cost: return "Collect a repair fee before ordering."
	var unreserved:int=remaining_supplies()[key]-data.cell.hold.get(key,0)-data.stock[key]
	if unreserved<=0 and data.cents-cost<reserve():
		return "Keep enough for the missing repair supplies."
	return ""


func restock(key:String,rush:=true)->String:
	var error:=supply_error(key,rush)
	if error: return error
	data.cents-=Books.price(key,rush)
	data.purchased[key]+=1
	if rush: data.stock[key]+=1
	else:
		data.overnight[key]+=1
		data.scheduled.append(key)
	return ""


func closed() -> bool:
	return data.tech and data.time >= DAY_SECONDS


func clock_text() -> String:
	if not data.tech:
		return "Untimed"
	var minutes := 540 + floori(data.time * 480.0 / DAY_SECONDS)
	var hour := floori(minutes / 60.0)
	return "%d:%02d %s" % [(hour + 11) % 12 + 1, minutes % 60, "PM" if hour >= 12 else "AM"]


func tick(delta: float) -> String:
	if data.books.ended: return "This shop has closed."
	if not is_finite(delta) or delta < 0.0:
		return "Check the shop clock."
	data.elapsed += delta
	if data.tech and not closed():
		data.time = minf(DAY_SECONDS, data.time + delta)
		if closed():
			data.queue.clear()
	for ticket in data.jobs:
		if not ticket.paid and ticket.arrival >= 0.0 and ticket.arrival <= data.elapsed and not ticket.arrived:
			ticket.arrived = true
			data.pickups = _arrivals(data)
	return ""


# Sorting by scheduled time preserves the queue across simultaneous frames and
# overnight skips. A reopened device keeps the original claim in this line.
func _arrivals(state: Dictionary) -> Array:
	var line: Array = []
	for ticket in state.jobs:
		if not ticket.paid and ticket.arrived:
			line.append(ticket)
	line.sort_custom(func(a, b):
		if a.arrival == b.arrival:
			return a.id < b.id
		return a.arrival < b.arrival
	)
	return line.map(func(j): return {"id": j.id, "name": j.name})


func job(id: int) -> Dictionary:
	if id < 1 or id > data.jobs.size():
		return {}
	return data.jobs[id - 1]


func counteroffer(terms:int)->String:
	if data.books.ended or not data.queue or closed(): return "No open offer."
	var id:int=data.jobs.size()+1
	if terms<-1 or terms>3: return "Offer a listed amount."
	if terms>0 and data.bids>=Price.PATIENCE[id-1]: return "No more increases. Offer the usual rate or extra time."
	if terms>Price.maximum(id):
		data.bids+=1
		return "That?s over my budget. Can you do better?"
	return ""

func accept(repair: Dictionary, terms:=0) -> String:
	if data.books.ended: return "This shop has closed."
	if closed():
		return "Drop-off is closed. Come back tomorrow at 9 AM."
	if data.queue.is_empty():
		return "No more drop-offs this shift."
	var id: int = data.jobs.size() + 1
	if not _valid_repair(repair) or repair.stage != "diagnose" or repair.get("kind","pad")!=Catalog.kind(id):
		return "Check the model and fasteners before intake."
	if terms<-1 or terms>Price.maximum(id) or (terms>0 and data.bids>=Price.PATIENCE[id-1]):
		return "Agree on the price before issuing a ticket."
	data.bids=0
	data.jobs.append({
		"terms":terms,"due":data.day+int(terms<0),
		"id": id, "name": data.queue.pop_front(), "day": data.day, "bay": id,
		"repair": repair.duplicate(true), "tray": true, "ready": false,
		"late": false, "arrival": -1.0, "arrived": false, "paid": false, "slip": {}
	})
	return ""


func batch() -> String:
	if data.books.ended: return "This shop has closed."
	var stored := false
	for ticket in data.jobs:
		if ticket.tray:
			ticket.tray = false
			stored = true
	return "" if stored else "The drop-off tray is empty."


func take(id: int) -> String:
	if data.books.ended: return "This shop has closed."
	var ticket := job(id)
	if data.carried != 0 or data.mail.held:
		return "Return the device in hand to its bay first."
	if ticket.is_empty() or ticket.paid:
		return "That device is unavailable."
	if data.cell.job==id or id in data.cell.queue:
		return "Recover this tray at the service cell first."
	if ticket.tray:
		return "Store the drop-off tray before taking a device."
	data.carried = id
	return ""


func commit_repair() -> String:
	if data.books.ended: return "This shop has closed."
	var ticket := job(data.carried)
	if ticket.is_empty():
		return "Bring a device to the bench first."
	if not _valid_repair(ticket.repair):
		return "Check the loose parts and fasteners."
	if not ticket.repair.tested:
		ticket.ready = false
		ticket.late = false
	return ""


func store_device() -> String:
	var result := commit_repair()
	if not result.is_empty():
		return result
	var ticket := job(data.carried)
	data.carried = 0
	if ticket.repair.tested and not ticket.ready:
		ticket.ready = true
		ticket.late = Price.late(ticket,data.day,closed())
		if ticket.arrival < 0.0:
			ticket.arrival = data.elapsed + data.delays[ticket.id - 1]
	return ""


func buy(rush: bool) -> String:
	if data.books.ended: return "This shop has closed."
	if data.ordered or data.powered:
		return "The powered driver is already ordered or installed."
	var cost := DRIVER_PRICE + (RUSH_FEE if rush else 0)
	if data.cents < cost + reserve():
		return "Keep enough for missing supplies. Collect another repair fee first."
	data.cents -= cost
	data.driver_cost = cost
	data.ordered = not rush
	data.powered = rush
	return ""


func sleep_night() -> String:
	if data.books.ended: return "This shop has closed."
	if not Books.close_if_due(data): return ""
	data.day += 1
	data.bids=0
	for key in data.scheduled: data.stock[key]+=1
	data.scheduled.clear()
	for key in data.pending: Gear.receive(data,key)
	data.pending.clear()
	data.mail.served.clear()
	data.time = 0.0
	# Completed rounds can be repeated without discarding equipment, drawer
	# layout or supplies. Keep receipts for reconciling prior earnings.
	if finished():
		data.history.append(data.jobs.map(func(j): return j.slip.duplicate(true)))
		_compact(data)
		data.jobs=[]
		data.delays=_delays(data.limit)
	data.queue = CUSTOMERS.slice(data.jobs.size(),data.limit)
	if data.ordered:
		data.ordered = false
		data.powered = true
	data.elapsed += 31.0
	return tick(0.0)


func receipt(id: int) -> Dictionary:
	var ticket := job(id)
	if ticket.is_empty():
		return {}
	if ticket.paid:
		return ticket.slip.duplicate(true)
	if not ticket.repair.tested:
		return {}
	var late: bool = ticket.late if ticket.ready else Price.late(ticket,data.day,closed())
	return _quote(ticket, data.day, late)


func _quote(ticket: Dictionary, day: int, late: bool) -> Dictionary:
	return Price.slip(ticket,day,late)


func pay() -> String:
	if data.books.ended: return "This shop has closed."
	if data.pickups.is_empty():
		return "Wait for a customer to return with a claim ticket."
	var first: Dictionary = data.pickups.front()
	if data.carried != first.id:
		return "Bring #%03d for %s from the shelf." % [first.id, first.name]
	var ticket := job(data.carried)
	if ticket.paid or not ticket.ready or not ticket.repair.tested or not _valid_repair(ticket.repair):
		return "Retest and shelve this device before pickup."
	var slip := receipt(ticket.id)
	ticket.paid = true
	ticket.slip = slip
	Cell.train(data,ticket)
	data.books.tips+=slip.tip
	data.last = slip.duplicate(true)
	data.cents += slip.total
	data.rep += slip.reputation
	data.carried = 0
	data.pickups.pop_front()
	return ""


# The save uses plain Godot values so slot IDs, cents, flags and times retain
# their exact types. No objects are deserialized. Reject broken references
# before replacing any live data. This checks consistency, not authenticity.
func _valid_layout(layout: Dictionary) -> bool:
	return Repair.valid_layout(layout)


func _subset(values: Array, allowed: Array) -> bool:
	var seen: Array = []
	for value in values:
		if value not in allowed or value in seen:
			return false
		seen.append(value)
	return true


func _valid_repair(repair: Dictionary) -> bool:
	if repair.has("kind"): return Service.valid(repair)
	if not repair.get("stage") is String:
		return false
	for key in ["tested", "routed", "connected"]:
		if not repair.get(key) is bool:
			return false
	for key in ["turns", "checks", "removed"]:
		if not repair.get(key) is Array:
			return false
	if not repair.get("reopens") is int or repair.reopens < 0:
		return false
	if not _subset(repair.checks, CONTROLS + ["led"]) or not _subset(repair.removed, MODULES):
		return false
	if repair.has("samples"):
		if not repair.tested or not repair.samples is Dictionary:
			return false
		for key in repair.samples:
			var bits:Variant = repair.samples[key]
			if key not in CONTROLS or not bits is int or bits < 0 or bits > 15:
				return false
	if repair.turns.size() != 4:
		return false
	for turns in repair.turns:
		if not turns is int or turns < 0 or turns > 2:
			return false
	if repair.routed and not repair.connected:
		return false
	if not repair.checks.is_empty() and not repair.tested:
		return false
	if repair.tested and repair.stage != "test":
		return false
	if "board" in repair.removed and repair.removed.size() != MODULES.size():
		return false
	if repair.stage == "inside":
		return repair.turns.count(0) == 4 and (repair.removed.is_empty() or not repair.connected)
	if not repair.removed.is_empty():
		return false
	match repair.stage:
		"diagnose":
			return repair.turns.count(2) == 4 and not repair.connected
		"loosen":
			return true
		"tighten":
			return repair.connected
		"test":
			return repair.turns.count(2) == 4 and repair.connected
	return false


func _valid_ticket(ticket: Dictionary, id: int, state: Dictionary) -> bool:
	if not ticket.get("id") is int or ticket.id != id:
		return false
	if not Price.valid_options(ticket,id): return false
	if ticket.has("due") and (not ticket.due is int or not ticket.get("day") is int or ticket.due!=Price.due(ticket)): return false
	if not ticket.get("name") is String or ticket.name != CUSTOMERS[id - 1]:
		return false
	if not ticket.get("bay") is int or ticket.bay != id:
		return false
	if not ticket.get("day") is int or ticket.day < 1 or ticket.day > state.day:
		return false
	for key in ["tray", "ready", "late", "arrived", "paid"]:
		if not ticket.get(key) is bool:
			return false
	if not ticket.get("repair") is Dictionary or not _valid_repair(ticket.repair):
		return false
	if ticket.repair.get("kind","pad")!=Catalog.kind(id):
		return false
	if not ticket.get("arrival") is float or not is_finite(ticket.arrival):
		return false
	if ticket.arrival != -1.0 and (ticket.arrival < 10 or ticket.arrival > state.elapsed + 30):
		return false
	if ticket.arrived != (ticket.arrival >= 0.0 and ticket.arrival <= state.elapsed):
		return false
	if ticket.tray and (ticket.id == state.carried or ticket.repair.stage != "diagnose" or ticket.arrival >= 0.0):
		return false
	if ticket.ready and (not ticket.repair.tested or ticket.arrival < 0.0):
		return false
	if ticket.late and not ticket.ready:
		return false
	if not ticket.get("slip") is Dictionary:
		return false
	if not ticket.paid:
		return ticket.slip.is_empty()
	if ticket.id == state.carried or not ticket.ready or not ticket.arrived:
		return false
	if not ticket.slip.get("day") is int or ticket.slip.day < ticket.day or ticket.slip.day > state.day:
		return false
	return ticket.slip == _quote(ticket, ticket.slip.day, ticket.late)


func _valid(state: Dictionary) -> bool:
	if not state.get("version") is int or state.version != FORMAT:
		return false
	if not state.get("last") is Dictionary:
		return false
	for key in ["tech", "ordered", "powered"]:
		if not state.get(key) is bool:
			return false
	for key in ["jobs", "queue", "pickups", "delays"]:
		if not state.get(key) is Array:
			return false
	for key in ["cents", "rep", "carried", "day", "driver_cost"]:
		if not state.get(key) is int:
			return false
	for key in ["time", "elapsed"]:
		if not state.get(key) is float or not is_finite(state[key]) or state[key] < 0.0:
			return false
	if state.day < 1 or state.day>1000000000 or state.time > DAY_SECONDS or (not state.tech and state.time > 0.0):
		return false
	if not state.get("layout") is Dictionary or not _valid_layout(state.layout):
		return false
	if not state.get("limit") is int or state.limit not in [2,5]:
		return false
	if state.jobs.size() > state.limit or state.carried < 0 or state.carried > state.jobs.size():
		return false
	if state.delays.size() != state.limit:
		return false
	for delay in state.delays:
		if not delay is int or delay < 10 or delay > 30:
			return false
	var remaining := [] if state.time >= DAY_SECONDS else CUSTOMERS.slice(state.jobs.size(),state.limit)
	if state.queue != remaining:
		return false
	if state.powered and state.ordered:
		return false
	if state.driver_cost not in [0, DRIVER_PRICE, DRIVER_PRICE + RUSH_FEE]:
		return false
	if (state.driver_cost != 0) != (state.ordered or state.powered):
		return false
	if state.ordered and state.driver_cost != DRIVER_PRICE:
		return false
	var cash := OPENING_CASH
	var reputation := 50
	var receipts: Array = []
	if not state.get("history") is Array or state.history.size()>=state.day: return false
	var usage:=Catalog.blank()
	var totals:=_archived_totals(state)
	if not totals: return false
	cash+=totals.cash
	reputation+=totals.rep
	for i in state.limit:
		for key in Catalog.KIT[Catalog.kind(i+1)]:
			usage[key]+=state.archive.rounds
	for batch_slips in state.history:
		if not batch_slips is Array or batch_slips.size()!=state.limit: return false
		for index in state.limit:
			var slip:Variant=batch_slips[index]
			if not _valid_history(slip,index+1,state.day): return false
			receipts.append(slip)
			cash+=slip.total
			reputation+=slip.reputation
			for key in Catalog.KIT[Catalog.kind(index+1)]:
				usage[key]+=1
	for i in state.jobs.size():
		var ticket: Variant = state.jobs[i]
		if not ticket is Dictionary or not _valid_ticket(ticket, i + 1, state):
			return false
		for key in Service.consumed(ticket.repair):
			usage[key]+=1
		if ticket.paid:
			receipts.append(ticket.slip)
			cash += ticket.slip.total
			reputation += ticket.slip.reputation
	for name in ["purchased","stock"]:
		if not state.get(name) is Dictionary or state[name].size()!=Catalog.ITEMS.size(): return false
		for key in Catalog.ITEMS:
			if not state[name].get(key) is int or state[name][key]<0: return false
	for key in Catalog.ITEMS:
		if state.stock[key]>Catalog.CAP[key] or state.purchased[key]>Catalog.CAP[key]+usage[key]: return false
	if not state.get("bids") is int or state.bids<0 or state.bids>3: return false
	if not Gear.valid(state) or not Decor.valid(state.get("decor")): return false
	if not Products.valid(state.get("lab"),state.day) or not Mail.valid(state) or not Cell.valid(state): return false
	if not Books.valid(state): return false
	for key in Catalog.ITEMS:
		var stored:int=state.stock[key]+state.cell.hold.get(key,0)+int(key in state.scheduled)
		if stored>Catalog.CAP[key] or stored!=Catalog.INITIAL[key]+state.purchased[key]-usage[key]: return false
	cash-=Books.parts_cost(state)+Gear.gear_cost(state)+Gear.stock_cost(state)+state.books.weeks*Books.BILL
	cash+=Products.net(state.lab)+state.mail.income
	if cash < 0 or state.cents != cash or state.rep != reputation or state.pickups != _arrivals(state):
		return false
	return state.last.is_empty() if receipts.is_empty() else state.last in receipts


# One 4-bit bucket per physically reachable outcome, per bay. Keep exact
# cents and reputation derived from the same quality table as a fresh quote.
# A hundred thousand finished jobs use no more save space than a hundred.
func _archive(limit:int)->Dictionary:
	var stats:=[]
	stats.resize(limit*16)
	stats.fill(0)
	return {"rounds":0,"outcomes":stats,"special":{}}


func _compact(state:Dictionary):
	var drop:int=state.history.size()-RECENT_ROUNDS
	if drop<=0: return
	for index in drop:
		for slip in state.history[index]:
			var bits:=int(slip.routed)+int(slip.checked)*2+int(slip.led)*4+int(slip.late)*8
			if slip.has("terms") or slip.has("loss"):
				var code:int=(((slip.id-1)*16+bits)*5+slip.get("terms",0)+1)*41+slip.get("loss",0)
				state.archive.special[code]=state.archive.special.get(code,0)+1
			else: state.archive.outcomes[(slip.id-1)*16+bits]+=1
	state.archive.rounds+=drop
	state.history=state.history.slice(drop)


func _archived_totals(state:Dictionary)->Dictionary:
	var a:Variant=state.get("archive")
	if not a is Dictionary or not a.get("rounds") is int or a.rounds<0 or a.rounds>100000000: return {}
	if a.rounds+state.history.size()>=state.day or (a.rounds>0 and state.history.size()<RECENT_ROUNDS): return {}
	if not a.get("outcomes") is Array or a.outcomes.size()!=state.limit*16: return {}
	if not a.get("special") is Dictionary: return {}
	var result:={"cash":0,"rep":0}
	var counts:=[0,0,0,0,0]
	for code in a.special:
		var amount:Variant=a.special[code]
		if not code is int or code<0 or code>=state.limit*16*5*41 or not amount is int or amount<=0 or amount>a.rounds: return {}
		var packed:=floori(code/205.)
		var id:=1+floori(packed/16.)
		var terms:=floori(code/41.)%5-1
		var loss:=int(code)%41
		if not Price.valid_options({"terms":terms,"loss":loss},id) or (id>2 and not packed&1): return {}
		var slip:=_recreate(id,1,bool(packed&1),bool(packed&2),bool(packed&4),bool(packed&8),terms,loss)
		result.cash+=amount*slip.total
		result.rep+=amount*slip.reputation
		counts[id-1]+=amount
	for index in state.limit:
		var n:int=counts[index]
		for bits in 16:
			var amount:Variant=a.outcomes[index*16+bits]
			if not amount is int or amount<0 or amount>a.rounds: return {}
			if amount==0: continue
			if index>=2 and not bits&1: return {}
			n+=amount
			var slip:=_recreate(index+1,1,bool(bits&1),bool(bits&2),bool(bits&4),bool(bits&8))
			result.cash+=amount*slip.total
			result.rep+=amount*slip.reputation
		if n!=a.rounds: return {}
	return result


func _recreate(id:int,day:int,routed:bool,checked:bool,led:bool,late:bool,terms:=0,loss:=0)->Dictionary:
	var pad:=Catalog.kind(id)=="pad"
	var controls:=CONTROLS if pad else ["load"]
	var checks:Array=controls.duplicate() if checked else []
	if led: checks.append("led" if pad else "signal")
	var ticket:={"id":id,"name":CUSTOMERS[id-1],"terms":terms,"loss":loss,"repair":{"routed":routed,"checks":checks}}
	return _quote(ticket,day,late)


func _valid_history(slip:Variant,id:int,day:int)->bool:
	if not slip is Dictionary or not slip.get("day") is int or slip.day<1 or slip.day>=day: return false
	for key in ["routed","checked","led","late"]:
		if not slip.get(key) is bool: return false
	var pad:=Catalog.kind(id)=="pad"
	if not pad and not slip.routed: return false
	return Price.valid_options(slip,id) and _recreate(id,slip.day,slip.routed,slip.checked,slip.led,slip.late,slip.get("terms",0),slip.get("loss",0))==slip


func save_game() -> String:
	if not _valid(data):
		return "Save stopped. Check the ticket, parts and tool layout."
	_compact(data)
	if var_to_bytes(data).size()+4>MAX_SAVE_SIZE:
		return "The shift is too large to save. Previous save preserved."
	var path := ProjectSettings.globalize_path(save_path)
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return "Could not open the save file."
	var stored := file.store_var(data)
	file.flush()
	var error := file.get_error()
	file.close()
	if not stored or error != OK or DirAccess.rename_absolute(temp, path) != OK:
		return "Could not finish saving the shift."
	return ""


func available()->bool:
	return FileAccess.file_exists(save_path) or (save_path==DEFAULT_PATH and (FileAccess.file_exists(M02_PATH) or FileAccess.file_exists(PREVIOUS_PATH)))


func load_game() -> String:
	if not available(): return "No saved shift."
	var legacy:=save_path==DEFAULT_PATH and not FileAccess.file_exists(save_path)
	var source:=M02_PATH if FileAccess.file_exists(M02_PATH) else PREVIOUS_PATH
	var file := FileAccess.open(source if legacy else save_path, FileAccess.READ)
	if file == null or file.get_length() < 8 or file.get_length() > MAX_SAVE_SIZE:
		return "Could not read the saved shift."
	# A truncated payload should never be passed to the Variant decoder.
	if file.get_32() != file.get_length() - 4:
		return "The saved shift is incomplete."
	file.seek(0)
	var snapshot: Variant = file.get_var(false)
	file.close()
	if snapshot is Dictionary and snapshot.get("version") in [1,2]:
		snapshot=upgrade(snapshot)
	if snapshot is Dictionary and not snapshot.has("archive") and snapshot.get("limit") in [2,5]:
		snapshot.archive=_archive(int(snapshot.limit))
	if not snapshot is Dictionary or not _valid(snapshot):
		return "This shift has an invalid or incompatible save."
	_compact(snapshot)
	data = snapshot
	imported=legacy
	return ""


func upgrade(old:Dictionary)->Dictionary:
	if not old.get("version") is int or old.version not in [1,2]: return {}
	if not old.get("day") is int or not old.get("cents") is int or not old.get("driver_cost") is int: return {}
	var upgraded:=old.duplicate(true)
	if old.version==1:
		upgraded.merge({"limit":2,"stock":Catalog.INITIAL.duplicate(),"purchased":Catalog.blank(),"history":[]},true)
	if upgraded.get("limit") not in [2,5] or not upgraded.get("purchased") is Dictionary: return {}
	for k in Catalog.ITEMS:
		if not upgraded.purchased.get(k) is int: return {}
	upgraded.version=FORMAT
	if not upgraded.has("archive") or old.version==1: upgraded.archive=_archive(upgraded.limit)
	if not upgraded.archive is Dictionary: return {}
	upgraded.archive.special={}
	_start_business(upgraded)
	if not _valid(upgraded): return {}
	if old.version==1:
		upgraded.limit=5
		upgraded.archive=_archive(5)
		upgraded.delays.append_array(_delays(3))
		if upgraded.time<DAY_SECONDS: upgraded.queue.append_array(CUSTOMERS.slice(2))
	for j in upgraded.jobs:
		if j.paid: Cell.train(upgraded,j)
	return upgraded
