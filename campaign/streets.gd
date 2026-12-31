extends RefCounted
## A month on Pine Street. The first lesson is intentional. Everything that
## follows is drawn from the run, calendar and existing claims. No global
## randomness is consumed when a player previews the next day's business.
const Catalog=preload("res://shop/catalog.gd")
const FESTIVALS=[
	["Game night","The arcade needs a few more seats for doubles.",["pad","arcade","handheld"],1000],
	["School fair","The computer club is rebuilding the lab.",["keyboard","laptop","mouse","mini"],1200],
	["Record exchange","The stalls need their listening stations back.",["player","radio","speaker"],1400],
	["Street portraits","The photo walk has a print show on Friday.",["camera","tablet","phone"],1400],
	["Pocket library","Readers and drawing tablets are going on loan.",["reader","tablet","handheld"],1400],
	["Screen on the green","The park crew is setting up an outdoor cinema.",["tv","speaker","router","mini"],1700],
	["Open mic","The café has four acts sharing one soundcheck.",["synth","speaker","pc","player"],1500],
	["After-school league","The finals are live at the youth centre.",["console","gpu","pc","keyboard"],1700],
	["Repair café","The back table needs small, sturdy spares.",["mouse","pad","keyboard"],1000],
	["Local airwaves","The radio club is taking requests on the road.",["radio","router","phone"],1200]
]
const START=["pad","mouse","keyboard","arcade","handheld"]

static func random_stream(seed_value:int,sequence:int,channel:int)->RandomNumberGenerator:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([seed_value,sequence,channel,"Pine & Third"])
	return rng

static func festival(d:Dictionary,day:=0)->int:
	var n:int=maxi(1,d.day if day==0 else day)
	# Permute ten events without repeating a subject in the same cycle.
	var cycle:=floori((n-1)/10.)
	var k:=(n-1)%10
	var roll:=random_stream(d.seed_value,cycle,714)
	var start:=roll.randi_range(0,9)
	var step:int=[1,3,7,9][roll.randi_range(0,3)]
	return (start+step*k)%10

static func grant(d:Dictionary,j:Dictionary)->int:
	if not d.has("career") or j.get("group",0)<=1:return 0
	var info:Array=FESTIVALS[festival(d,j.day)]
	return int(info[3]) if j.kind in info[2] else 0

static func pledge(d:Dictionary,v:Dictionary)->int:
	if not d.has("career") or v.get("group",0)<=1:return 0
	var ev:Array=FESTIVALS[festival(d)]
	return int(ev[3]) if v.kind in ev[2] else 0

static func featured(d:Dictionary,j:Dictionary,slip:Dictionary)->int:
	if not d.has("career") or slip.late or slip.automated or slip.score<90:return 0
	return grant(d,j)

static func _choose(d:Dictionary,roll:RandomNumberGenerator,pool:Array,known:Dictionary)->String:
	# Favour devices the player hasn't seen, while leaving room for repeats.
	var original:=roll.randf()<.66
	var options:=[]
	for a in pool:
		if a in known: continue
		if not original or not d.counts.has(a):options.append(a)
	if options.is_empty():options=pool.filter(func(a):return a not in known)
	if options.is_empty():options=pool
	return options[roll.randi_range(0,options.size()-1)]

static func _fault(d:Dictionary,roll:RandomNumberGenerator,i:int,kind:String)->int:
	var learned:int=d.books.paid
	var basic:=i<4 and learned<2
	var high:bool=learned>=8 or d.day>=6
	var pool:Array=[0,0,0,7,7,1,2] if basic else [0,0,0,1,2,3,4,7,7]
	if high:pool.append_array([3,4,5,6,5,6] if d.tech else [5,6])
	if d.skill.mastered and roll.randf()<.45:
		var new_faults:=pool.filter(func(f):return kind+"-"+str(f) not in d.skill.mastered)
		if new_faults:pool=new_faults
	return pool[roll.randi_range(0,pool.size()-1)]

static func _profile(d:Dictionary,roll:RandomNumberGenerator,known:Dictionary,earlier:Dictionary,i:int,priority:int)->Dictionary:
	if i==0:return {"kind":"pad","variant":0,"same":true}
	var kind:String
	var pool:=Catalog.MODEL.keys()
	if priority==1:
		pool=START
	elif priority==2:
		pool=FESTIVALS[festival(d)][2]
	elif earlier and roll.randf()<.44:
		pool=[earlier.kind]
	elif d.books.paid<4 and roll.randf()<.55:
		pool=START+["radio","console","player"]
	kind=_choose(d,roll,pool,known)
	var variant:=_fault(d,roll,i,kind)
	if earlier and kind==earlier.kind and roll.randf()<.2:variant=earlier.variant
	return {"kind":kind,"variant":variant,"same":d.day%7==0 or roll.randf()<.27}

# Give unlearned original repairs another chance after the first week.
# Each world has its own 20-day order. This stream can't consume customer
# rolls or change what's already on the schedule for a saved day.
static func rotation_model(d:Dictionary)->String:
	var models:=Catalog.MODEL.keys()
	var rng:=random_stream(d.seed_value,0,13889)
	for k in range(models.size()-1,0,-1):
		var r:=rng.randi_range(0,k)
		var old:String=models[r]
		models[r]=models[k]
		models[k]=old
	return models[(d.day-8)%models.size()]

static func originals(d:Dictionary,rows:Array)->bool:
	# Apply after drawing visits. The event, pair count, names, promises,
	# scripted lessons, clock and RNG for the rest of the shift are unchanged.
	if d.day<8 or d.cursor<3 or (d.career.get("auto",false) and d.career.get("counter",false)):return false
	var kind:=rotation_model(d)
	# A base ticket records a lesson under its model key at any passing mark.
	# The garage arms require prior hand training. Staff do not record lessons.
	if d.skill.get("completed",{}).has(kind):return false
	for j in d.jobs:
		if j.kind==kind and j.get("repair",{}).get("casefile",{}).get("variant",j.get("variant",-1))==0:return false
	var target:={}
	var rank:=-1
	var position:=0
	for visit in rows:
		for item in [visit,visit.extra]:
			if not item:continue
			position+=1
			if item.kind==kind and item.variant==0:return false
			if position<=2:continue
			# Prefer the same device or an already familiar, unsponsored ticket.
			var priority:=4*int(item.kind==kind)+2*int(not pledge(d,item))+int(d.counts.has(item.kind))
			if priority>=rank:
				target=item
				rank=priority
	if not target:return false
	target.kind=kind
	target.variant=0
	return true

static func arrive(d:Dictionary)->Array:
	var people:={}
	var known:={}
	var slots:int=5-d.jobs.size()
	for j in d.jobs:
		people[j.name]=true
		known[j.kind]=true
		if j.ready and j.collect_on<=d.day:slots+=1
	var roll:=random_stream(d.seed_value,d.day,471)
	# The starter ticket and one other input-dock model make sure a new
	# owner can always earn enough to get their next instrument.
	if d.day>1:slots=mini(slots,roll.randi_range(3,5))
	var rows:=[]
	var used:=0
	var at:=2. if d.cursor==0 else roll.randf_range(1.9,5.1)
	while used<slots:
		var i:int=d.cursor+used
		var name_id:=0 if i==0 else roll.randi_range(0,14)
		while people.has(Catalog.NEIGHBORS[name_id]):
			name_id=(name_id+1)%15
		var customer:String=Catalog.NEIGHBORS[name_id]
		people[customer]=true
		var pair:=i>0 and used+1<slots and (i==1 or roll.randf()<.37)
		var visit:={}
		for side in (2 if pair else 1):
			var index:int=d.cursor+used
			var priority:=0
			if index==1 or (not used and d.books.paid<6):priority=1
			elif index==2 or (d.day>1 and used==1):priority=2
			var order:=_profile(d,roll,known,visit,index,priority)
			known[order.kind]=true
			order.merge({"name":customer,"group":i+1})
			if side==0:
				visit=order
				visit.merge({"at":at,"extra":{}})
			else:visit.extra=order
			used+=1
		rows.append(visit)
		at+=roll.randf_range(9.0,18.0) if d.day>1 else roll.randf_range(8.5,12.75)
	originals(d,rows)
	return rows
