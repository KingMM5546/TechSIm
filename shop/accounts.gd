extends RefCounted
## Seven sleeps from opening. Legacy shops start with a fresh billing period
## on import. All cash movements remain in the Shop ledger, in integer cents.
const Gear=preload("res://shop/equipment.gd")
const Catalog=preload("res://shop/catalog.gd")
const Products=preload("res://lab/products.gd")
const RENT=6500
const UTILITIES=1500
const BILL=RENT+UTILITIES
const DAYS=7
const METRICS=["opening","service","mail","sales","production","stock","gear","tips"]

static func start(d:Dictionary):
	d.overnight=Catalog.blank()
	d.scheduled=[]
	d.books={"start":d.day,"weeks":0,"wins":0,"ended":false,"last":{},"tips":0}
	d.books.base=snapshot(d)

static func price(key:String,rush:bool)->int:
	# Walk-in parts retain the original same-day sticker prices. A scheduled
	# order gets the slower route's lower wholesale price.
	return Catalog.price(key) if rush else roundi(Catalog.price(key)*.8)

static func parts_cost(d:Dictionary)->int:
	var paid:=0
	for key in Catalog.ITEMS:
		paid+=d.purchased[key]*Catalog.price(key)
		paid-=d.overnight[key]*(Catalog.price(key)-price(key,false))
	return paid

static func snapshot(d:Dictionary)->Dictionary:
	var lab:=Products.totals(d.lab)
	var sales:int=lab.gross+lab.salvage-lab.refunds
	var production:int=lab.samples+lab.parts+lab.freight
	var supply:=parts_cost(d)+Gear.stock_cost(d)
	var gear:=Gear.gear_cost(d)
	var service:int=d.cents+d.books.weeks*BILL+supply+gear-d.mail.income-sales+production
	return {"opening":d.cents,"service":service,"mail":d.mail.income,"sales":sales,
		"production":production,"stock":supply,"gear":gear,"tips":d.books.tips}

static func today(d:Dictionary)->int:
	return d.day-d.books.start-d.books.weeks*DAYS+1

static func report(d:Dictionary)->Dictionary:
	var current:=snapshot(d)
	var base:Dictionary=d.books.base
	for key in METRICS:
		if key!="opening": current[key]-=base[key]
	current.opening=base.opening
	current.cash=d.cents
	current.profit=d.cents-base.opening-BILL
	current.balance=d.cents-BILL
	return current

static func close_if_due(d:Dictionary)->bool:
	if d.books.ended: return false
	if today(d)<DAYS: return true
	var end:=report(d)
	if end.balance<0:
		d.books.ended=true
		return false
	d.books.last=end
	d.books.weeks+=1
	if end.profit>0: d.books.wins+=1
	d.cents=end.balance
	d.books.base=snapshot(d)
	return true

static func valid(d:Dictionary)->bool:
	if not d.get("overnight") is Dictionary or d.overnight.size()!=Catalog.ITEMS.size() or not d.get("scheduled") is Array: return false
	for key in d.scheduled:
		if key not in Catalog.ITEMS or d.scheduled.count(key)!=1: return false
	for key in Catalog.ITEMS:
		if not d.overnight.get(key) is int or d.overnight[key]<int(key in d.scheduled) or d.overnight[key]>d.purchased[key]: return false
	var b:Variant=d.get("books")
	if not b is Dictionary or not b.get("ended") is bool: return false
	for k in ["start","weeks","wins","tips"]:
		if not b.get(k) is int or b[k]<0 or b[k]>10000000000000: return false
	if b.start<1 or b.start>d.day or b.weeks>d.day or b.wins>b.weeks or today(d)<1 or today(d)>DAYS: return false
	if b.ended and (today(d)!=DAYS or d.cents>=BILL): return false
	if not b.get("base") is Dictionary or not b.get("last") is Dictionary: return false
	if (b.weeks==0)!=b.last.is_empty(): return false
	for k in METRICS:
		if not b.base.get(k) is int or absi(b.base[k])>10000000000000: return false
	if b.base.opening<0 or b.base.tips<0 or b.base.tips>b.tips: return false
	if b.weeks:
		for k in METRICS+["cash","balance","profit"]:
			if not b.last.get(k) is int or absi(b.last[k])>10000000000000: return false
		if b.last.balance!=b.base.opening or b.last.cash-BILL!=b.last.balance or b.last.profit!=b.last.balance-b.last.opening: return false
		if b.last.profit!=b.last.service+b.last.mail+b.last.sales-b.last.stock-b.last.gear-b.last.production-BILL: return false
	var summary:=report(d)
	return summary.profit==summary.service+summary.mail+summary.sales-summary.production-summary.stock-summary.gear-BILL
