extends RefCounted
## Fictional compact-PC families, designed for playtesting. The same virtual
## 15-minute workload and 23 C inlet apply to every revision. All tradeoffs
## here are tunable game rules, not engineering or safety recommendations.

const BRIEFS := [
	{"title":"The sound booth","model":"Hush","owner":"June","work":"I record narration at home. The mic hears every fan.",
		"noise":280,"pace":76,"temp":80,"budget":15000,"demand":4},
	{"title":"The study group","model":"Folio","owner":"Ari","work":"We share a small desk. We need fast apps at a fair price.",
		"noise":370,"pace":97,"temp":83,"budget":13500,"demand":5},
	{"title":"The edit suite","model":"Reel","owner":"Kit","work":"Long exports slow down my current rig. I need steady speed.",
		"noise":340,"pace":146,"temp":79,"budget":19500,"demand":3}
]
const STARTERS := [
	[0,0,0,0,0,0], [1,0,1,0,1,1], [3,2,2,2,3,2]
]
const FINISHES := ["196553","b85532","356782","e3b85d","836375"]
const PAINT := ["Pine","Clay","Lake","Honey","Plum"]
const CATEGORIES := ["Processor","Mainboard","Memory","Enclosure","Power supply","CPU cooler"]
const LESSONS := [
	"More speed draws more power. Match the socket to the board.",
	"Check socket, RAM generation, board size and power plug.",
	"Match the board’s memory type. Larger kits speed up long jobs.",
	"Allow space for the board, supply and cooler. Vents affect heat.",
	"Match the plug and case. Leave 25% above the load estimate.",
	"A larger fan can spin more slowly. Check the lid clearance."
]
# Memory family, CPU socket, PSU plug and physical envelopes are explicit.
# Heatsink resistance in centi-degrees/W. Noise figures in tenths of a dB.
const CPUS := [
	{"name":"Fern 4","cost":2200,"socket":"A","w":48,"pace":78},
	{"name":"Fern 6","cost":2775,"socket":"A","w":74,"pace":101},
	{"name":"Larch 6","cost":3350,"socket":"B","w":70,"pace":122},
	{"name":"Larch 8","cost":3990,"socket":"B","w":106,"pace":153},
]
const BOARDS := [
	{"name":"Moss 17","cost":1425,"socket":"A","size":17,"ram":4,"pin":4,"w":15},
	{"name":"Moss 24","cost":1560,"socket":"A","size":24,"ram":4,"pin":8,"w":19},
	{"name":"Sage 17","cost":2075,"socket":"B","size":17,"ram":5,"pin":8,"w":17},
	{"name":"Sage 24","cost":2250,"socket":"B","size":24,"ram":5,"pin":8,"w":21},
]
const MEMORY := [
	{"name":"Reed 8","cost":750,"ram":4,"gb":8,"w":4,"pace":0},
	{"name":"Reed 16","cost":1050,"ram":4,"gb":16,"w":6,"pace":4},
	{"name":"Rush 16","cost":1160,"ram":5,"gb":16,"w":6,"pace":5},
	{"name":"Rush 32","cost":1490,"ram":5,"gb":32,"w":8,"pace":14},
]
const CASES := [
	{"name":"Parcel","cost":1000,"size":17,"height":104,"psu":"SFX","air":108,"noise":-7,"w":2},
	{"name":"Terrace","cost":1260,"size":24,"height":145,"psu":"ATX","air":100,"noise":-2,"w":3},
	{"name":"Louver","cost":1425,"size":17,"height":150,"psu":"SFX","air":92,"noise":3,"w":4},
	{"name":"Atrium","cost":1675,"size":24,"height":164,"psu":"ATX","air":87,"noise":7,"w":5},
]
const SUPPLIES := [
	{"name":"Brook 125","cost":825,"psu":"SFX","pin":4,"capacity":125,"noise":7},
	{"name":"Brook 185","cost":1175,"psu":"SFX","pin":8,"capacity":185,"noise":0},
	{"name":"Lake 250","cost":1275,"psu":"ATX","pin":8,"capacity":250,"noise":-3},
	{"name":"Lake 225","cost":1550,"psu":"SFX","pin":8,"capacity":225,"noise":-6},
]
const COOLERS := [
	{"name":"Bud 55","cost":625,"height":55,"thermal":78,"noise":345,"w":2},
	{"name":"Bloom 92","cost":915,"height":92,"thermal":56,"noise":259,"w":3},
	{"name":"Cedar 137","cost":1140,"height":137,"thermal":40,"noise":222,"w":4},
	{"name":"Cedar 156","cost":1390,"height":156,"thermal":33,"noise":192,"w":5},
]
const MENU := [CPUS, BOARDS, MEMORY, CASES, SUPPLIES, COOLERS]
const DRIVE_LOAD := 9
const SAMPLE_FEE := 550
const HAND_FEE := 800
const CELL_FEE := 300
const THERMAL_LIMIT := 91

static func valid_design(draft:Variant) -> bool:
	if not draft is Dictionary or draft.size()!=3: return false
	if not draft.get("brief") is int or draft.brief<0 or draft.brief>=BRIEFS.size(): return false
	if not draft.get("finish") is int or draft.finish<0 or draft.finish>=FINISHES.size(): return false
	if not draft.get("parts") is Array or draft.parts.size()!=MENU.size(): return false
	for i in MENU.size():
		if not draft.parts[i] is int or draft.parts[i]<0 or draft.parts[i]>=MENU[i].size(): return false
	return true

static func info(slot:int,index:int) -> String:
	var p:Dictionary=MENU[slot][index]
	match slot:
		0: return "%s socket   /   %d W   /   %d pts" % [p.socket,p.w,p.pace]
		1: return "%s socket   /   %d cm   /   DDR%d   /   %d pin" % [p.socket,p.size,p.ram,p.pin]
		2: return "DDR%d   /   %d GB   /   +%d pts" % [p.ram,p.gb,p.pace]
		3: return "%d cm board   /   %s   /   %d mm lid" % [p.size,p.psu,p.height]
		4: return "%s   /   %d W   /   %s pin" % [p.psu,p.capacity,"4+4" if p.pin==8 else "4"]
		5: return "%d mm   /   %.1f dB base   /   %s" % [p.height,p.noise*.1,"Tower" if p.height>100 else "Low profile"]
	return ""

static func cost(parts:Array) -> int:
	var total:=0
	for i in MENU.size(): total+=int(MENU[i][parts[i]].cost)
	return total

static func load_watts(parts:Array) -> int:
	var watts:=DRIVE_LOAD
	for i in [0,1,2,3,5]: watts+=int(MENU[i][parts[i]].w)
	return watts

static func minimum_watts(parts:Array) -> int:
	return ceili(load_watts(parts)*1.25)

# A draft may be temporarily incompatible. Report both sides of each mismatch
# so the user can resolve it from either component picker.
static func conflicts(parts:Array) -> Array:
	var cpu:Dictionary=CPUS[parts[0]]
	var board:Dictionary=BOARDS[parts[1]]
	var ram:Dictionary=MEMORY[parts[2]]
	var shell:Dictionary=CASES[parts[3]]
	var supply:Dictionary=SUPPLIES[parts[4]]
	var cooler:Dictionary=COOLERS[parts[5]]
	var problems:=[]
	if cpu.socket!=board.socket:
		problems.append([0,1,"Socket mismatch. %s needs socket %s." % [cpu.name,cpu.socket]])
	if ram.ram!=board.ram:
		problems.append([1,2,"%s takes DDR%d memory." % [board.name,board.ram]])
	if board.size>shell.size:
		problems.append([1,3,"%s fits boards up to %d cm." % [shell.name,shell.size]])
	if supply.pin<board.pin:
		problems.append([1,4,"%s needs an %d-pin power plug." % [board.name,board.pin]])
	if supply.psu!=shell.psu:
		problems.append([3,4,"%s takes an %s supply." % [shell.name,shell.psu]])
	if cooler.height>shell.height:
		problems.append([3,5,"The lid clears %d mm. This cooler is %d mm." % [shell.height,cooler.height]])
	var watts:=minimum_watts(parts)
	if supply.capacity<watts:
		problems.append([0,4,"%d W load. Choose at least %d W with headroom." % [load_watts(parts),watts]])
	return problems

# Simulated acoustic and sustained load readings. Draw sample curves from
# these same endpoints so a later visit cannot reroll a failure.
static func measure(parts:Array) -> Dictionary:
	var cpu:Dictionary=CPUS[parts[0]]
	var ram:Dictionary=MEMORY[parts[2]]
	var shell:Dictionary=CASES[parts[3]]
	var supply:Dictionary=SUPPLIES[parts[4]]
	var fan:Dictionary=COOLERS[parts[5]]
	var load:=load_watts(parts)
	var temp:=23+roundi(cpu.w*fan.thermal*shell.air*.0001+(load-cpu.w)*.09)
	var noise:=int(fan.noise+shell.noise+supply.noise)+roundi((cpu.w-48)*1.35)+maxi(0,temp-78)*2
	var pace:=maxi(25,int(cpu.pace+ram.pace)-maxi(0,temp-78)*2)
	return {"noise":noise,"temp":temp,"pace":pace,"load":load}

static func misses(test:Dictionary,brief:Dictionary) -> Array:
	var out:=[]
	if test.noise>brief.noise: out.append("noise")
	if test.pace<brief.pace: out.append("speed")
	if test.temp>brief.temp: out.append("heat")
	return out

static func advice(test:Dictionary,brief:Dictionary) -> String:
	if test.temp>=THERMAL_LIMIT: return "Thermal cutoff. Improve cooling before making a batch."
	if test.temp>brief.temp: return "Too warm. Try a vented case or a larger cooler."
	if test.noise>brief.noise: return "Too loud. Try a larger cooler or a lower-power processor."
	if test.pace<brief.pace: return "Below speed target. Check memory, processor and heat."
	return "All targets met. Set the price and build a pilot batch."

