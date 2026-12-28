extends RefCounted
## Two-ticket shift. Commands return an empty string on success, otherwise a
## player-facing rejection. A job retains its original bay number, including
## when the device is temporarily on the tray or in the player's hand.
## Only the bench may edit a carried job's repair and the shared layout.
## Call commit_repair after an action, before saving or handing off a device.

const CUSTOMERS := ["Maya", "Eli"]
const DAY_SECONDS := 1500.0
const OPENING_CASH := 1200
const QUOTE := 3500
const DRIVER_PRICE := 2500
const RUSH_FEE := 500
const FORMAT := 1
const CONTROLS := ["left", "right", "dpad", "buttons"]
const MODULES := ["battery", "motor_l", "motor_r", "board"]
const TOOLS := ["driver", "pick", "tweezers", "insert"]

var save_path := "user://shift_v1.save"
var data: Dictionary = {}


func begin(tech: bool, layout: Dictionary) -> String:
	if not _valid_layout(layout):
		return "Check the tool slots before opening the shop."
	data = {
		"version": FORMAT, "tech": tech, "day": 1, "time": 0.0, "elapsed": 0.0,
		"cents": OPENING_CASH, "rep": 50, "powered": false, "ordered": false,
		"driver_cost": 0, "queue": CUSTOMERS.duplicate(), "pickups": [],
		"delays": [randi_range(10, 30), randi_range(10, 30)],
		"carried": 0, "jobs": [], "layout": layout.duplicate(true), "last": {}
	}
	return ""


func closed() -> bool:
	return data.tech and data.time >= DAY_SECONDS


func clock_text() -> String:
	if not data.tech:
		return "Untimed"
	var minutes := 540 + floori(data.time * 480.0 / DAY_SECONDS)
	var hour := floori(minutes / 60.0)
	return "%d:%02d %s" % [(hour + 11) % 12 + 1, minutes % 60, "PM" if hour >= 12 else "AM"]


func tick(delta: float) -> String:
	if not is_finite(delta) or delta < 0.0:
		return "Check the shop clock."
	data.elapsed += delta
	if data.tech and not closed():
		data.time = minf(DAY_SECONDS, data.time + delta)
		if closed():
			data.queue.clear()
	for ticket in data.jobs:
		if not ticket.paid and ticket.arrival >= 0.0 and ticket.arrival <= data.elapsed and not ticket.arrived:
			ticket.arrived = true
			data.pickups = _arrivals(data)
	return ""


# Sorting by scheduled time preserves the queue across simultaneous frames and
# overnight skips. A reopened device keeps the original claim in this line.
func _arrivals(state: Dictionary) -> Array:
	var line: Array = []
	for ticket in state.jobs:
		if not ticket.paid and ticket.arrived:
			line.append(ticket)
	line.sort_custom(func(a, b):
		if a.arrival == b.arrival:
			return a.id < b.id
		return a.arrival < b.arrival
	)
	return line.map(func(j): return {"id": j.id, "name": j.name})


func job(id: int) -> Dictionary:
	if id < 1 or id > data.jobs.size():
		return {}
	return data.jobs[id - 1]


func accept(repair: Dictionary) -> String:
	if closed():
		return "Drop-off is closed. Come back tomorrow at 9 AM."
	if data.queue.is_empty():
		return "No more drop-offs this shift."
	if not _valid_repair(repair) or repair.stage != "diagnose":
		return "Check the controller and fasteners before intake."
	var id: int = data.jobs.size() + 1
	data.jobs.append({
		"id": id, "name": data.queue.pop_front(), "day": data.day, "bay": id,
		"repair": repair.duplicate(true), "tray": true, "ready": false,
		"late": false, "arrival": -1.0, "arrived": false, "paid": false, "slip": {}
	})
	return ""


func batch() -> String:
	var stored := false
	for ticket in data.jobs:
		if ticket.tray:
			ticket.tray = false
			stored = true
	return "" if stored else "The drop-off tray is empty."


func take(id: int) -> String:
	var ticket := job(id)
	if data.carried != 0:
		return "Return the controller in hand to its bay first."
	if ticket.is_empty() or ticket.paid:
		return "That controller is unavailable."
	if ticket.tray:
		return "Store the drop-off tray before taking a device."
	data.carried = id
	return ""


func commit_repair() -> String:
	var ticket := job(data.carried)
	if ticket.is_empty():
		return "Bring a controller to the bench first."
	if not _valid_repair(ticket.repair):
		return "Check the loose parts and fasteners."
	if not ticket.repair.tested:
		ticket.ready = false
		ticket.late = false
	return ""


func store_device() -> String:
	var result := commit_repair()
	if not result.is_empty():
		return result
	var ticket := job(data.carried)
	data.carried = 0
	if ticket.repair.tested and not ticket.ready:
		ticket.ready = true
		ticket.late = data.day > ticket.day or closed()
		if ticket.arrival < 0.0:
			ticket.arrival = data.elapsed + data.delays[ticket.id - 1]
	return ""


func buy(rush: bool) -> String:
	if data.ordered or data.powered:
		return "The powered driver is already ordered or installed."
	var cost := DRIVER_PRICE + (RUSH_FEE if rush else 0)
	if data.cents < cost:
		return "Collect another repair fee before ordering."
	data.cents -= cost
	data.driver_cost = cost
	data.ordered = not rush
	data.powered = rush
	return ""


func sleep_night() -> String:
	data.day += 1
	data.time = 0.0
	# This slice has two distinct owners in total. Only walk-ins who left
	# without a claim ticket may present another controller in the morning.
	data.queue = CUSTOMERS.slice(data.jobs.size())
	if data.ordered:
		data.ordered = false
		data.powered = true
	data.elapsed += 31.0
	return tick(0.0)


func receipt(id: int) -> Dictionary:
	var ticket := job(id)
	if ticket.is_empty():
		return {}
	if ticket.paid:
		return ticket.slip.duplicate(true)
	if not ticket.repair.tested:
		return {}
	var late: bool = ticket.late if ticket.ready else (data.day > ticket.day or closed())
	return _quote(ticket, data.day, late)


func _quote(ticket: Dictionary, day: int, late: bool) -> Dictionary:
	# Only a passed power test with a closed controller may reach this point.
	var checks: Array = ticket.repair.checks
	var checked := CONTROLS.all(func(control): return control in checks)
	var led := checks.has("led")
	var care := 20 if ticket.repair.routed else 4
	var verification := 2 + (7 if checked else 0) + (1 if led else 0)
	var score := 40 + 30 + care + verification
	var grade := "Unacceptable"
	var response := "I need you to take another look at this."
	var fee := QUOTE
	var tip := 0
	if score >= 99:
		grade = "Perfect"
		tip = roundi(QUOTE * 0.25)
		response = "Like new. You’ve earned every penny."
	elif score >= 95:
		grade = "Exceptional"
		response = "That feels great again."
	elif score >= 80:
		grade = "Good"
		response = "Thank you for getting it working again."
	elif score >= 60:
		grade = "Disappointing"
		fee = roundi(QUOTE * 0.5)
		response = "The power’s back, but did you check everything?"
	else:
		fee = 0
	return {
		"id": ticket.id, "name": ticket.name, "day": day,
		"score": score, "grade": grade, "fee": fee, "adjustment": fee - QUOTE,
		"tip": tip, "total": fee + tip, "late": late, "reputation": -5 if late else 0,
		"connection": 40, "reassembly": 30, "care": care, "verification": verification,
		"routed": ticket.repair.routed, "checked": checked, "led": led, "response": response
	}


func pay() -> String:
	if data.pickups.is_empty():
		return "Wait for a customer to return with a claim ticket."
	var first: Dictionary = data.pickups.front()
	if data.carried != first.id:
		return "Bring #%03d for %s from the shelf." % [first.id, first.name]
	var ticket := job(data.carried)
	if ticket.paid or not ticket.ready or not ticket.repair.tested or not _valid_repair(ticket.repair):
		return "Retest and shelve this controller before pickup."
	var slip := receipt(ticket.id)
	ticket.paid = true
	ticket.slip = slip
	data.last = slip.duplicate(true)
	data.cents += slip.total
	data.rep += slip.reputation
	data.carried = 0
	data.pickups.pop_front()
	return ""


# The save uses plain Godot values so slot IDs, cents, flags and times retain
# their exact types. No objects are deserialized. Reject broken references
# before replacing any live data. This checks consistency, not authenticity.
func _valid_layout(layout: Dictionary) -> bool:
	if layout.size() != TOOLS.size() or not layout.has_all(TOOLS):
		return false
	var occupied: Array = []
	for slot in layout.values():
		if not slot is int or slot < 0 or slot > 11 or slot in occupied:
			return false
		occupied.append(slot)
	return true


func _subset(values: Array, allowed: Array) -> bool:
	var seen: Array = []
	for value in values:
		if value not in allowed or value in seen:
			return false
		seen.append(value)
	return true


func _valid_repair(repair: Dictionary) -> bool:
	if not repair.get("stage") is String:
		return false
	for key in ["tested", "routed", "connected"]:
		if not repair.get(key) is bool:
			return false
	for key in ["turns", "checks", "removed"]:
		if not repair.get(key) is Array:
			return false
	if not repair.get("reopens") is int or repair.reopens < 0:
		return false
	if not _subset(repair.checks, CONTROLS + ["led"]) or not _subset(repair.removed, MODULES):
		return false
	if repair.has("samples"):
		if not repair.tested or not repair.samples is Dictionary:
			return false
		for key in repair.samples:
			var bits:Variant = repair.samples[key]
			if key not in CONTROLS or not bits is int or bits < 0 or bits > 15:
				return false
	if repair.turns.size() != 4:
		return false
	for turns in repair.turns:
		if not turns is int or turns < 0 or turns > 2:
			return false
	if repair.routed and not repair.connected:
		return false
	if not repair.checks.is_empty() and not repair.tested:
		return false
	if repair.tested and repair.stage != "test":
		return false
	if "board" in repair.removed and repair.removed.size() != MODULES.size():
		return false
	if repair.stage == "inside":
		return repair.turns.count(0) == 4 and (repair.removed.is_empty() or not repair.connected)
	if not repair.removed.is_empty():
		return false
	match repair.stage:
		"diagnose":
			return repair.turns.count(2) == 4 and not repair.connected
		"loosen":
			return true
		"tighten":
			return repair.connected
		"test":
			return repair.turns.count(2) == 4 and repair.connected
	return false


func _valid_ticket(ticket: Dictionary, id: int, state: Dictionary) -> bool:
	if not ticket.get("id") is int or ticket.id != id:
		return false
	if not ticket.get("name") is String or ticket.name != CUSTOMERS[id - 1]:
		return false
	if not ticket.get("bay") is int or ticket.bay != id:
		return false
	if not ticket.get("day") is int or ticket.day < 1 or ticket.day > state.day:
		return false
	for key in ["tray", "ready", "late", "arrived", "paid"]:
		if not ticket.get(key) is bool:
			return false
	if not ticket.get("repair") is Dictionary or not _valid_repair(ticket.repair):
		return false
	if not ticket.get("arrival") is float or not is_finite(ticket.arrival):
		return false
	if ticket.arrival != -1.0 and (ticket.arrival < 10 or ticket.arrival > state.elapsed + 30):
		return false
	if ticket.arrived != (ticket.arrival >= 0.0 and ticket.arrival <= state.elapsed):
		return false
	if ticket.tray and (ticket.id == state.carried or ticket.repair.stage != "diagnose" or ticket.arrival >= 0.0):
		return false
	if ticket.ready and (not ticket.repair.tested or ticket.arrival < 0.0):
		return false
	if ticket.late and not ticket.ready:
		return false
	if not ticket.get("slip") is Dictionary:
		return false
	if not ticket.paid:
		return ticket.slip.is_empty()
	if ticket.id == state.carried or not ticket.ready or not ticket.arrived:
		return false
	if not ticket.slip.get("day") is int or ticket.slip.day < ticket.day or ticket.slip.day > state.day:
		return false
	return ticket.slip == _quote(ticket, ticket.slip.day, ticket.late)


func _valid(state: Dictionary) -> bool:
	if not state.get("version") is int or state.version != FORMAT:
		return false
	if not state.get("last") is Dictionary:
		return false
	for key in ["tech", "ordered", "powered"]:
		if not state.get(key) is bool:
			return false
	for key in ["jobs", "queue", "pickups", "delays"]:
		if not state.get(key) is Array:
			return false
	for key in ["cents", "rep", "carried", "day", "driver_cost"]:
		if not state.get(key) is int:
			return false
	for key in ["time", "elapsed"]:
		if not state.get(key) is float or not is_finite(state[key]) or state[key] < 0.0:
			return false
	if state.day < 1 or state.time > DAY_SECONDS or (not state.tech and state.time > 0.0):
		return false
	if not state.get("layout") is Dictionary or not _valid_layout(state.layout):
		return false
	if state.jobs.size() > CUSTOMERS.size() or state.carried < 0 or state.carried > state.jobs.size():
		return false
	if state.delays.size() != CUSTOMERS.size():
		return false
	for delay in state.delays:
		if not delay is int or delay < 10 or delay > 30:
			return false
	var remaining := [] if state.time >= DAY_SECONDS else CUSTOMERS.slice(state.jobs.size())
	if state.queue != remaining:
		return false
	if state.powered and state.ordered:
		return false
	if state.driver_cost not in [0, DRIVER_PRICE, DRIVER_PRICE + RUSH_FEE]:
		return false
	if (state.driver_cost != 0) != (state.ordered or state.powered):
		return false
	if state.ordered and state.driver_cost != DRIVER_PRICE:
		return false
	var cash := OPENING_CASH - int(state.driver_cost)
	var reputation := 50
	var receipts: Array = []
	for i in state.jobs.size():
		var ticket: Variant = state.jobs[i]
		if not ticket is Dictionary or not _valid_ticket(ticket, i + 1, state):
			return false
		if ticket.paid:
			receipts.append(ticket.slip)
			cash += ticket.slip.total
			reputation += ticket.slip.reputation
	if cash < 0 or state.cents != cash or state.rep != reputation or state.pickups != _arrivals(state):
		return false
	return state.last.is_empty() if receipts.is_empty() else state.last in receipts


func save_game() -> String:
	if not _valid(data):
		return "Save stopped. Check the ticket, parts and tool layout."
	var path := ProjectSettings.globalize_path(save_path)
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return "Could not open the save file."
	var stored := file.store_var(data)
	file.flush()
	var error := file.get_error()
	file.close()
	if not stored or error != OK or DirAccess.rename_absolute(temp, path) != OK:
		return "Could not finish saving the shift."
	return ""


func load_game() -> String:
	if not FileAccess.file_exists(save_path):
		return "No saved shift."
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null or file.get_length() < 8 or file.get_length() > 1048576:
		return "Could not read the saved shift."
	# A truncated payload should never be passed to the Variant decoder.
	if file.get_32() != file.get_length() - 4:
		return "The saved shift is incomplete."
	file.seek(0)
	var snapshot: Variant = file.get_var(false)
	file.close()
	if not snapshot is Dictionary or not _valid(snapshot):
		return "This shift has an invalid or incompatible save."
	data = snapshot
	return ""
