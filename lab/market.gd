extends RefCounted
## One shared market per shop day. The customer pool is deterministic on
## reload, but only a range is shown before the first order is booked.
const Parts=preload("res://lab/parts.gd")
const PRICES := [12000,13500,15000,16500,18000,19500,21000,22000]
const FREIGHT := [450,975]
const DAILY_LIMIT := 8

static func valid_offer(offer:Variant) -> bool:
	return offer is int and offer>=0 and offer<PRICES.size()*2

static func price(offer:int) -> int:
	return PRICES[offer>>1]

static func express(offer:int) -> bool:
	return bool(offer&1)

static func freight(offer:int) -> int:
	return FREIGHT[offer&1]

static func default_offer(brief:int) -> int:
	return PRICES.find(Parts.BRIEFS[brief].budget)*2

static func penalty(line:Dictionary,offer:int) -> Dictionary:
	var test:Dictionary=line.test
	var target:Dictionary=Parts.BRIEFS[line.design.brief]
	return {
		"heat":maxi(0,test.temp-target.temp)*3,
		"noise":roundi(maxi(0,test.noise-target.noise)*.33),
		"speed":maxi(0,target.pace-test.pace),
		"price":roundi(maxi(0,price(offer)-target.budget)*.005),
		"delivery":0 if express(offer) else 3
	}

static func quality(line:Dictionary,offer:int) -> int:
	var deductions:=penalty(line,offer)
	return maxi(0,100-int(deductions.values().reduce(func(a,b): return a+b,0)))

static func risk(line:Dictionary,offer:int) -> int:
	# Cosmetic finish has no effect. A deep discount can improve demand,
	# but it can never remove a thermal or acoustic defect.
	var p:=penalty(line,offer)
	return clampi(roundi(p.heat*1.1+p.noise*1.4+p.speed*.85+p.price*.35),0,83)

static func rating(line:Dictionary,offer:int) -> int:
	return clampi(ceili(quality(line,offer)*.05),1,5)

static func buyer(line:Dictionary,offer:int) -> String:
	var p:=penalty(line,offer)
	var reason:Variant=p.find_key(p.values().max())
	var parts:Array=line.design.parts
	if p[reason]>3:
		match reason:
			"noise": return "The %s fan comes through on my recordings." % Parts.COOLERS[parts[5]].name
			"heat": return "It runs hot. I’d like more airflow through the %s." % Parts.CASES[parts[3]].name
			"speed": return "Exports lag. I need more than %d points under load." % line.test.pace
			"price": return "I like it, but that price is above my budget."
	var note:="" if not express(offer) else " It arrived the next day."
	match line.design.brief:
		0: return "My mic stays clear even with the %s fan running." % Parts.COOLERS[parts[5]].name+note
		1: return "The %d GB kit keeps all our apps open together." % Parts.MEMORY[parts[2]].gb+note
		_: return "The %s holds its speed all the way to the last frame." % Parts.CPUS[parts[0]].name+note

static func returned(line:Dictionary,offer:int,count:int) -> int:
	# Same revision and offer accumulate claims. Splitting shipments into
	# single items cannot suppress returns. A new revision needs a new test.
	return floori((count*risk(line,offer)+50)*.01)

static func forecast(line:Dictionary,offer:int,today:int) -> Vector2i:
	var brief:Dictionary=Parts.BRIEFS[line.design.brief]
	var value:=clampi(roundi((brief.budget-price(offer))/1400.),-6,2)
	var expected:=int(brief.demand)+value-floori((100-quality(line,offer))/14.)
	if express(offer): expected+=1
	if quality(line,offer)>95: expected+=1
	return Vector2i(clampi(expected-1-today,0,DAILY_LIMIT-today),clampi(expected+1-today,0,DAILY_LIMIT-today))

static func orders(line:Dictionary,offer:int,day:int,today:int) -> int:
	var range_today:=forecast(line,offer,today)
	if range_today.y==0: return 0
	# Today's underlying interest is common to all price quotes, and uses a
	# stable day/brief seed. Reopening the rack never rolls the market again.
	var full:=forecast(line,offer,0)
	var noise:=absi(hash([day,line.design.brief]))%(full.y-full.x+1)
	return maxi(0,full.x+noise-today)

