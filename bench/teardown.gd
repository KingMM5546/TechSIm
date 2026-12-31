extends RefCounted
## Permanent workshop state. No scene nodes, goal markers or tool selection live
## here. Each string names one physical location on this particular device.
const ModuleCase=preload("res://bench/modules.gd")
const Micro=preload("res://bench/micro.gd")
const FIXES := [
	["original"], ["contacts"], ["harness"], ["link"], ["card"],
	["harness","link"], ["contacts","card"], ["module"]
]
const COST := {"original":0,"module":0,"contacts":80,"harness":0,"link":175,"card":550}
const CORE := ["td_main","td_wire","td_card","td_link"]
const LABELS := {
	"td_main":"Main circuit board", "td_wire":"J1 • Loom plug", "td_socket":"J1 • Loom socket",
	"td_gate":"K1 • Card keeper", "td_edge":"P1 • Contact fingers", "td_card":"C1 • Interface card",
	"td_link":"L1 • Link", "td_clean":"Contact pen", "td_new_card":"C1 spare • $5.50", "td_new_link":"L1 spare • $1.75"
}
## One entry per removable module. Soldered packages travel with the substrate.
## Shell, original action pieces, plated traces and jig are defined separately.
const MODULES := {
	"pad":[],
	"console":["Storage card","Copper heatsink","Front port shield","Cooling fan"],
	"pc":["Graphics card","Memory A","Memory B","Power supply","CPU cooler","Processor","Chassis tray","Vent rail"],
	"tv":["Panel driver card","Left speaker","Right speaker","Display flex"],
	"radio":["Speaker","Battery tray","Tuning wheel","Ferrite aerial"],
	"mouse":["Battery","Scroll wheel","Optical sensor"],
	"router":["RF shield","Port block","Antenna leads"],
	"player":["Tape transport","Drive motor","Belt carrier"],
	"camera":["Sensor board","Memory slot","Sensor flex"],
	"keyboard":["Switch matrix","USB board","Spacebar assembly"],
	"speaker":["Left driver","Right driver","Crossover lead"],
	"reader":["Display plate","Battery","Page switch"],
	"phone":["Battery","Camera module","USB board"],
	"tablet":["Left cell","Right cell","Digitizer cable"],
	"arcade":["Logic shield","Battery tray","Joystick gate"],
	"handheld":["Battery","Left stick","Right stick"],
	"synth":["Keybed","Voice A","Voice B","Bus flex"],
	"laptop":["Battery","Left fan","Right fan","Memory A","Memory B"],
	"mini":["Heatsink","Fan pod","Filter tray"],
	"gpu":["Memory bank","Fin pack","Copper cooler"]
}
const MAIN_COUNT := {"pad":2,"console":6,"pc":8,"tv":4,"mouse":2,"phone":2,"camera":2,"player":2,"speaker":2,"handheld":2}
const CAPTIVES := {
	"console":[1,4,4,4], "pc":[6,0,0,4,4,4,4,4], "tv":[4,4,4,0],
	"arcade":[0,0,2], "gpu":[0,0,4]
}
## Lower seat -> parts crossing its lift path. Independent seats may be
## serviced in any order. The PC chassis tray is underneath the entire PCB.
const COVERS := {
	"pc":{5:[4]}, "tv":{0:[3]}, "player":{1:[2]}, "camera":{0:[2]},
	"speaker":{0:[2]}, "tablet":{1:[2]}, "mini":{2:[1]}
}
const CARRIER := "td_aux6"
const SUBSTRATE := {
	"pad":"Input", "console":"Main", "pc":"System", "tv":"Decoder",
	"radio":"Tuner", "mouse":"Tracking", "router":"Network", "player":"Transport",
	"camera":"Image", "keyboard":"Matrix", "speaker":"Amplifier", "reader":"E-paper",
	"phone":"Logic", "tablet":"Digitizer", "arcade":"Controls", "handheld":"Logic",
	"synth":"Voice", "laptop":"System", "mini":"System", "gpu":"Graphics"
}

static func fresh(_kind:String)->Dictionary:
	return {"out":[],"studs":{},"work":[],"unlock":false,"damage":"","bends":0}

static func enabled(r:Dictionary)->bool:
	return r.has("casefile") and r.has("teardown")

static func name_of(r:Dictionary)->String:
	return r.get("kind","pad")

static func variant(r:Dictionary)->int:
	return r.get("casefile",{}).get("variant",0)

static func alternate(r:Dictionary)->bool:
	return enabled(r) and variant(r)>0

static func required(r:Dictionary)->Array:
	return FIXES[variant(r)]

static func kit_cost(which:int)->int:
	var total:=0
	for id in FIXES[which]: total+=COST[id]
	return total

static func cost(r:Dictionary)->int:
	if not enabled(r): return 0
	var total:int=r.teardown.bends*50
	for id in r.teardown.work: total+=COST[id]
	return total

static func engaged(r:Dictionary)->bool:
	return enabled(r) and r.stage=="inside"

static func is_out(r:Dictionary,id:String)->bool:
	return enabled(r) and id in r.teardown.out

static func lifted(r:Dictionary)->bool:
	return is_out(r,"td_main")

static func closed(r:Dictionary)->bool:
	if not enabled(r): return true
	var t:Dictionary=r.teardown
	return not t.out and not t.studs and not t.damage and not t.unlock and not r.get("removed",[])

static func soldered(r:Dictionary)->bool:
	return r.has("micro") or r.get("joint_mount",false)==true

# Opening a tool must never change a replaceable clip into a solder
# joint. Older tickets with a saved joint pair retain their station.
static func station_available(r:Dictionary)->bool:
	return engaged(r) and lifted(r) and soldered(r) and "link" in required(r) and not is_out(r,"td_link")

static func reworking(r:Dictionary)->bool:
	if not r.has("micro") or Micro.complete(r.micro): return false
	return r.micro.wear!=[0,0] or "link" in r.teardown.work

static func resolved(r:Dictionary)->bool:
	if not enabled(r): return r.get("connected",false)
	if not closed(r) or reworking(r): return false
	if not alternate(r): return r.connected
	if not r.has("kind") and not r.connected: return false
	for action in required(r):
		if action not in r.teardown.work: return false
	return true

static func module_id(i:int)->String:
	return "td_aux"+str(i)

static func modules(r:Dictionary)->Array:
	var ids:=[]
	for i in MODULES[name_of(r)].size(): ids.append(module_id(i))
	return ids

## Include each prerequisite exactly once. This is a convenient route for
## assistance, not a forced order between unrelated parts.
static func _path(kind:String,index:int,result:Array):
	var id:=module_id(index)
	if id in result:return
	for upper in COVERS.get(kind,{}).get(index,[]): _path(kind,upper,result)
	result.append(id)

static func removal_order(r:Dictionary,through:="")->Array:
	var kind:=name_of(r)
	var result:=[]
	for index in MODULES[kind].size():
		if module_id(index)==CARRIER or (through and module_id(index)!=through):continue
		_path(kind,index,result)
	return result

static func refit_order(r:Dictionary)->Array:
	var ids:=removal_order(r)
	ids.reverse()
	return ids

static func covering(r:Dictionary,id:String)->String:
	if id==CARRIER:return "" if lifted(r) else "td_main"
	if not id.begins_with("td_aux"):return ""
	for upper in COVERS.get(name_of(r),{}).get(int(id.right(1)),[]):
		var part:=module_id(upper)
		if not is_out(r,part):return part
	return ""

static func covered_stud(r:Dictionary,id:String)->String:
	# The two front board screws sit underneath the PC graphics card.
	# Keep any already-loosened legacy screw reachable for recovery.
	if name_of(r)!="pc" or id not in ["stud_main_6","stud_main_7"] or state(r,id)!=2:return ""
	if not is_out(r,"td_aux0"):return "td_aux0"
	return ""

static func underneath(r:Dictionary,id:String)->String:
	var layers:Dictionary=COVERS.get(name_of(r),{})
	for lower in layers:
		if int(id.right(1)) not in layers[lower]:continue
		var part:=module_id(lower)
		if is_out(r,part) or pending(r,part,2):return part
	return ""

static func _expose(ids:Array,r:Dictionary,part:String):
	ids.append(part)
	if not is_out(r,part):ids.append_array(studs(r,part))

static func carrier_available(r:Dictionary)->bool:
	if name_of(r)!="pc":return false
	# Earlier tickets could leave the tray loose before lifting the PCB.
	# Allow that one operation to be completed in place on resumption.
	return lifted(r) or is_out(r,CARRIER) or pending(r,CARRIER,2)!="" or r.teardown.damage==CARRIER

static func count(r:Dictionary,id:String)->int:
	var kind:=name_of(r)
	if id=="td_main": return MAIN_COUNT.get(kind,4)
	if id=="td_card": return 1
	if kind in CAPTIVES and id in modules(r): return CAPTIVES[kind][int(id.right(1))]
	return 0

static func stud(id:String,i:int)->String:
	return "stud_"+id.trim_prefix("td_")+"_"+str(i)

static func owner(id:String)->String:
	return "td_"+id.trim_prefix("stud_").get_slice("_",0)

static func studs(r:Dictionary,id:String)->Array:
	var ids:=[]
	for i in count(r,id): ids.append(stud(id,i))
	return ids

static func state(r:Dictionary,id:String)->int:
	# 2 seated (omitted), -1 backing out, 0 parked, 1 halfway in.
	return r.teardown.studs.get(id,2)

static func loose(r:Dictionary,id:String)->bool:
	return state(r,id) in [2,-1]

static func remaining(r:Dictionary,id:String)->int:
	return 1 if absi(state(r,id))==1 else 2

static func is_stud(id:String)->bool:
	return id.begins_with("stud_main_") or id.begins_with("stud_card_") or id.begins_with("stud_aux")

static func handles(id:String)->bool:
	return id.begins_with("td_") or is_stud(id)

static func part_label(r:Dictionary,id:String)->String:
	if is_stud(id):
		return "%s • %d"%[part_label(r,owner(id)),int(id.right(1))+1]
	if id=="td_link" and soldered(r): return "L1 • Soldered link"
	if id=="td_main": return SUBSTRATE[name_of(r)]+" board"
	if id in modules(r): return MODULES[name_of(r)][int(id.right(1))]
	return LABELS.get(id,"")

static func title(r:Dictionary,id:String)->String:
	var text:=part_label(r,id)
	if id==r.teardown.damage: return "Bent clip • "+text
	if is_stud(id):
		return text+(" • loosen" if loose(r,id) else " • tighten")
	return text

static func valid(r:Dictionary)->bool:
	if not r.has("casefile"): return not r.has("teardown")
	if not r.casefile is Dictionary or not r.get("teardown") is Dictionary: return false
	if not r.casefile.get("variant") is int or r.casefile.variant<0 or r.casefile.variant>=FIXES.size(): return false
	if not r.get("kind","pad") is String or name_of(r) not in MODULES: return false
	if not r.get("stage") is String or not r.get("connected") is bool or not r.get("removed") is Array: return false
	var t:Dictionary=r.teardown
	var keys:=fresh(name_of(r))
	if not t.has_all(keys.keys()) or t.size()!=keys.size(): return false
	if not t.out is Array or not t.work is Array or not t.studs is Dictionary or not t.unlock is bool: return false
	if not t.bends is int or t.bends<0 or t.bends>99 or not t.damage is String: return false
	if r.stage not in ["diagnose","isolate","loosen","inside","tighten","test"]: return false
	if r.stage!="inside" and not closed(r): return false
	if r.stage in ["diagnose","isolate"] and (t.work or t.bends): return false
	var parts:=CORE+modules(r)
	for key in t.studs:
		if not key is String or not is_stud(key) or owner(key) not in parts: return false
		if key not in studs(r,owner(key)) or not t.studs[key] is int or t.studs[key] not in [-1,0,1]: return false
	for id in t.out:
		if not id is String or id not in parts or t.out.count(id)!=1: return false
		for key in studs(r,id):
			if state(r,key)!=0: return false
	for action in t.work:
		if not action is String or action not in COST or action=="original" or t.work.count(action)!=1: return false
		if action=="module" and variant(r)!=7: return false
	if r.has("joint_mount") and (not r.joint_mount is bool or not r.joint_mount or "link" not in required(r)): return false
	if r.get("joint_mount",false) and "link" in t.work and not r.has("micro"): return false
	if r.has("micro"):
		if "link" not in required(r) or not Micro.valid(r.micro) or not r.casefile.get("diagnosed",false): return false
		if Micro.complete(r.micro) and "link" not in t.work: return false
		if reworking(r) and not lifted(r): return false
	if soldered(r) and "td_link" in t.out: return false
	if "td_card" in t.out and not t.unlock: return false
	if lifted(r):
		if "td_wire" not in t.out: return false
		if name_of(r)=="pad" and (r.connected or r.removed.size()!=3 or "board" in r.removed): return false
	elif t.unlock or "td_link" in t.out or "td_card" in t.out or "stud_card_0" in t.studs: return false
	if t.damage:
		if not t.bends or t.damage in t.out or t.damage not in visible_ids(r): return false
		if t.damage in modules(r) and not pending(r,t.damage): return false
		if t.damage=="td_card" and t.unlock and not pending(r,t.damage): return false
		if t.damage not in ["td_main","td_card"]+modules(r): return false
	return true

static func visible_ids(r:Dictionary)->Array:
	if not engaged(r): return []
	if lifted(r):
		var back:=["td_main","td_edge","td_link","td_gate","td_card","td_clean"]
		if not fixed(r,"card"): back.append("td_new_card")
		if not fixed(r,"link") and not soldered(r): back.append("td_new_link")
		if not is_out(r,"td_card"): back.append("stud_card_0")
		if carrier_available(r):_expose(back,r,CARRIER)
		return back
	var ids:=["td_main","td_wire"]
	if is_out(r,"td_wire"): ids.append("td_socket")
	for key in studs(r,"td_main"):
		if not covered_stud(r,key):ids.append(key)
	for part in modules(r):
		if part==CARRIER and carrier_available(r):
			_expose(ids,r,part)
		elif is_out(r,part) or not covering(r,part) or r.teardown.damage==part:
			_expose(ids,r,part)
	return ids

static func pending(r:Dictionary,id:String,wanted:=0)->String:
	for key in studs(r,id):
		if state(r,key)!=wanted: return key
	return ""

static func blocker(r:Dictionary)->String:
	var t:Dictionary=r.teardown
	if t.damage: return "Straighten the bent clip with tweezers."
	if lifted(r): return "Return the board to its housing."
	if t.out: return "Refit the "+part_label(r,t.out.back()).to_lower()+"."
	if t.studs: return "Tighten the "+part_label(r,owner(t.studs.keys()[0])).to_lower()+" screws."
	if r.removed: return "Return the loose parts to the housing."
	return ""

static func intervention(r:Dictionary,id:String,tool:String)->String:
	if id=="td_wire" and tool=="tweezers" and is_out(r,id): return "harness"
	if id=="td_edge" and tool=="cleaner": return "contacts"
	if id=="td_new_link" and tool=="tweezers" and is_out(r,"td_link"): return "link"
	if id=="td_new_card" and tool=="hand" and is_out(r,"td_card"): return "card"
	return ""

static func _bend(r:Dictionary,id:String,force:bool,reason:String)->Array:
	if not force: return [false,reason+" Another pull will bend the clip.","warning"]
	r.teardown.damage=id
	r.teardown.bends=mini(99,r.teardown.bends+1)
	return [true,"Clip bent. Straighten it with tweezers. Repair costs $0.50.","damage"]

static func _turn(r:Dictionary,id:String,tool:String,motor:bool,arc:float)->Array:
	if tool!="driver": return [false,"Use the driver on this retainer."]
	if arc<30.: return [false,"Hold the screw and circle with the driver."]
	var backing:=loose(r,id)
	var value:=state(r,id)
	var next:=0 if backing else 2
	if not motor and value in [2,0]: next=-1 if backing else 1
	if next==2: r.teardown.studs.erase(id)
	else: r.teardown.studs[id]=next
	return [true,"Retainer parked." if next==0 else "Retainer seated." if next==2 else "Halfway. Keep circling."]

static func seat(r:Dictionary,id:String)->bool:
	return enabled(r) and variant(r)==7 and id==ModuleCase.get_part(name_of(r))

static func mark_seat(r:Dictionary,id:String):
	if seat(r,id) and not "module" in r.teardown.work:r.teardown.work.append("module")

static func _move(r:Dictionary,id:String)->Array:
	var t:Dictionary=r.teardown
	if id in t.out:
		t.out.erase(id)
		if seat(r,id):mark_seat(r,id)
		return [true,part_label(r,id)+" refitted."]
	t.out.append(id)
	return [true,part_label(r,id)+" lifted."]

static func action(r:Dictionary,id:String,tool:String,tech:bool,motor:bool,end:String,arc:float,
		_stock:Dictionary,travel:=0.,force:=false)->Array:
	if not engaged(r):return [false,"That part is not exposed."]
	if id not in visible_ids(r):
		var crossed:=covered_stud(r,id)
		if crossed:return [false,"Lift the "+part_label(r,crossed).to_lower()+" first."]
		var seat_id:=owner(id) if is_stud(id) else id
		if seat_id in modules(r):
			var upper:=covering(r,seat_id)
			if upper:return [false,"Lift the "+part_label(r,upper).to_lower()+" first."]
		return [false,"That part is not exposed."]
	var t:Dictionary=r.teardown
	if t.damage:
		if id!=t.damage or tool!="tweezers": return [false,"Straighten the bent clip with tweezers first."]
		t.damage=""
		return [true,"Clip aligned. The part can move freely again.","straighten"]
	if is_stud(id): return _turn(r,id,tool,motor,arc)
	if id=="td_socket": return [false,"Use tweezers on the plug body."]
	if id=="td_gate":
		if tool!="pick": return [false,"Use the nylon pick on the keeper."]
		if t.unlock and is_out(r,"td_card"): return [false,"Fit a card before locking the keeper."]
		t.unlock=not t.unlock
		return [true,"Keeper open." if t.unlock else "Keeper shut."]
	if id=="td_clean": return [false,"Select the contact pen from the kit."]
	if id=="td_edge" and tool!="cleaner": return [false,"Use the contact pen on these fingers."]
	if id in ["td_link","td_new_link"] and soldered(r): return [false,"Use the L1 rework station."]
	if id in ["td_link","td_new_link","td_wire"] and tool!="tweezers":
		return [false,"Use tweezers on the insulated body."]
	if id not in ["td_edge","td_link","td_new_link","td_wire"] and tool!="hand":
		return [false,"Put your tool down to lift the part."]
	if id=="td_new_card" and not is_out(r,"td_card"): return [false,"The interface slot is occupied."]
	if id=="td_new_link" and not is_out(r,"td_link"): return [false,"The link holder is occupied."]
	if id in modules(r) and is_out(r,id):
		var upper:=covering(r,id)
		if upper and id!=CARRIER:return [false,"Lift the "+part_label(r,upper).to_lower()+" first."]
		var lower:=underneath(r,id)
		if lower:return [false,"Refit and secure the "+part_label(r,lower).to_lower()+" first."]
		if id!=CARRIER and pending(r,"td_main",2):return [false,"Secure the board screws before refitting modules."]
	var work:=intervention(r,id,tool)
	if work and work!="harness" and work in t.work:
		return [false,"Already serviced. The original part is in the return bag."]
	if work=="contacts" and tech and travel<24.: return [false,"Sweep the pen across the contacts."]
	if work=="harness" and tech and end!="td_socket": return [false,"Drag the plug to its matching socket."]
	if work and work not in t.work: t.work.append(work)
	match id:
		"td_edge": return [true,"Contact fingers cleaned. Kit cost $0.80."]
		"td_new_card":
			t.out.erase("td_card")
			return [true,"New interface card installed. Kit cost $5.50."]
		"td_new_link":
			t.out.erase("td_link")
			return [true,"New link fitted. Kit cost $1.75."]
		"td_card":
			if not t.unlock: return _bend(r,id,force,"Keeper shut.")
		"td_main":
			if lifted(r):
				if reworking(r): return [false,"Finish the L1 joints and verify them on the fixture."]
				if carrier_available(r) and (is_out(r,CARRIER) or pending(r,CARRIER,2)):
					return [false,"Refit and secure the chassis tray first."]
				if t.unlock or is_out(r,"td_link") or is_out(r,"td_card") or pending(r,"td_card",2):
					return [false,"Secure the link, card, keeper and rear screw first."]
				t.out.erase(id)
				return [true,"Board in its cradle. Check the fasteners and leads."]
			if not is_out(r,"td_wire"): return _bend(r,id,force,"The loom is attached.")
			if name_of(r)=="pad" and (r.connected or r.removed.size()!=3): return _bend(r,id,force,"Battery or motors attached.")
			for part in removal_order(r):
				if not is_out(r,part):return [false,"Lift the "+part_label(r,part).to_lower()+" before the board."]
	if not is_out(r,id) and pending(r,id):
		return _bend(r,id,force,"Still fastened.")
	return _move(r,id)

static func fixed(r:Dictionary,action_id:String)->bool:
	if action_id=="original": return r.get("connected",false)
	if action_id=="link" and r.has("micro"): return Micro.complete(r.micro)
	return enabled(r) and action_id in r.teardown.work

## A reference card can illustrate a known good or bad seat without
## constructing or bypassing the physical access state on a real ticket.
static func seat_sample(stable:bool,separated:=false)->Array:
	return ["OL" if separated else "0.14" if stable else "2.64","Ω","Module seat   /   0–0.5 Ω"]

## Two-terminal spot readings use the current physical state, including a
## lifted or replaced part. Probes never complete a qualification test.
static func probe(r:Dictionary,id:String)->Array:
	if not engaged(r): return []
	if id not in visible_ids(r) and not (name_of(r)=="pad" and not lifted(r) and id in ["motor_l","motor_r"]): return []
	if id in modules(r) or (name_of(r)=="pad" and id in ["motor_l","motor_r"]):
		var separated:bool=is_out(r,id) or id in r.removed
		var unstable:bool=seat(r,id) and not fixed(r,"module")
		return seat_sample(not unstable,separated)
	var fault:=required(r)
	var salt:=int(r.casefile.get("serial",1))%5
	match id:
		"td_socket","td_wire":
			var open:=is_out(r,"td_wire") or ("harness" in fault and not fixed(r,"harness"))
			return ["OL" if open else "0.12","Ω","J1   /   0–0.5 Ω"]
		"td_link","td_new_link":
			var open:=id=="td_link" and "link" in fault and not fixed(r,"link")
			return ["OL" if open else "0.09","Ω","L1   /   0–0.5 Ω"]
		"td_edge":
			var fouled:bool="contacts" in fault and not fixed(r,"contacts")
			return ["%.2f"%((3.8+salt*.3) if fouled else (.16+salt*.04)),"Ω","P1   /   0–0.5 Ω"]
		"td_card","td_new_card":
			var leaking:bool=id=="td_card" and "card" in fault and not fixed(r,"card")
			return ["0.08" if leaking else "0.63","V","C1 junction   /   0.5–0.8 V"]
	return []

## Only coaching and keyboard assistance use this optional route. Every action
## above checks physical prerequisites without comparing with the suggestion.
static func _clear(r:Dictionary,through:="")->String:
	for module in removal_order(r,through):
		if is_out(r,module):continue
		var stud_id:=pending(r,module)
		return stud_id if stud_id else module
	return ""

static func _return_step(r:Dictionary,module:String)->String:
	if not is_out(r,module) and not pending(r,module,2):return ""
	# Resume a ticket saved under older rules with an upper module
	# already installed over an unfinished seat.
	var upper:=covering(r,module)
	if upper and module!=CARRIER:return _clear(r,upper)
	if not is_out(r,module):return pending(r,module,2)
	var lower:=underneath(r,module)
	if lower:return _return_step(r,lower)
	if module!=CARRIER and pending(r,"td_main",2):return pending(r,"td_main",2)
	return module

static func suggest(r:Dictionary,held:="hand")->String:
	if not engaged(r): return ""
	var t:Dictionary=r.teardown
	if t.damage: return t.damage
	var wanted:=required(r)
	if lifted(r):
		if "contacts" in wanted and "contacts" not in t.work: return "td_edge" if held=="cleaner" else "td_clean"
		if "link" in wanted and not fixed(r,"link"): return "td_new_link" if is_out(r,"td_link") else "td_link"
		if is_out(r,"td_link"): return "td_link"
		if "card" in wanted and "card" not in t.work:
			if not t.unlock: return "td_gate"
			if is_out(r,"td_card"): return "td_new_card"
			var screw:=pending(r,"td_card")
			if screw: return screw
			return "td_card"
		if is_out(r,"td_card"): return "td_card"
		if t.unlock: return "td_gate"
		if pending(r,"td_card",2): return pending(r,"td_card",2)
		if carrier_available(r):
			var tray:=_return_step(r,CARRIER)
			if tray:return tray
		return "td_main"
	if "module" in wanted and not "module" in t.work:
		var local:=ModuleCase.get_part(name_of(r))
		if name_of(r)=="pad":
			# An exploratory turn can leave the board loose even on a
			# motor-only ticket. Secure it before offering the motor back.
			if r.connected:return "plug"
			if local in r.removed:
				var retainer:=pending(r,"td_main",2)
				if retainer:return retainer
			return local
		if local in t.out:return _return_step(r,local)
		return _clear(r,local)
	var back:=false
	for work in wanted:
		if work in ["contacts","link","card"] and not fixed(r,work): back=true
	if back:
		if name_of(r)=="pad":
			if r.connected: return "plug"
			for id in ["battery","motor_l","motor_r"]:
				if id not in r.removed: return id
		if not "td_wire" in t.out: return "td_wire"
		var next:=_clear(r)
		if next:return next
		if pending(r,"td_main"): return pending(r,"td_main")
		return "td_main"
	if pending(r,"td_main",2): return pending(r,"td_main",2)
	if carrier_available(r):
		var tray:=_return_step(r,CARRIER)
		if tray:return tray
	if "td_wire" in t.out or ("harness" in wanted and "harness" not in t.work): return "td_wire"
	for module in refit_order(r):
		var next:=_return_step(r,module)
		if next:return next
	if name_of(r)=="pad" and r.removed: return r.removed.back()
	return ""

static func tool_for(r:Dictionary,id:String)->String:
	if r.teardown.damage==id or id in ["td_wire","td_link","td_new_link"]: return "tweezers"
	if is_stud(id): return "driver"
	if id=="td_gate": return "pick"
	if id=="td_edge": return "cleaner"
	return "hand"

static func detail(r:Dictionary,id:String,precision:bool)->String:
	if id==r.teardown.damage: return "Straighten the bent clip with tweezers."
	if id=="td_link" and soldered(r): return "Select L1 to work on its two solder joints."
	match id:
		"td_main": return "Return the board to the housing." if lifted(r) else "Lift the board using the copper tab."
		"td_gate": return "Close the card keeper." if r.teardown.unlock else "Unlatch the card keeper."
		"td_clean": return "Take the contact pen from the kit."
		"td_edge": return "Sweep across the gold fingers." if precision else "Clean the gold fingers."
		"td_new_card": return "Fit the spare card from the kit."
		"td_new_link": return "Fit the spare link from the kit."
		"td_wire":
			if not is_out(r,id): return "Unplug the loom at J1."
			return "Drag the plug into J1." if precision else "Reconnect the loom at J1."
	return ("Refit the " if is_out(r,id) else "Lift the ")+part_label(r,id).to_lower()+"."
