extends RefCounted
## A visit can contain two devices. A claim, repair and payment always refer
## to an individual ticket. Never use a person's name as a job identifier.
const Catalog = preload("res://shop/catalog.gd")
const Book = preload("res://bench/casebook.gd")
const INTRO = [
	["pad",0],["mouse",0],["pad",1],["keyboard",0],["radio",2],
	["console",0],["console",3],["pc",0],["player",4],["router",0],
	["arcade",7],["camera",0],["tv",0],["speaker",0],["handheld",7],
	["phone",0],["tablet",4],["laptop",0],["reader",0],["synth",0],
	["mini",0],["gpu",0],["pad",7],["keyboard",5],["mouse",6]
]
const SHORT:={
	"pad":"Input drops","mouse":"Clicks missed","keyboard":"Keys missed","console":"Random resets",
	"pc":"Freezing","radio":"Station drops","player":"Stops playing","router":"Wi-Fi drops",
	"arcade":"Inputs freeze","camera":"Blank frames","tv":"Screen blinks","speaker":"Sound cuts out",
	"handheld":"Input lag","phone":"Connection lost","tablet":"Pen cuts out","laptop":"Freezing",
	"reader":"Slow pages","synth":"Notes cut out","mini":"Boot loop","gpu":"Black frames"
}
const NO_FEED:={
	"pad":"No power","mouse":"No lights","keyboard":"Won’t wake","console":"Won’t start",
	"pc":"Won’t boot","radio":"No sound","player":"Won’t play","router":"No Wi-Fi",
	"arcade":"Frozen controls","camera":"No preview","tv":"Black screen","speaker":"No sound",
	"handheld":"No input","phone":"No connection","tablet":"Pen silent","laptop":"Won’t boot",
	"reader":"Blank screen","synth":"Silent keys","mini":"No startup","gpu":"No picture"
}
const DETAILS:={
	"pad":"Both sticks stop responding right in the middle of a game.",
	"mouse":"I click and nothing happens. Then it all catches up at once.",
	"keyboard":"A whole bunch of letters disappear when I type fast.",
	"console":"It cuts back to the startup screen just as a level loads.",
	"pc":"Everything freezes as soon as I start editing video.",
	"radio":"It picks up my station, then it drops out and comes back.",
	"player":"It starts playing, but the tape stops midway through a song.",
	"router":"Everyone gets kicked off as soon as I start streaming.",
	"arcade":"The buttons quit halfway through a round. Then they work again.",
	"camera":"Every other shot comes out black. I thought it was my thumb.",
	"tv":"The picture blinks out every few minutes. It's getting worse.",
	"speaker":"I turn it up and it goes quiet. Happens with every song.",
	"handheld":"Everything lags when I use both sticks at once.",
	"phone":"It connects, then drops the second I try to send a picture.",
	"tablet":"My pen stops halfway through a stroke. It started yesterday.",
	"laptop":"The whole thing locks up when I open my photos.",
	"reader":"Sometimes I tap for the next page and wait forever.",
	"synth":"Notes go missing when I play a chord. Not always the same ones.",
	"mini":"It gets to the logo, then it starts over. All morning.",
	"gpu":"One minute it's fine, next minute I lose the picture entirely."
}
const SILENT:={
	"inputs":"It won’t respond at all. I tried a different cable yesterday.",
	"signal":"There’s no connection. Even right next to it, I get nothing.",
	"display":"Nothing comes through on the screen. It worked fine on Friday.",
	"thermal":"I get nothing when I start it up. I haven’t opened it.",
	"audio":"It’s completely silent. I tried all the knobs twice."
}
static func variant(v:Dictionary)->int:
	return v.get("variant",v.get("repair",{}).get("casefile",{}).get("variant",0))

static func symptom(v:Dictionary)->String:
	var n:=variant(v)
	if n==7: return Book.Modules.DATA[v.kind][Book.Modules.SYMPTOM]
	if n==0: return Catalog.FAULT[v.kind]
	return NO_FEED[v.kind] if n in [2,3,5] else SHORT[v.kind]

static func complaint(v:Dictionary,base:String)->String:
	var n:=variant(v)
	if n==7: return Book.Modules.DATA[v.kind][Book.Modules.QUOTE]
	if n==0: return base
	if n not in [2,3,5]: return DETAILS[v.kind]
	if v.kind=="pad": return "It’s completely dead. The light won’t come on, even after charging."
	if v.kind=="radio": return "I turned the volume all the way up. Not even a little static."
	if v.kind=="tablet": return "The picture’s fine. My pen doesn’t leave a single mark."
	if v.kind=="gpu": return "My screen says it can’t find a signal. The other card works."
	return SILENT[Catalog.TESTER[v.kind]]

static func profile(d:Dictionary,i:int,roll:RandomNumberGenerator,which:int,earlier:Dictionary)->Dictionary:
	var kind:String
	var variant_id:int
	if i<INTRO.size():
		kind=INTRO[i][0]
		variant_id=INTRO[i][1]
	else:
		var pool:=Catalog.MODEL.keys()
		if which==0: pool=["mouse","pad","arcade","keyboard","handheld"]
		kind=pool[roll.randi_range(0,pool.size()-1)]
		if earlier and roll.randf()<.37: kind=earlier.kind
		var draw:=roll.randf()
		if draw<.3:variant_id=0
		elif draw<.53:variant_id=7
		else:variant_id=roll.randi_range(1,6 if d.books.paid>=6 or d.day>=6 else 4)
		if earlier and kind==earlier.kind and roll.randf()<.25: variant_id=earlier.variant
	return {"kind":kind,"variant":variant_id,"same":i==0 or i%5==3 or d.day%7==0}

static func from_door(d:Dictionary)->Array:
	var occupied:={}
	var slots:int=5-d.jobs.size()
	for j in d.jobs:
		occupied[j.name]=true
		if j.ready and j.collect_on<=d.day: slots+=1
	slots=mini(slots,[5,5,5,5,3,5,4][(d.day-1)%7])
	var roll:=RandomNumberGenerator.new()
	roll.seed=d.seed_value+d.day*3541
	var start:int=d.cursor
	var visits:=[]
	var used:=0
	var clock:=2.
	while used<slots:
		var i:=start+used
		var p:int=visits.size() if d.day==1 else roll.randi_range(0,14)
		while occupied.has(Catalog.NEIGHBORS[p]): p=(p+1)%15
		var person:String=Catalog.NEIGHBORS[p]
		occupied[person]=true
		var v:=profile(d,i,roll,used,{})
		v.merge({"name":person,"at":clock,"extra":{},"group":i+1})
		used+=1
		var pair:bool=i in [1,5] or (i>=10 and roll.randf()<.35)
		if pair and used<slots:
			v.extra=profile(d,i+1,roll,used,v)
			v.extra.merge({"name":person,"group":i+1})
			used+=1
		clock+=roll.randf_range(9.,18.) if d.day>1 else 9.
		visits.append(v)
	return visits

static func flatten(d:Dictionary,limit:int)->Array:
	var rows:=[]
	for i in d.queue.size():
		var v:Dictionary=d.visits[i]
		if rows.size()<limit: rows.append(v)
		if v.get("extra",{}) and rows.size()<limit: rows.append(v.extra)
	return rows

static func reserved(d:Dictionary,j:Dictionary)->bool:
	for other in d.jobs:
		if other.name==j.name and other.serial!=j.serial and other.arrival>=0: return true
	return false

static func count(visits:Array)->int:
	var total:=visits.size()
	for v in visits:
		if v.get("extra",{}): total+=1
	return total

