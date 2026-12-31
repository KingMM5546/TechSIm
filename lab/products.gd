extends RefCounted
## Own-brand desktop program. Only Shop checks career unlocks and transfers
## money. The change in net() at each accepted command is its exact cash flow.
## Monetary amounts are integer cents, including refunds and recovered parts.
const Parts := preload("res://lab/parts.gd")
const Market := preload("res://lab/market.gd")
const HISTORY := 12
const STOCK_LIMIT := 12
const MAX_UNITS := 10000000
const MAX_BRAND := 14
const MAX_ORDER := 4
const CELL_ORDER := 8

static func fresh() -> Dictionary:
	return {"stamp":0,"brand":"Alder","draft":{"brief":0,"parts":Parts.STARTERS[0].duplicate(),"finish":0},
		"lines":[],"retired":{"samples":{},"parts":{},"salvage":{},"offers":{}},"day":0,"today":0}

static func valid_brand(value:Variant) -> bool:
	if not value is String or value.is_empty() or value.length()>MAX_BRAND or value.strip_edges()!=value:
		return false
	for c in value:
		if c.unicode_at(0)<32 or c.unicode_at(0)>126: return false
	return true

static func sample_cost(draft:Dictionary) -> int:
	return Parts.cost(draft.parts)+Parts.SAMPLE_FEE

static func unit_cost(line:Dictionary,automated:bool) -> int:
	return Parts.cost(line.design.parts)+(Parts.CELL_FEE if automated else Parts.HAND_FEE)

static func recovery(line:Dictionary) -> int:
	return roundi(Parts.cost(line.design.parts)*.45)

static func stock(line:Dictionary) -> int:
	var count:=int(line.manual+line.cell-line.recycled)
	for qty in line.sales.values(): count-=int(qty)
	return count

static func on_rack(lab:Dictionary) -> int:
	var count:=0
	for line in lab.lines: count+=stock(line)
	return count

static func today(lab:Dictionary,day:int) -> int:
	return lab.today if day==lab.day else 0

static func find_line(lab:Dictionary,revision:int) -> Dictionary:
	for line in lab.lines:
		if line.revision==revision: return line
	return {}

static func model(line:Dictionary) -> String:
	return "%s %02d" % [Parts.BRIEFS[line.design.brief].model,line.revision]

static func no_test(lab:Dictionary,draft:Dictionary) -> String:
	var problems:=Parts.conflicts(draft.parts)
	if problems: return problems.front()[2]
	for line in lab.lines:
		if line.design==draft: return "Already tested. Open %s in Revisions." % model(line)
	if lab.lines.size()>=HISTORY and lab.lines.all(func(x): return stock(x)>0):
		return "Free a revision by dispatching or reclaiming all its stock."
	return ""

static func no_batch(line:Dictionary) -> String:
	if line.test.temp>=Parts.THERMAL_LIMIT: return "Thermal cutoff. Improve the cooling and retest."
	return ""

static func _add_offer(t:Dictionary,offer:int,quantity:int,refunds:int):
	t.units+=quantity
	t.returned+=refunds
	t.gross+=quantity*Market.price(offer)
	t.refunds+=refunds*Market.price(offer)
	t.freight+=quantity*Market.freight(offer)

static func _empty_totals() -> Dictionary:
	return {"samples":0,"parts":0,"freight":0,"gross":0,"refunds":0,"salvage":0,
		"units":0,"returned":0,"recycled":0,"built":0}

static func _add_line(t:Dictionary,line:Dictionary):
	t.samples+=sample_cost(line.design)
	t.built+=line.manual+line.cell
	t.parts+=line.manual*unit_cost(line,false)+line.cell*unit_cost(line,true)
	t.salvage+=line.recycled*recovery(line)
	t.recycled+=line.recycled
	for offer in line.sales:
		_add_offer(t,offer,line.sales[offer],Market.returned(line,offer,line.sales[offer]))

static func line_totals(line:Dictionary) -> Dictionary:
	var t:=_empty_totals()
	_add_line(t,line)
	return t

static func _retired_totals(r:Dictionary) -> Dictionary:
	var t:=_empty_totals()
	for key in ["samples","parts","salvage"]:
		for cents in r[key]:
			t[key]+=cents*r[key][cents]
			if key=="parts": t.built+=r[key][cents]
			if key=="salvage": t.recycled+=r[key][cents]
	for offer in r.offers:
		_add_offer(t,offer,r.offers[offer][0],r.offers[offer][1])
	return t

static func totals(lab:Dictionary) -> Dictionary:
	var t:=_retired_totals(lab.retired)
	for line in lab.lines: _add_line(t,line)
	return t

static func contribution(t:Dictionary) -> int:
	return t.gross+t.salvage-t.refunds-t.samples-t.parts-t.freight

static func net(lab:Dictionary) -> int:
	return contribution(totals(lab))

static func snapshot(lab:Dictionary) -> Dictionary:
	var t:=totals(lab)
	var line:Dictionary={}
	# Show the most recent stocked product first, then the latest launch.
	for record in lab.lines:
		if stock(record)>0: line=record
	if not line:
		for record in lab.lines:
			if record.sales: line=record
	if not line and lab.lines: line=lab.lines.back()
	var units:=on_rack(lab)
	return {"brand":lab.brand,"model":model(line) if line else "","revision":line.revision if line else 0,
		"finish":Parts.FINISHES[line.design.finish] if line else Parts.FINISHES[0],
		"products":units,"stock":units,"sold":t.units-t.returned,"returned":t.returned,
		"score":Market.rating(line,line.last.offer) if line and line.last else 0,"launched":t.units>0}

static func _bucket(counts:Dictionary,cost:int,qty:int):
	if qty>0: counts[cost]=counts.get(cost,0)+qty

# Bounded history. Never discard a stocked line. Compact older sold-through
# runs into unit-price buckets, not arbitrary balances creditable as cash.
static func _retire(lab:Dictionary):
	if lab.lines.size()<HISTORY: return
	var line:Dictionary=lab.lines.filter(func(x): return stock(x)==0).front()
	var r:Dictionary=lab.retired
	_bucket(r.samples,sample_cost(line.design),1)
	_bucket(r.parts,unit_cost(line,false),line.manual)
	_bucket(r.parts,unit_cost(line,true),line.cell)
	_bucket(r.salvage,recovery(line),line.recycled)
	for offer in line.sales:
		if not r.offers.has(offer): r.offers[offer]=[0,0]
		r.offers[offer][0]+=line.sales[offer]
		r.offers[offer][1]+=Market.returned(line,offer,line.sales[offer])
	lab.lines.erase(line)

static func _int(value:Variant,low:=0,high:=MAX_UNITS) -> bool:
	return value is int and value>=low and value<=high

static func _valid_retired(r:Variant) -> bool:
	if not r is Dictionary or r.size()!=4: return false
	var ranges:={"samples":[7000,15000],"parts":[7000,15000],"salvage":[3000,7000]}
	for key in ranges:
		if not r.get(key) is Dictionary: return false
		for cents in r[key]:
			if not _int(cents,ranges[key][0],ranges[key][1]) or not _int(r[key][cents],1): return false
	if not r.get("offers") is Dictionary: return false
	for offer in r.offers:
		var pair:Variant=r.offers[offer]
		if not Market.valid_offer(offer) or not pair is Array or pair.size()!=2: return false
		if not _int(pair[0],1) or not _int(pair[1],0,pair[0]): return false
	var t:=_retired_totals(r)
	return t.built==t.units+t.recycled and (t.samples>0 or t.built==0)

static func _valid_line(line:Variant,day:int) -> bool:
	if not line is Dictionary or line.size()!=10 or not _int(line.get("day"),1,day): return false
	if not _int(line.get("revision"),1) or not Parts.valid_design(line.get("design")): return false
	if Parts.conflicts(line.design.parts): return false
	if not line.get("test") is Dictionary or line.test!=Parts.measure(line.design.parts): return false
	if not Market.valid_offer(line.get("offer")) or not line.get("sales") is Dictionary: return false
	for key in ["manual","cell","recycled"]:
		if not _int(line.get(key)): return false
	if no_batch(line) and line.manual+line.cell>0: return false
	for offer in line.sales:
		if not Market.valid_offer(offer) or not _int(line.sales[offer],1): return false
	if not _int(stock(line),0,STOCK_LIMIT): return false
	var last:Variant=line.get("last")
	if not last is Dictionary: return false
	if line.sales.is_empty(): return last.is_empty()
	if last.size()!=4 or not _int(last.get("day"),line.day,day) or not Market.valid_offer(last.get("offer")): return false
	if not _int(last.get("sent"),1,Market.DAILY_LIMIT) or not _int(last.get("returns"),0,last.sent): return false
	var n:int=line.sales.get(last.offer,0)
	return n>=last.sent and last.returns==Market.returned(line,last.offer,n)-Market.returned(line,last.offer,n-last.sent)

static func valid(lab:Variant,day:int) -> bool:
	if not lab is Dictionary or lab.size()!=7 or not _int(lab.get("stamp"),0,1000000000): return false
	if not valid_brand(lab.get("brand")) or not Parts.valid_design(lab.get("draft")): return false
	if not _int(lab.get("day"),0,day) or not _int(lab.get("today"),0,Market.DAILY_LIMIT): return false
	if (lab.day==0)!=(lab.today==0): return false
	if not lab.get("lines") is Array or lab.lines.size()>HISTORY or not _valid_retired(lab.get("retired")): return false
	var count:=0
	for n in lab.retired.samples.values(): count+=int(n)
	if count>0 and lab.lines.size()<HISTORY: return false
	var prev:=0
	var previous_day:=0
	for line in lab.lines:
		if not _valid_line(line,day) or line.revision<=prev or line.day<previous_day: return false
		if line.last and line.last.day>lab.day: return false
		prev=line.revision
		previous_day=line.day
	if prev!=count+lab.lines.size() or prev>lab.stamp or on_rack(lab)>STOCK_LIMIT: return false
	var t:=totals(lab)
	return t.built<=MAX_UNITS and t.units>=lab.today and (t.units==0)==(lab.day==0)

static func shipping(line:Dictionary,day:int,sold_today:int) -> Dictionary:
	var offer:int=line.offer
	var count:=mini(stock(line),Market.orders(line,offer,day,sold_today))
	var n:int=line.sales.get(offer,0)
	var misses:=Market.returned(line,offer,n+count)-Market.returned(line,offer,n)
	return {"day":day,"offer":offer,"sent":count,"returns":misses}

static func _execute(lab:Dictionary,day:int,c:Dictionary,automated:bool) -> String:
	if not c.get("action") is String: return "Select a design action."
	if c.action in ["save","test"]:
		if not Parts.valid_design(c.get("draft")): return "Choose one part in every category."
		if not valid_brand(c.get("brand")): return "Use 1–14 letters, numbers or punctuation for the name."
		if lab.lines and c.brand!=lab.brand: return "The name stays on all your products."
		if c.action=="test":
			var problem:=no_test(lab,c.draft)
			if problem: return problem
			var revision:int=lab.lines.back().revision+1 if lab.lines else 1
			_retire(lab)
			lab.lines.append({"revision":revision,"day":day,"design":c.draft.duplicate(true),
				"test":Parts.measure(c.draft.parts),"manual":0,"cell":0,"recycled":0,
				"offer":Market.default_offer(c.draft.brief),"sales":{},"last":{}})
		lab.brand=c.brand
		lab.draft=c.draft.duplicate(true)
		return ""
	if not _int(c.get("revision"),1): return "Select a measured revision."
	var line:=find_line(lab,c.revision)
	if not line: return "This revision has retired."
	match c.action:
		"batch","offer":
			var reason:=no_batch(line)
			if reason: return reason
			if not Market.valid_offer(c.get("offer")): return "Choose a price and delivery."
			if c.action=="batch":
				if not _int(c.get("quantity"),1,CELL_ORDER if automated else MAX_ORDER):
					return "This batch is too large for the assembly station."
				if on_rack(lab)+c.quantity>STOCK_LIMIT: return "Free space on the shipping rack first."
				if automated: line.cell+=c.quantity
				else: line.manual+=c.quantity
			elif stock(line)==0: return "No units of this revision on the rack."
			line.offer=c.offer
		"ship":
			if not stock(line): return "Assemble a batch first."
			var shipment:=shipping(line,day,today(lab,day))
			if not shipment.sent: return "No orders left. Change the offer or try tomorrow."
			line.last=shipment
			line.sales[line.offer]=int(line.sales.get(line.offer,0))+shipment.sent
			lab.today=today(lab,day)+shipment.sent
			lab.day=day
		"reclaim":
			if not stock(line): return "Nothing left to reclaim."
			line.recycled+=stock(line)
		_: return "This product action is unavailable."
	return ""

# A stamp makes old dispatch and confirmation buttons single-use. Apply to a
# copy first so a rejected order cannot alter stock, price or the test record.
static func apply(lab:Dictionary,day:int,available_cents:int,command:Dictionary,automated:=false) -> String:
	if not _int(command.get("stamp"),0,1000000000) or command.stamp!=lab.get("stamp"):
		return "This view has changed. Review the current order."
	if not valid(lab,day): return "Check the product ledger before continuing."
	var candidate:=lab.duplicate(true)
	var reason:=_execute(candidate,day,command,automated)
	if reason: return reason
	candidate.stamp+=1
	if not valid(candidate,day): return "Check the product and batch before continuing."
	if net(lab)-net(candidate)>maxi(0,available_cents):
		return "Not enough available cash after reserving repair supplies."
	lab.merge(candidate,true)
	return ""

