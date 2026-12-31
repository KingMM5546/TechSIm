extends RefCounted
const Bindings=preload("res://ui/bindings.gd")
const Teardown=preload("res://bench/teardown.gd")
const Seam=preload("res://bench/seam.gd")
const Fasteners=preload("res://bench/fasteners.gd")

# A repair has no scene references. One command completes on release or leaves it unchanged.
const MODULES = ["battery","motor_l","motor_r","board"]
const CHECKS = ["left","right","dpad","buttons","led"]
const TOOLS = ["driver","pick","tweezers","insert"]
const DIVIDERS = ["divider_a","divider_b"]
const STAGES = ["diagnose","loosen","inside","tighten","test"]
const NAMES = {
	"left":"Left stick","right":"Right stick","dpad":"D-pad","buttons":"Face buttons",
	"led":"Status light","power":"Power button","front":"Front housing","rear":"Rear housing",
	"cover":"Rear housing","board":"Logic board","motor_l":"Left motor","motor_r":"Right motor",
	"battery":"Battery pack","plug":"Battery plug","socket":"Keyed socket","lead":"Cable guide",
	"scope":"Microscope","driver":"PH00 driver","pick":"Nylon pick","tweezers":"Tweezers",
	"insert":"Bit insert","hand":"Empty hand","drawer0":"Upper drawer","drawer1":"Lower drawer",
	"divider_a":"Cross divider","divider_b":"Twin divider"
}

static func fresh() -> Dictionary:
	return {"tested":false,"routed":false,"connected":false,"checks":[],"reopens":0,
		"stage":"diagnose","turns":[2,2,2,2],"removed":[]}

static func layout() -> Dictionary:
	return {"driver":0,"pick":1,"tweezers":2,"insert":5}

static func valid_layout(slots:Dictionary) -> bool:
	# Legacy saves have four movable tools. The first drawer edit records both dividers.
	if not slots.has_all(TOOLS): return false
	if slots.size()!=TOOLS.size() and (slots.size()!=TOOLS.size()+DIVIDERS.size() or not slots.has_all(DIVIDERS)):
		return false
	var occupied:=[]
	for id in slots:
		var place:Variant=slots[id]
		var count:=8 if id in DIVIDERS else 12
		if not place is int or place<0 or place>=count or place in occupied: return false
		occupied.append(place)
	return true

static func valid(r:Dictionary, slots:Dictionary) -> bool:
	if not valid_layout(slots) or not r.has_all(fresh().keys()) or not Fasteners.valid(r): return false
	for key in ["tested","routed","connected"]:
		if typeof(r[key]) != TYPE_BOOL: return false
	if r.has("samples"):
		if not r.samples is Dictionary: return false
		if not r.tested and r.samples: return false
		for key in r.samples:
			if key not in CHECKS or key=="led" or not r.samples[key] is int or r.samples[key]<1 or r.samples[key]>14: return false
	if r.stage not in STAGES or typeof(r.reopens) not in [TYPE_FLOAT,TYPE_INT] or r.reopens < 0 or int(r.reopens) != r.reopens: return false
	if r.checks is not Array or r.removed is not Array or r.turns is not Array or r.turns.size()!=4: return false
	for item in r.checks:
		if item not in CHECKS or r.checks.count(item)>1: return false
	for item in r.removed:
		if item not in MODULES or r.removed.count(item)>1: return false
	for n in r.turns:
		if not n is int or n not in [0,1,2]: return false
	if r.stage in ["diagnose","test"] and r.turns.count(2)!=4: return false
	if r.stage in ["diagnose"] and r.connected: return false
	if r.stage in ["test","tighten"] and not r.connected and not Teardown.enabled(r): return false
	if r.stage=="inside" and r.turns.count(0)!=4: return false
	if r.stage!="test" and (r.tested or r.checks): return false
	if r.checks and not r.tested: return false
	if r.removed and (r.stage!="inside" or r.connected): return false
	if "board" in r.removed and (r.removed.size()!=4 or Teardown.enabled(r)): return false
	if not Seam.valid(r) or not Teardown.valid(r): return false
	return not r.routed or r.connected

# Stable source homes belong to the screw map, never to the player's drawer layout.
static func apply(r:Dictionary, id:String, tool:String, tech:bool, powered:bool, end:String, arc:float, selected:int, bindings:Dictionary={}) -> Array:
	if id=="undo":
		if r.stage=="loosen" and (r.connected or (Teardown.enabled(r) and r.reopens>0)) and r.turns.count(2)<4:
			r.erase("seam")
			r.stage="tighten"
			return [true,"Reinstall the fasteners and retest."]
		if r.stage not in ["test","tighten"]: return [false,"Open the rear housing first."]
		r.stage="loosen"
		r.reopens+=1
		r.tested=false
		r.checks=[]
		r.erase("samples")
		return [true,"Test cleared. Remove the fasteners to inspect again."]
	if id=="power" or id in CHECKS:
		if Teardown.enabled(r): return [false,"Run the instrument in Tests."]
		if tool!="hand": return [false,"Press %s to use your empty hand."%Bindings.label(bindings,KEY_SPACE)]
		if id=="power" and r.stage=="diagnose":
			r.stage="loosen"
			return [true,"No response. Inspect the rear housing."]
		if r.stage!="test": return [false,"Check power first." if r.stage=="diagnose" else "Finish the repair before testing."]
		if id=="power":
			if r.tested: return [false,"Power already verified."]
			r.tested=true
			return [true,"Power restored. The status light is on."]
		if not r.tested: return [false,"Switch on the controller first."]
		if id in r.checks: return [false,NAMES[id]+" already verified."]
		r.checks.append(id)
		if r.has("samples"): r.samples.erase(id)
		return [true,NAMES[id]+" verified."]
	if r.stage=="diagnose": return [false,"Connect the tester and check power first."]
	if id.begins_with("screw") and id in ["screw0","screw1","screw2","screw3"]:
		if r.stage not in ["loosen","tighten"]: return [false,"Use %s to reopen for inspection."%Bindings.label(bindings,KEY_U)]
		if tool!="driver": return [false,"Equip the %s driver."%Fasteners.bit(r)]
		if r.stage=="loosen" and tech and arc<30.: return [false,"Hold and circle counterclockwise."]
		return Fasteners.turn(r,int(id.right(1)),selected,tech,powered)
	if id=="rear":
		if r.stage!="loosen": return [false,"Use %s to loosen the case again."%Bindings.label(bindings,KEY_U)]
		if r.turns.count(0)!=4: return [false,"All four screws must be parked first."]
		if tool!="pick": return [false,"Switch to the nylon pick (%s) to release the clips."%Bindings.label(bindings,KEY_2)]
		if r.has("seam"): return [false,"Follow the remaining seam with the nylon pick."]
		r.stage="inside"
		if Teardown.alternate(r) and not r.has("kind") and not r.reopens:
			r.connected=true
			r.routed=true
		return [true,"Clips released. Housing moved to the large tray."]
	if r.stage!="inside": return [false,"Work only on exposed components."]
	if Teardown.lifted(r): return [false,"Refit the circuit board first."]
	if Teardown.enabled(r) and id=="board": return [false,"Use the board’s pull tab."]
	if id=="plug" or id=="socket":
		if tool!="tweezers": return [false,"Use tweezers (%s) on the plug body."%Bindings.label(bindings,KEY_3)]
		if r.removed: return [false,"Refit all modules before connecting power."]
		if tech and not r.connected and (id!="plug" or end!="socket"): return [false,"Drag the keyed plug into the socket and release."]
		r.connected=not r.connected
		r.routed=false
		return [true,"Plug seated. Route the lead away from the housing." if r.connected else "Battery disconnected."]
	if id=="lead":
		if tool!="pick": return [false,"Use the nylon pick (%s) on the wire guide."%Bindings.label(bindings,KEY_2)]
		if not r.connected: return [false,"Seat the plug first."]
		r.routed=not r.routed
		return [true,"Wire secured under the guide." if r.routed else "Wire freed."]
	if id=="cover":
		if tool!="hand": return [false,"Press %s for an empty hand."%Bindings.label(bindings,KEY_SPACE)]
		if not Teardown.closed(r): return [false,Teardown.blocker(r)]
		if r.removed or (not r.connected and not Teardown.enabled(r)): return [false,"Refit every module and connect the battery."]
		r.stage="tighten"
		return [true,"Clips engaged. Refit all four screws."]
	if id in MODULES:
		if tool!="hand": return [false,"Press %s for an empty hand."%Bindings.label(bindings,KEY_SPACE)]
		if r.connected: return [false,"Disconnect battery power before lifting a module."]
		if id in r.removed:
			if id!="board" and "board" in r.removed: return [false,"Fit the logic board first."]
			r.removed.erase(id)
			Teardown.mark_seat(r,id)
			return [true,NAMES[id]+" refitted."]
		if id=="board" and r.removed.size()!=3: return [false,"Lift the battery and both motors first."]
		r.removed.append(id)
		return [true,NAMES[id]+" moved to the parts tray."]
	return [false,"Select an exposed part."]
