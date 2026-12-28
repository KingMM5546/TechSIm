extends RefCounted

# A repair has no scene references. One command completes on release or leaves it unchanged.
const MODULES = ["battery","motor_l","motor_r","board"]
const CHECKS = ["left","right","dpad","buttons","led"]
const TOOLS = ["driver","pick","tweezers","insert"]
const STAGES = ["diagnose","loosen","inside","tighten","test"]
const NAMES = {
	"left":"Left stick","right":"Right stick","dpad":"D-pad","buttons":"Face buttons",
	"led":"Status light","power":"Power button","front":"Front housing","rear":"Rear housing",
	"cover":"Rear housing","board":"Logic board","motor_l":"Left motor","motor_r":"Right motor",
	"battery":"Battery pack","plug":"Battery plug","socket":"Keyed socket","lead":"Cable guide",
	"scope":"Microscope","driver":"PH00 driver","pick":"Nylon pick","tweezers":"Tweezers",
	"insert":"Bit insert","hand":"Empty hand","drawer0":"Upper drawer","drawer1":"Lower drawer"
}

static func fresh() -> Dictionary:
	return {"tested":false,"routed":false,"connected":false,"checks":[],"reopens":0,
		"stage":"diagnose","turns":[2,2,2,2],"removed":[]}

static func layout() -> Dictionary:
	return {"driver":0,"pick":1,"tweezers":2,"insert":5}

static func valid(r:Dictionary, slots:Dictionary) -> bool:
	if slots.size() != 4 or not slots.has_all(TOOLS) or not r.has_all(fresh().keys()): return false
	for n in slots.values():
		if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or n != int(n) or n < 0 or n >= 12 or slots.values().count(n) != 1: return false
	for key in ["tested","routed","connected"]:
		if typeof(r[key]) != TYPE_BOOL: return false
	if r.stage not in STAGES or typeof(r.reopens) not in [TYPE_FLOAT,TYPE_INT] or r.reopens < 0 or int(r.reopens) != r.reopens: return false
	if r.checks is not Array or r.removed is not Array or r.turns is not Array or r.turns.size()!=4: return false
	for item in r.checks:
		if item not in CHECKS or r.checks.count(item)>1: return false
	for item in r.removed:
		if item not in MODULES or r.removed.count(item)>1: return false
	for n in r.turns:
		if n not in [0,1,2]: return false
	if r.stage in ["diagnose","test"] and r.turns.count(2)!=4: return false
	if r.stage in ["diagnose"] and r.connected: return false
	if r.stage in ["test","tighten"] and not r.connected: return false
	if r.stage=="inside" and r.turns.count(0)!=4: return false
	if r.stage!="test" and (r.tested or r.checks): return false
	if r.removed and (r.stage!="inside" or r.connected): return false
	if "board" in r.removed and r.removed.size()!=4: return false
	return not r.routed or r.connected

# Stable source homes belong to the screw map, never to the player's drawer layout.
static func apply(r:Dictionary, id:String, tool:String, tech:bool, powered:bool, end:String, rise:float, selected:int) -> Array:
	if id=="undo":
		if r.stage=="loosen" and r.connected and r.turns.count(2)<4:
			r.stage="tighten"
			return [true,"Reinstall the fasteners and retest."]
		if r.stage not in ["test","tighten"]: return [false,"Open the rear housing first."]
		r.stage="loosen"
		r.reopens+=1
		r.tested=false
		r.checks=[]
		return [true,"Test cleared. Remove the fasteners to inspect again."]
	if id=="power" or id in CHECKS:
		if tool!="hand": return [false,"Press Space to use your empty hand."]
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
		return [true,NAMES[id]+" verified."]
	if r.stage=="diagnose": return [false,"Press power on the front first."]
	if id.begins_with("screw") and id in ["screw0","screw1","screw2","screw3"]:
		if r.stage not in ["loosen","tighten"]: return [false,"Use U to reopen for inspection."]
		if tool!="driver": return [false,"Use the PH00 driver (1)."]
		var i:=int(id.right(1))
		var out:bool=r.stage=="loosen"
		if out and not r.turns[i]: return [false,"This screw is already parked."]
		if out and tech and rise<24: return [false,"With the driver, drag upward at least 24 px."]
		if not out and r.turns[i]==2: return [false,"Already seated. Do not overtighten."]
		if not out and tech and r.turns[i]==0 and selected<0:
			return [false,"Select the matching numbered screw in the tray first."]
		if not out and selected>=0 and selected!=i: return [false,"Wrong hole. Match screw %d to its source."%(selected+1)]
		var step:=(2 if powered else 1) * (-1 if out else 1)
		r.turns[i]=clampi(int(r.turns[i])+step,0,2)
		if r.turns.count(2)==4: r.stage="test"
		return [true,"Screw %d  /  %s"%[i+1,["parked","one turn remaining","seated"][int(r.turns[i])]]]
	if id=="rear":
		if r.stage!="loosen": return [false,"Use U to loosen the case again."]
		if r.turns.count(0)!=4: return [false,"All four screws must be parked first."]
		if tool!="pick": return [false,"Switch to the nylon pick (2) to release the clips."]
		r.stage="inside"
		return [true,"Clips released. Housing moved to the large tray."]
	if r.stage!="inside": return [false,"Work only on exposed components."]
	if id=="plug" or id=="socket":
		if tool!="tweezers": return [false,"Use tweezers (3) on the plug body."]
		if r.removed: return [false,"Refit all modules before connecting power."]
		if tech and not r.connected and (id!="plug" or end!="socket"): return [false,"Drag the keyed plug into the socket and release."]
		r.connected=not r.connected
		r.routed=false
		return [true,"Plug seated. Route the lead away from the housing." if r.connected else "Battery disconnected."]
	if id=="lead":
		if tool!="pick": return [false,"Use the nylon pick (2) on the wire guide."]
		if not r.connected: return [false,"Seat the plug first."]
		r.routed=not r.routed
		return [true,"Wire secured under the guide." if r.routed else "Wire freed."]
	if id=="cover":
		if tool!="hand": return [false,"Press Space for an empty hand."]
		if r.removed or not r.connected: return [false,"Refit every module and connect the battery."]
		r.stage="tighten"
		return [true,"Clips engaged. Refit all four screws."]
	if id in MODULES:
		if tool!="hand": return [false,"Press Space for an empty hand."]
		if r.connected: return [false,"Disconnect battery power before lifting a module."]
		if id in r.removed:
			if id!="board" and "board" in r.removed: return [false,"Fit the logic board first."]
			r.removed.erase(id)
			return [true,NAMES[id]+" refitted."]
		if id=="board" and r.removed.size()!=3: return [false,"Lift the battery and both motors first."]
		r.removed.append(id)
		return [true,NAMES[id]+" moved to the parts tray."]
	return [false,"Select an exposed part."]
