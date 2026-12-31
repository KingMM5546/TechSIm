extends RefCounted
## Durable evidence which cannot be reconstructed after a ticket leaves the
## garage. Never infer outcomes from another customer's name or a reusable bay.
const Catalog=preload("res://shop/catalog.gd")
const Supply=preload("res://shop/supply.gd")
const Rewards=preload("res://shop/rewards.gd")
const Workshop=preload("res://shop/workshop.gd")
const Design=preload("res://shop/designs.gd")
const Route=preload("res://shop/route.gd")
const FLAGS:=["load","contrast","precise","link","double","memo","scope","proof",
	"seam","perfect","paste","module","key","micro","reopen",
	"driver","robot","dog","photo","pair","regular","patient"]

static func _book(d:Dictionary)->Dictionary:
	if not d.skill.has("merits"):
		d.skill.merits={"flags":{},"tracks":{},"waiting":[],"streak":0,"best":0,"ready":0,"busy":0,"reserve":0}
	return d.skill.merits

static func event(d:Dictionary,action:String,detail:int)->bool:
	# Short-lived interactions arrive from the corresponding scene only on
	# success. Practice jobs have neither a valid serial nor a career ledger.
	if not d.has("skill") or d.phase=="ended" or d.serial!=d.books.paid+d.jobs.size()+1:return false
	match action:
		"radio":
			if detail<0 or detail>=25:return false
			var tracks:Dictionary=_book(d).tracks
			if detail in tracks:return false
			tracks[detail]=true
			return true
		"scope":
			if not d.carried:return false
			var attached:=false
			for j in d.jobs:
				if d.carried==j.id and j.name in Catalog.NEIGHBORS and Supply.devices(d,j).has(Catalog.TESTER[j.kind]):
					attached=true
					break
			if not attached:return false
		"photo","dog":pass
		_:return false
	var flags:Dictionary=_book(d).flags
	if action in flags:return false
	flags[action]=true
	return true

static func equip(d:Dictionary):
	if d.has("skill") and d.powered:_book(d).flags.driver=true

static func notify(d:Dictionary):
	var b:=_book(d)
	var count:=0
	for j in d.jobs:count+=int(j.ready)
	b.ready=maxi(b.ready,count)

static func rent(d:Dictionary):
	var b:=_book(d)
	if Supply.tab(d)==0:b.reserve=maxi(b.reserve,d.cents)

static func finish_week(d:Dictionary):
	# Rent can be paid early on Sunday. Even after the door closes, Kit
	# accepts rush orders until the player chooses to start Monday.
	var week:Dictionary=d.last_week
	if week.bills==Route.BILL and Route.paid_repair(week) and week.rush==0:
		_book(d).flags.patient=true

static func paid(d:Dictionary,j:Dictionary,slip:Dictionary):
	var b:=_book(d)
	var flags:Dictionary=b.flags
	var r:Dictionary=j.repair
	var c:Dictionary=r.casefile
	var v:int=c.variant
	if v in [1,4,6] and c.before.has("load"):flags.load=true
	if c.before.values().has(false) and c.before.values().has(true):flags.contrast=true
	if Rewards.precise(c):flags.precise=true
	if v in [3,5] and c.before.has("path"):flags.link=true
	if v in [5,6]:flags.double=true
	if not c.get("ideas",{}).get("memo","").strip_edges().is_empty():flags.memo=true
	if Rewards.proof(r):flags.proof=true
	if r.get("seam_run",false):flags.seam=true
	if c.automation:flags.robot=true
	else:
		if c.engineering and j.group>1 and slip.score==100:flags.perfect=true
		if j.kind=="pc" and v==0:flags.paste=true
		if v==7:flags.module=true
		if j.kind=="keyboard" and v==0:flags.key=true
		if c.engineering and v in [3,5] and r.get("micro",{}).get("verified",false):flags.micro=true
	if r.reopens>0 and slip.score>=95:flags.reopen=true
	if slip.regular:flags.regular=true
	b.streak=b.streak+1 if slip.score>=95 and not slip.late else 0
	b.best=maxi(b.best,b.streak)
	b.busy=maxi(b.busy,d.books.paid-d.day_start.paid)
	if j.serial in b.waiting:
		b.waiting.erase(j.serial)
		flags.pair=true
	else:
		for other in d.jobs:
			if other.serial!=j.serial and other.group==j.group and other.name==j.name:
				b.waiting.append(other.serial)
				break

static func progress(d:Dictionary)->Dictionary:
	# Return absolute counters. The player profile only ever records a higher
	# value, including when an earlier backup or a different career is opened.
	var b:Dictionary=d.skill.get("merits",{})
	var h:Dictionary=d.home
	var data:Dictionary={}
	for k in b.get("flags",{}):data[k]=1
	var causes:={}
	var most:=0
	for recipe in d.skill.mastered:
		var kind:=String(recipe).get_slice("-",0)
		causes[kind]=causes.get(kind,0)+1
		most=maxi(most,causes[kind])
	var docks:={}
	for k in d.counts:docks[Catalog.TESTER[k]]=true
	var owned:=0
	for k in Catalog.TESTER_NAME:
		if k!="inputs" and d.gear.has(k):owned+=1
	var letters:=0
	for n in d.skill.visits.values():letters=maxi(letters,n)
	var weeks:=floori(float(d.paid_through)/Route.WEEK)
	data.merge({
		"causes":most,"testers":docks.size(),"first":int(d.books.paid>0),
		"streak":b.get("best",0),"models":d.counts.size(),
		"rental":int(d.books.hire>0),"driver":int(d.powered),"own":owned,
		"lens":int(d.gear.has("lens")),"restore":int(h.tier>=1),"precision":int(h.tier>=2),
		"cycle":int(d.skill.cycles>0),"future":int(h.tier>=3),"level":Workshop.level(d),
		"brew":int(h.brews>0),"plants":h.watered.values().count(d.day),
		"radio":b.get("tracks",{}).size(),"pin":int(not d.skill.get("postcard",{}).is_empty()),
		"neighbors":d.skill.visits.size(),"letters":letters,
		"bonus":int(d.skill.get("bonuses",{}).get("total",0)>0),
		"shelf":b.get("ready",0),"day":b.get("busy",0),
		"tips":floori(float(d.books.tips)/100.),"reserve":floori(float(b.get("reserve",0))/100.),
		"rent":int(weeks>0),"profit":int(d.designs.week>0),
		"plans":Design.accepted(d),"month":weeks})
	return data

static func valid(d:Dictionary)->bool:
	if not d.skill.has("merits"):return true
	if not d.skill.merits is Dictionary:return false
	var b:Dictionary=d.skill.merits
	if b.size()!=8 or not b.get("flags") is Dictionary or not b.get("tracks") is Dictionary or not b.get("waiting") is Array:return false
	for k in b.flags:
		if k not in FLAGS or not b.flags[k] is bool or not b.flags[k]:return false
	for k in b.tracks:
		if not k is int or k<0 or k>=25 or not b.tracks[k] is bool or not b.tracks[k]:return false
	if b.waiting.size()>d.jobs.size() or b.waiting.size()>d.books.paid:return false
	for id in b.waiting:
		if not id is int or b.waiting.count(id)!=1 or not Workshop.find_job(d,id):return false
	for key in ["streak","best","ready","busy","reserve"]:
		if not b.get(key) is int or b[key]<0 or b[key]>1000000000000:return false
	if b.streak>b.best or b.best>d.books.paid-d.books.late or b.busy>d.books.paid:return false
	if b.ready>Route.BAYS or b.ready>=d.serial:return false
	if (b.reserve or b.flags.has("patient")) and d.paid_through==0:return false
	if b.flags.has("driver") and not d.gear.has("driver"):return false
	if b.flags.has("pair") and d.books.paid<2:return false
	if b.flags.has("robot") and (not d.skill.cycles or d.home.tier<3):return false
	if not d.tech and (b.flags.has("perfect") or b.flags.has("micro") or b.flags.has("precise")):return false
	return true
