extends RefCounted
## Customer parts never enter this layout. Slots 0–3 and 4–7 belong to the
## two drawers. The four exposed positions 8–11 belong to the mat.

const Rules=preload("res://bench/repair.gd")
const DIVIDERS={"divider_a":6,"divider_b":7}
const ROWS=["Upper drawer","Lower drawer","Mat"]

static func locations(saved:Dictionary) -> Dictionary:
	var placed:=saved.duplicate()
	for id in DIVIDERS:
		if placed.has(id): continue
		var proposed:int=DIVIDERS[id]
		if proposed in placed.values():
			for position in range(7,-1,-1):
				if not position in placed.values():
					proposed=position
					break
		placed[id]=proposed
	return placed

static func name_of(slot:int) -> String:
	if slot<0 or slot>=12: return ""
	return "%s  /  %d"%[ROWS[slot>>2],slot%4+1]

static func item_name(id:String) -> String:
	if id=="driver": return "Driver"
	return Rules.NAMES.get(id,id)

static func destination_id(places:Dictionary,id:String) -> int:
	if places.has(id): return places[id]
	if id.begins_with("bay") and id.substr(3).is_valid_int():
		return int(id.substr(3))
	return -1

static func reason(places:Dictionary,id:String,slot:int) -> String:
	if not places.has(id): return "Choose a tool or an insert first."
	if slot<0 or slot>=12: return "Choose a vacant recess. Nothing moved."
	if slot==places[id]: return "Already in this slot."
	var owner:Variant=places.find_key(slot)
	if owner!=null: return item_name(owner)+" is here. Choose an empty recess."
	if id in DIVIDERS and slot>=8: return "This divider fits a drawer only."
	return ""

static func commit(saved:Dictionary,proposal:Dictionary) -> bool:
	if not Rules.valid_layout(proposal): return false
	# Preserve compact four-key saves until a divider actually moves.
	var tools:={}
	for id in Rules.TOOLS: tools[id]=proposal[id]
	saved.clear()
	saved.merge(tools if locations(tools)==proposal else proposal)
	return true

static func move(saved:Dictionary,id:String,slot:int) -> String:
	var proposal:=locations(saved)
	var error:=reason(proposal,id,slot)
	if error: return error
	proposal[id]=slot
	return "" if commit(saved,proposal) else "Drawer layout rejected. Nothing moved."

static func defaults_for(saved:Dictionary,row:int) -> Dictionary:
	if row not in [0,1]: return {}
	var defaults:=locations(Rules.layout())
	var proposal:=locations(saved)
	var displaced:=[]
	for id in defaults:
		if defaults[id]>>2==row:
			proposal[id]=defaults[id]
		elif proposal[id]>>2==row:
			displaced.append(id)
			proposal.erase(id)
	# Drawer-only partitions get first choice. A tool can also use the mat.
	for id in Rules.DIVIDERS+Rules.TOOLS:
		if id not in displaced: continue
		for position in [defaults[id]]+range(12):
			if position>>2==row or position in proposal.values(): continue
			if id in DIVIDERS and position>=8: continue
			proposal[id]=position
			break
	return proposal if Rules.valid_layout(proposal) else {}

static func effective(saved:Dictionary,wide:bool) -> Dictionary:
	# A wide chassis covers the staging grid. Reserve temporary recesses in
	# the drawers, without changing the player's homes when the ticket leaves.
	var actual:=locations(saved)
	if wide:
		for id in Rules.TOOLS:
			if actual[id]<8: continue
			for slot in 8:
				if slot not in actual.values():
					actual[id]=slot
					break
	return actual
