extends RefCounted
const Bindings=preload("res://ui/bindings.gd")
## Device-specific service sequences for the isolated, low-voltage game fixture.
## The model is a projection of these steps. Only successful releases advance
## work. A replacement stays fitted and paid for across inspection and rework.
const Devices = preload("res://shop/new_devices.gd")
const Catalog = preload("res://shop/catalog.gd")
const Teardown = preload("res://bench/teardown.gd")
const Repair = preload("res://bench/repair.gd")
const TOOL = {"hand":"empty hand  [Space]","pick":"nylon pick  [2]","tweezers":"tweezers  [3]",
	"driver":"driver  [1]","meter":"test probes  [4]","swab":"cleaning swab  [B]",
	"paste":"thermal paste  [B]","ribbon":"T22 display flex  [B]","tape":"insulating tape  [B]"}
const CHECKS = ["load","signal"]
# Fitted pass units shared with the workshop and service cell. The hand
# bench converts a completed surface mask to one pass, never mouse pixels.
const SWAB_PASS:=24.
const NAMES = {"power":"Power button","isolate":"Service dock switch","rear":"Service panel",
	"cover":"Parked panel","inside":"Mainboard","fault":"Fault log","load":"Load test","signal":"Signal test",
	"fan_out":"Fan plug","fan_in":"Loose fan plug","jack":"Fan header","cooler":"Heatsink",
	"lift":"Fan assembly","refit":"Parked fan","lint":"Blocked fin stack","old":"Dried compound","die":"CPU lid",
	"strip":"Old tape","top":"Upper ZIF lock","bottom":"Lower ZIF lock","damaged":"Creased flex",
	"path":"Panel connector","lock1":"Lower ZIF lock","lock0":"Upper ZIF lock","tape":"Flex anchor",
	"probe":"Fan test pads"}
static var FAULT = {"console":"Cooling fault   /   89 °C   •   Airflow restricted",
	"pc":"CPU warning   /   96 °C   •   Fan detected","tv":"Audio present   /   Panel link intermittent"}.merged(Devices.DIAGNOSIS)
static var INSPECTION = {"console":"Fan reconnected. Air path clear.","pc":"Cooler seated. Contact restored.","tv":"Flex secured. Locks closed."}.merged(Devices.INSPECTION)
static var TEST_NAMES = {"console":["Thermal soak","HDMI output"],"pc":["CPU load","POST / memory"],"tv":["Panel uniformity","Picture / audio"]}.merged(Devices.TEST_NAMES)
static var PASS = {"console":["Steady at 64 °C   /   1,480 rpm","1080p   /   60 Hz   •   Signal stable"],
	"pc":["Steady at 61 °C   /   1,220 rpm","POST passed   /   32 GB detected"],
	"tv":["Uniform backlight   /   RGB channels pass","1080p   /   Both speakers pass"]}.merged(Devices.PASS)
static var GRADE = {"console":["Cooling system","Air path"],"pc":["CPU contact","Cooler mount"],"tv":["Display link","Cable retention"]}.merged(Devices.GRADE)
# Each row binds a physical target to the tool, action and resulting observation.
static var STEPS = {
	"console":[
		["fan_out","tweezers","Disconnect the white fan plug","Fan isolated. The fan cassette is free."],
		["lift","hand","Lift the fan from its cradle","Lint is packed against the exhaust fins."],
		["lint","swab","Clear the exposed fins","Air path clear. One swab used."],
		["refit","hand","Return the fan from the parts rest","Cassette seated. Reconnect its lead."],
		["fan_in","tweezers","Seat the fan plug in the white header","Fan connected. The service panel can go back."]
	],
	"pc":[
		["fan_out","tweezers","Disconnect the CPU fan plug","Fan isolated. Release the cooler in a cross pattern."],
		["bolt0","driver","Back off the upper left cooler screw","Move diagonally to the lower right."],
		["bolt3","driver","Back off the lower right cooler screw","Move to the upper right."],
		["bolt1","driver","Back off the upper right cooler screw","Move diagonally to the lower left."],
		["bolt2","driver","Back off the lower left cooler screw","All four captive screws are free."],
		["lift","hand","Lift the cooler straight off the CPU","Dry compound. Clean the CPU lid before applying paste."],
		["old","swab","Wipe the old paste off the CPU","Contact surface clean. One swab used."],
		["die","paste","Dispense one dose at the center of the CPU","Compound applied. Refit the cooler."],
		["refit","hand","Refit the cooler from the parts rest","Cooler aligned. Tighten in a cross pattern."],
		["seat0","driver","Tighten the upper left cooler screw","Move diagonally to the lower right."],
		["seat3","driver","Tighten the lower right cooler screw","Move to the upper right."],
		["seat1","driver","Tighten the upper right cooler screw","Move diagonally to the lower left."],
		["seat2","driver","Tighten the lower left cooler screw","Mount secure. Reconnect its lead."],
		["fan_in","tweezers","Seat the CPU fan plug in the white header","CPU fan connected. Refit the service panel."]
	],
	"tv":[
		["strip","tweezers","Peel the amber tape from the panel flex","Anchor removed. The flex has a crease."],
		["top","pick","Lift the upper socket lock","Upper lock open."],
		["bottom","pick","Lift the lower socket lock","Both locks open. Lift by the blue stiffener."],
		["damaged","tweezers","Remove the creased display flex","Faulty flex removed. Fit a T22 replacement."],
		["path","ribbon","Fit the new flex to the upper connector","Both ends aligned. Latch the lower end first."],
		["lock1","pick","Close the lower socket lock","Lower lock closed."],
		["lock0","pick","Close the upper socket lock","Both ends secured. Anchor the flex."],
		["tape","tape","Secure the middle of the display flex","Anchor fitted. The panel can go back."]
	]
}.merged(Devices.STEPS)

static func fresh(kind:String)->Dictionary:
	if kind not in STEPS: return {}
	var r:=Repair.fresh()
	r.kind=kind
	r.step=0
	r.applied=false
	r.partial=false
	return r

static func done(r:Dictionary)->bool:
	return r.step==STEPS[r.kind].size()

static func current(r:Dictionary)->Array:
	return [] if done(r) else STEPS[r.kind][r.step]

static func completed(r:Dictionary,id:String)->bool:
	for i in r.step:
		if STEPS[r.kind][i][0]==id: return true
	return false

static func consumed(r:Dictionary)->Array:
	var used:=[]
	if Teardown.alternate(r): return used
	if r.has("kind") and r.kind in STEPS:
		for i in r.step:
			var key:String=STEPS[r.kind][i][1]
			if key in Catalog.ITEMS: used.append(key)
	return used

static func parked(r:Dictionary)->bool:
	return completed(r,"lift") and not completed(r,"refit")

static func drag_target(kind:String,id:String)->String:
	if id=="fan_in" and kind in ["pc","console"]: return "jack"
	return Devices.DRAG.get(kind,{}).get(id,"")

static func anchor_name(kind:String,id:String)->String:
	if id in Devices.ANCHORS.get(kind,{}): return Devices.ANCHORS[kind][id]
	if id.begins_with("bolt") or id.begins_with("seat"): return "Cooler screw "+str(int(id.right(1))+1)
	if id=="lift" and kind=="pc": return "CPU cooler"
	if id=="refit" and kind=="pc": return "Parked CPU cooler"
	if id in CHECKS: return TEST_NAMES[kind][CHECKS.find(id)]
	return NAMES.get(id,"")

static func valid(r:Dictionary)->bool:
	if r.get("kind") not in STEPS or not r.has_all(fresh(r.kind).keys()) or not Repair.Fasteners.valid(r): return false
	for key in ["tested","connected","routed","applied","partial"]:
		if not r[key] is bool: return false
	if not r.reopens is int or r.reopens<0 or not r.step is int or r.step<0 or r.step>STEPS[r.kind].size(): return false
	if not r.turns is Array or r.turns.size()!=4 or not r.checks is Array or r.removed!=[]: return false
	for n in r.turns:
		if not n is int or n<0 or n>2: return false
	for check in r.checks:
		if check not in CHECKS or r.checks.count(check)>1: return false
	if r.applied and r.stage!="test" or r.tested and not r.applied or r.checks and not r.tested: return false
	if r.partial and (r.stage!="inside" or done(r) or current(r)[1]!="driver"): return false
	if r.connected!=done(r) or r.routed!=done(r): return false
	if not Repair.Seam.valid(r) or not Teardown.valid(r): return false
	var skipped:bool=Teardown.enabled(r) and r.step==0 and not r.partial
	if Teardown.alternate(r) and r.step!=0 and not done(r): return false
	# An unresolved cover may be fastened and tested. After a failed test
	# reopening must allow the original service sequence to run from step 0.
	if r.reopens>0 and not done(r) and not Teardown.enabled(r): return false
	match r.stage:
		"diagnose","isolate": return r.step==0 and r.turns.count(2)==4
		"loosen": return r.step==0 or r.reopens>0
		"inside": return r.turns.count(0)==4
		"tighten": return (done(r) or skipped) and r.turns.count(2)!=4
		"test": return (done(r) or skipped) and r.turns.count(2)==4
	return false

static func front(r:Dictionary)->bool:
	return r.stage in ["diagnose","isolate","test"]

static func guide(r:Dictionary,tech:bool,stock:Dictionary)->String:
	match r.stage:
		"diagnose": return "Open Tests to reproduce the fault."
		"isolate": return "Disconnect power in Tests before opening."
		"inside":
			if done(r): return "Refit the parked panel with an empty hand."
			var s:=current(r)
			if s[1] in Catalog.ITEMS and stock.get(s[1],0)<1:
				return "Order "+Catalog.TITLE[s[1]].to_lower()+" at the yellow phone."
			var destination:=drag_target(r.kind,s[0])
			if tech and destination:
				return "Drag the %s to the %s."%[anchor_name(r.kind,s[0]).to_lower(),anchor_name(r.kind,destination).to_lower()]
			if tech and s[1]=="swab":
				return "Swipe over the "+anchor_name(r.kind,s[0]).to_lower()+" with a swab."
			return s[2]+"."
		"test":
			if not r.applied: return "Restore power in Tests."
			if not r.tested: return "Run the power check."
			for i in CHECKS.size():
				if CHECKS[i] not in r.checks: return "Run "+TEST_NAMES[r.kind][i]+" in Tests."
			return "All tests passed."
	return ""

static func apply(r:Dictionary,id:String,tool:String,tech:bool,powered:bool,end:String,arc:float,
		selected:int,stock:Dictionary,travel:=0.0,supply_guard:Callable=Callable(),bindings:Dictionary={})->Array:
	if id=="undo":
		if r.stage=="loosen" and r.reopens>0 and r.turns.count(2)<4:
			r.erase("seam")
			r.stage="tighten"
			return [true,"Refit the panel screws to retest."]
		if r.stage not in ["tighten","test"]: return [false,"Remove the service panel first."]
		if r.applied: return [false,"Switch off the service dock before reopening."]
		r.stage="loosen"
		r.reopens+=1
		return [true,"Fixture isolated. Loosen the service panel to inspect again."]
	if id in ["power","isolate","load","signal"]:
		if Teardown.enabled(r) and id!="isolate": return [false,"Run the instrument in Tests."]
		if tool!="hand": return [false,"Press %s to use an empty hand."%Bindings.label(bindings,KEY_SPACE)]
		if r.stage=="diagnose" and id=="power":
			r.stage="isolate"
			return [true,FAULT[r.kind]]
		if r.stage=="isolate" and id=="isolate":
			r.stage="loosen"
			return [true,"Power disconnected. You can open the case."]
		if r.stage!="test": return [false,guide(r,tech,stock) if front(r) else "Refit and secure the panel first."]
		if id=="isolate":
			r.applied=not r.applied
			r.tested=false
			r.checks=[]
			return [true,"Feed restored. Run the power check." if r.applied else "Bench feed off. Test cleared."]
		if not r.applied: return [false,"Switch the service dock on first."]
		if id=="power":
			if r.tested: return [false,"Power already verified."]
			r.tested=true
			return [true,"Power restored. Run both final tests."]
		if not r.tested: return [false,"Run the power check first."]
		if id in r.checks: return [false,"This test already passed."]
		r.checks.append(id)
		return [true,PASS[r.kind][CHECKS.find(id)]]
	if r.stage in ["diagnose","isolate"]: return [false,guide(r,tech,stock)]
	if id.begins_with("screw"):
		return Repair.apply(r,id,tool,tech,powered,end,arc,selected,bindings)
	if id=="rear":
		var result:=Repair.apply(r,id,tool,tech,powered,end,arc,selected,bindings)
		if result[0]:
			if Teardown.alternate(r):
				# A different fault starts with the local assembly physically intact.
				# No original repair action or supply spend has taken place.
				r.step=STEPS[r.kind].size()
				r.connected=true
				r.routed=true
			result[1]="Panel released. The exposed components are ready for inspection."
		return result
	if r.stage!="inside": return [false,"Select a panel screw."]
	if Teardown.enabled(r):
		if Teardown.lifted(r): return [false,"Return the circuit board before working on the housing."]
		if id=="cover" and not Teardown.closed(r): return [false,Teardown.blocker(r)]
		if id=="cover" and not r.step and not r.partial: return Repair.apply(r,id,tool,tech,powered,end,arc,selected,bindings)
		if done(r) and id!="cover": return [false,"Inspect a module, retainer or connector."]
	if done(r):
		if id!="cover": return [false,INSPECTION[r.kind]+" Return the panel."]
		return Repair.apply(r,id,tool,tech,powered,end,arc,selected,bindings)
	var s:=current(r)
	if id!=s[0] or tool!=s[1]: return [false,guide(r,tech,stock)]
	var destination:=drag_target(r.kind,id)
	if tech and destination and end!=destination:
		return [false,"Drag %s to %s."%[anchor_name(r.kind,id).to_lower(),anchor_name(r.kind,destination).to_lower()]]
	if tech and tool=="swab" and (not is_finite(travel) or travel<SWAB_PASS): return [false,"Wipe back and forth over the residue."]
	if tech and id.begins_with("bolt") and arc<30.: return [false,"Hold and circle counterclockwise."]
	if tool=="driver" and not powered and not r.partial:
		r.partial=true
		return [true,"One more turn on this captive screw."]
	if tool in Catalog.ITEMS:
		if stock.get(tool,0)<1: return [false,"Out of stock. Order at the yellow supply phone."]
		# A job can be diagnosed after the bench opens. Check the current inventory
		# at the point of use, including a robot finishing on another shelf.
		if supply_guard.is_valid():
			var hold:String=supply_guard.call()
			if hold: return [false,hold]
		stock[tool]-=1
	r.partial=false
	r.step+=1
	r.connected=done(r)
	r.routed=done(r)
	return [true,s[3]]
