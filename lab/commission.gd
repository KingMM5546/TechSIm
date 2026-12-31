extends RefCounted
## The customer supplies a parts budget. Our shop sells a validated design.
## Only the design fee changes cash. Every measurement is reproducible from
## the six saved part indices and the same simulated workload.
const Parts=preload("res://lab/parts.gd")
const BRIEFS := [
	{"title":"The sound booth","model":"Hush","owner":"June","work":"I record narration at home. The mic hears every fan.",
		"noise":280,"pace":76,"temp":80,"budget":8600,"demand":4},
	{"title":"The study group","model":"Folio","owner":"Jo","work":"We share a small desk. We need fast apps at a fair price.",
		"noise":330,"pace":112,"temp":75,"budget":10500,"demand":5},
	{"title":"The edit suite","model":"Reel","owner":"Kit","work":"Long exports slow down my current rig. I need steady speed.",
		"noise":290,"pace":146,"temp":65,"budget":11750,"demand":3}
]
const TESTS=["heat","noise","speed"]
const FEES=[2200,3150,4600]

static func fresh(i:int)->Dictionary:
	return {"draft":{"brief":i,"finish":[0,2,1][i],"parts":Parts.STARTERS[i].duplicate()},
		"measured":[],"baseline":{},"submitted":false}

static func full(record0:Dictionary)->bool:
	return record0.measured.size()==TESTS.size() and TESTS.all(func(t):return t in record0.measured)

static func blocked(record0:Dictionary)->String:
	if record0.submitted:return "This design is on file."
	var errors:=Parts.conflicts(record0.draft.parts)
	return errors[0][2] if errors else ""

static func choose(r:Dictionary,slot:int,index:int)->bool:
	if r.submitted or slot<0 or slot>=Parts.MENU.size():return false
	if index<0 or index>=Parts.MENU[slot].size() or r.draft.parts[slot]==index:return false
	if full(r) and not r.baseline:pin(r)
	r.draft.parts[slot]=index
	r.measured.clear()
	return true

static func paint(r:Dictionary,finish:int)->bool:
	if r.submitted or finish not in range(Parts.FINISHES.size()) or r.draft.finish==finish:return false
	r.draft.finish=finish
	return true

static func record(r:Dictionary,id:String)->bool:
	if id not in TESTS or blocked(r):return false
	if not id in r.measured:r.measured.append(id)
	return true

static func pin(r:Dictionary)->bool:
	if not full(r) or blocked(r):return false
	r.baseline=r.draft.duplicate(true)
	return true

static func restore(r:Dictionary)->bool:
	if r.submitted or not r.baseline:return false
	var previous:Dictionary=r.baseline.duplicate(true)
	if full(r):r.baseline=r.draft.duplicate(true)
	r.draft=previous
	r.measured=TESTS.duplicate()
	return true

static func reset(r:Dictionary)->bool:
	if r.submitted:return false
	if full(r) and not r.baseline:pin(r)
	r.draft=fresh(r.draft.brief).draft
	r.measured=[]
	return true

static func missing(r:Dictionary)->String:
	var reason:=blocked(r)
	if reason:return reason
	var p:Array=r.draft.parts
	var b:Dictionary=BRIEFS[r.draft.brief]
	if Parts.cost(p)>b.budget:return "The parts exceed this customer’s budget."
	if not full(r):return "Run all three tests on this revision."
	var issues:=Parts.misses(Parts.measure(p),b)
	if issues:return "Outside the brief   /   "+", ".join(issues)
	return ""

static func valid(r:Variant,i:int)->bool:
	if not r is Dictionary or r.size()!=4 or not r.get("submitted") is bool:return false
	if not Parts.valid_design(r.get("draft")) or r.draft.brief!=i:return false
	if not r.get("measured") is Array or r.measured.size()>3 or not r.get("baseline") is Dictionary:return false
	for id in r.measured:
		if not id is String or id not in TESTS or r.measured.count(id)!=1:return false
	if r.measured and Parts.conflicts(r.draft.parts):return false
	if r.baseline:
		if not Parts.valid_design(r.baseline) or r.baseline.brief!=i or Parts.conflicts(r.baseline.parts):return false
	if r.submitted:
		var temp:Dictionary=r.duplicate(true)
		temp.submitted=false
		if missing(temp):return false
	return true
