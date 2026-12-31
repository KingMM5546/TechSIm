extends SceneTree
## Headless electrical regression. No scene, user preferences or saves.
const Scope = preload("res://bench/signalscope.gd")
const Catalog = preload("res://shop/catalog.gd")
const Diagnosis = preload("res://bench/diagnosis.gd")
const Parts = preload("res://bench/teardown.gd")
const Micro = preload("res://bench/micro.gd")
const Repair = preload("res://bench/repair.gd")
const Service = preload("res://bench/service.gd")

# Expected effects of local and module complaints on the three labeled
# intervals. Matching by label catches a swapped sensor or swapped pulse.
const SYMPTOMS := {
	"pad":[["Buttons","Rumble L","Rumble R"],["Rumble R"]],
	"mouse":[["Wheel"],["Tracking"]],
	"radio":[["Lock","Audio"],["Audio"]],
	"keyboard":[["Space","Release"],["Letter","Space","Release"]],
	"console":[["Airflow","Cooling"],["Fan","Airflow","Cooling"]],
	"pc":[["Cooling"],["RAM B"]],
	"player":[["Play","Rewind"],["Motor","Play","Rewind"]],
	"router":[["Near","Far"],["Far"]],
	"arcade":[["Center"],["Diagonal"]],
	"camera":[["Live"],["Store"]],
	"tv":[["Lines"],["Columns"]],
	"speaker":[["Low"],["Mid"]],
	"handheld":[["Center"],["Right X"]],
	"phone":[["Motion"],["Data","Motion"]],
	"tablet":[["Stroke"],["Hold"]],
	"laptop":[["RAM B"],["Fan R"]],
	"reader":[["Next"],["Refresh"]],
	"synth":[["High key"],["Voice B"]],
	"mini":[["Intake","Fan RPM","Cooling"],["Intake","Fan RPM","Cooling"]],
	"gpu":[["Clock","Cooling"],["Frame"]],
}

var context := ""
var checks := 0
var failed := 0
var shots := 0
var time_us := 0

func expect(ok:bool, text:String):
	checks += 1
	if ok: return
	failed += 1
	if failed <= 12: printerr("FAIL ", context, "  ", text)

func _capture(r:Dictionary, reference:=false) -> Dictionary:
	var previous := r.duplicate(true)
	var start := Time.get_ticks_usec()
	var model := Scope.make(r, reference)
	time_us += Time.get_ticks_usec()-start
	shots += 1
	expect(previous == r, "scope never alters the ticket")
	return model

func _ticket(kind:String, v:int, serial:int) -> Dictionary:
	var r := Repair.fresh() if kind == "pad" else Service.fresh(kind)
	r.casefile = Diagnosis.fresh(v, true, false, serial)
	r.teardown = Parts.fresh(kind)
	return r

func _retest(r:Dictionary, work:Array):
	r.casefile.diagnosed = true
	r.stage = "test"
	r.connected = "original" in work or (not r.has("kind") and Parts.alternate(r))
	r.routed = r.connected
	if r.has("kind"):
		r.applied = true
		r.step = Service.STEPS[r.kind].size() if r.connected else 0
	r.teardown.work = work.duplicate() if Parts.alternate(r) else []

func _at(model:Dictionary, jack:int, fraction:float) -> float:
	return Scope.volt(model, jack, fraction*Scope.period_ms(model))

func _dark(model:Dictionary, first:int) -> bool:
	for jack in range(first, 6):
		for i in 64:
			if _at(model, jack, float(i)/64) != 0.0: return false
	return true

func _bounds(model:Dictionary, jack:int) -> Vector2:
	var result := Vector2(INF, -INF)
	for i in 256:
		var v := _at(model, jack, float(i)/256)
		result.x = minf(result.x, v)
		result.y = maxf(result.y, v)
	return result

func _frame(model:Dictionary, powered:bool):
	var period := Scope.period_ms(model)
	expect(period >= 3 and period <= 20, "fixture period")
	expect(model.events.size() == 3, "three transducer events")
	for label in model.events:
		expect(label is String and 1 <= label.length() and label.length() <= 8, "compact label")
	for jack in 6:
		var bounded := true
		var wrapped := true
		for i in 133:
			# Noninteger offsets and times before trigger exercise interpolation.
			var t := (i-90.37)*period/97.0
			var v := Scope.volt(model, jack, t)
			bounded = bounded and is_finite(v) and v >= 0.0 and v < 5.1
			wrapped = wrapped and absf(v-Scope.volt(model, jack, t+87*period)) < 0.00001
		expect(bounded and wrapped, "finite periodic jack %d" % jack)
		expect(absf(_at(model, jack, -0.000001)-_at(model, jack, 0.000001)) < 0.0001, "continuous at boundary")
	var last := _at(model, 5, 0)
	var crossings := 0
	var data_peak := 0.0
	for n in range(1, 513):
		var t := float(n)/512.0
		var now := _at(model, 5, t)
		if last < 1.5 and now >= 1.5:
			crossings += 1
			expect(absf(t-0.08) < 0.004, "sync phase")
		if t >= 0.145: data_peak = maxf(data_peak, now)
		last = now
	expect(data_peak < 1.4, "data stays below trigger")
	expect(crossings == int(powered), "one sync per live frame, none while dark")

func _normal(model:Dictionary):
	_frame(model, true)
	for jack in 4:
		var limits := _bounds(model, jack)
		expect(limits.x > 4.8 and limits.y < 5.2, "5 V reference jack %d" % jack)
		expect(limits.y-limits.x >= 0.025, "AC coupling has ripple to resolve")
	var rail := _bounds(model, 4)
	expect(rail.x > 3.25 and rail.y < 3.32, "C1 regulation")
	var rise := _at(model, 0, 0.52)-_at(model, 3, 0.52)
	expect(rise > 0.09 and rise < 0.22, "fixture pulse across J1 P1 L1")
	expect(_at(model, 0, 0.20)-_at(model, 3, 0.20) < 0.008, "idle drop")
	expect(_at(model, 5, 0.10) > 3.0, "tall marker")
	for event in [0.27,0.52,0.77]:
		expect(_at(model, 5, event) > 0.74, "each event present")
	for gap in [0.16,0.395,0.645,0.96]:
		expect(_at(model, 5, gap) < 0.09, "idle gaps between markers")
	expect(Scope.volt(model, -1, 0.1) == 0.0 and Scope.volt(model, 6, 0.1) == 0.0, "invalid jacks")
	expect(Scope.volt(model, 5, NAN) == 0.0 and Scope.volt(model, 0, INF) == 0.0, "invalid cursor")

func _changed_events(model:Dictionary, reference:Dictionary) -> Array:
	var changed := []
	for event in 3:
		var peak := 0.0
		for n in range(-29,30):
			var t := 0.27 + event*0.25 + n*0.004
			peak = maxf(peak, absf(_at(reference, 5, t)-_at(model, 5, t)))
		if peak > 0.18: changed.append(model.events[event])
	return changed

func _fault(r:Dictionary, model:Dictionary, reference:Dictionary):
	var v:int = r.casefile.variant
	var dead:bool = v in [2,3,5] or (v == 0 and not r.has("kind"))
	_frame(model, not dead)
	expect(model.events == reference.events and model.period == reference.period, "no hint in channel metadata")
	expect(model.waves[0] == reference.waves[0], "external unaffected")
	expect(model.waves[5] != reference.waves[5], "fault changes return event or removes carrier")
	var idle := _at(model, 1, 0.158)
	expect(absf(idle-float(Diagnosis.reading(r, "supply").value)) < 0.022, "idle agrees with supply meter")
	if v in [0,7]:
		var wanted:Array = SYMPTOMS[Parts.name_of(r)][int(v == 7)]
		expect(_changed_events(model, reference) == wanted, "affected event labels "+str(wanted))
	if dead:
		if v == 0: expect(_dark(model, 1), "no pack feed")
		elif v == 3: expect(_at(model, 2, 0.52) > 4.9 and _dark(model, 3), "open link downstream only")
		else: expect(idle >= 0.10 and idle <= 0.20 and _dark(model, 4), "harness residual")
		return
	if v in [0,7]:
		expect(_bounds(model, 4).x > 3.24, "local issue with regulated feed")
		return
	var edge:bool = v in [1,6]
	var card:bool = v in [4,6]
	var open := r.duplicate(true)
	open.stage = "inside"
	var loom := float(Parts.probe(open, "td_wire")[0])
	open.teardown.out = ["td_main"]
	var current := (_at(model, 0, 0.52)-_at(model, 1, 0.52))/loom
	var measured := (_at(model, 1, 0.52)-_at(model, 2, 0.52))/current
	var link := (_at(model, 2, 0.52)-_at(model, 3, 0.52))/current
	expect(absf(measured-float(Diagnosis.reading(r, "path").value)) < 0.001, "on-load V/I agrees with isolated path")
	expect(absf(measured-float(Parts.probe(open, "td_edge")[0])) < 0.001, "on-load P1 matches board spot")
	expect(absf(link-float(Parts.probe(open, "td_link")[0])) < 0.001, "on-load L1 matches board spot")
	expect((_at(model, 2, 0.52) < 3.55) == edge, "P1 droop on large series resistance")
	expect((_at(model, 4, 0.52) < 3.03) == edge, "contact loss follows load pulse")
	expect((_at(model, 5, 0.52) < 0.10) == edge, "middle event follows headroom")
	for event in [0.27,0.77]:
		var extra_feed := _at(reference, 1, event)-_at(model, 1, event)
		expect((extra_feed > 0.003) == card, "local current limit reflects upstream")
		expect((_at(model, 4, event) < 2.2) == card, "card current-limits locally")
		expect((_at(model, 5, event) < 0.10) == card, "outer event follows C1")

func _joint(r:Dictionary, broken:Dictionary, reference:Dictionary):
	# A stale work list cannot override the physical state of an L1 joint.
	r.micro = Micro.fresh()
	for id in Micro.SETUP: Micro.toggle(r.micro, id)
	for j in 2: Micro.finish_heat(r.micro, "wick", j, 65.0, false)
	Micro.transfer(r.micro, "board", "tray")
	Micro.transfer(r.micro, "tray", "board")
	for j in 2:
		Micro.flux(r.micro, j)
		Micro.finish_heat(r.micro, "solder", j, 65.0, false)
		expect(_capture(r) == broken, "incomplete or unverified L1 cannot feed")
	expect(Micro.verify(r.micro) == "pass" and Micro.valid(r.micro), "fixture joint verified")
	expect(_capture(r) == reference, "verified L1 restores the frame")
	Micro.finish_heat(r.micro, "wick", 0, 65.0, false)
	expect(_capture(r) == broken, "reopened pad loses feed")

func _device(kind:String, serial:int) -> float:
	context = kind
	var reference := _capture(_ticket(kind, 0, serial), true)
	_normal(reference)
	var incoming := []
	for v in 8:
		context = "%s v%d" % [kind,v]
		var r := _ticket(kind, v, serial)
		var model := _capture(r)
		incoming.append(model)
		_fault(r, model, reference)
		expect(_capture(r) == model, "stable frame on revisit")
		expect(_capture(r, true) == reference, "healthy comparison independent of incoming complaint")
		_retest(r, [])
		expect(_capture(r) == model, "no automatic cure from reopening")
		# A completed, unrelated action must not fix the complaint, even
		# after reopening. The scope also ignores guesses and known answers.
		r.teardown.work.append("module" if v != 7 else "card")
		r.casefile.rejected = [1,2]
		r.casefile.before = {"path":true}
		expect(_capture(r) == model, "no phantom repair from a guess or unrelated work")
		if v == 5 or v == 6:
			var residual := [3,2] if v == 5 else [4,1]
			for i in 2:
				_retest(r, [Parts.required(r)[i]])
				expect(_capture(r) == incoming[residual[i]], "remaining issue alone after partial repair")
		_retest(r, Parts.required(r))
		expect(Diagnosis.case_fixed(r) and not Diagnosis.reading(r, "response").suspect, "ticket repaired")
		expect(_capture(r) == reference, "repaired and reference exactly equal")
		if kind == "pad": r.connected = false
		else: r.applied = false
		var unplugged := _capture(r)
		expect(_dark(unplugged, 1) and _at(unplugged, 0, 0.52) > 4.9, "physical feed takes priority")
		expect(_capture(r, true) == reference, "reference remains powered")
		if v == 3:
			_retest(r, ["link"])
			_joint(r, model, reference)
	context = kind
	expect(incoming[2] == incoming[5], "loose J1 conceals broken L1 until J1 works")
	expect(incoming[0].waves[5] != incoming[7].waves[5], "local and module signatures differ")
	var original:String = reference.events[0]
	reference.events[0] = "edited"
	expect(_capture(_ticket(kind, 0, serial), true).events[0] == original, "independent events")
	return Scope.period_ms(reference)

func _corners():
	# Exercise the lowest/highest diagnostic currents at every serial trim.
	# In particular, the smallest load still needs to show a resistive edge.
	for kind in ["mouse","gpu"]:
		for serial in range(1, 6):
			context = "%s trim %d" % [kind,serial%5]
			var reference := _capture(_ticket(kind, 0, serial), true)
			_normal(reference)
			for v in [1,4,6]:
				var r := _ticket(kind, v, serial)
				_fault(r, _capture(r), reference)
				r.stage = "inside"
				expect(_dark(_capture(r), 1), "isolated for teardown")
				expect(_capture(r, true) == reference, "reference independent of isolation")

func _initialize():
	if not OS.has_feature("editor") or not OS.get_cmdline_user_args().has("--fixture"):
		quit(2)
		return
	var periods := []
	for kind in Catalog.DEVICE:
		var period := _device(kind, periods.size()+1)
		expect(period not in periods, "independent fixture cadence")
		periods.append(period)
	expect(periods.size() == 20, "twenty devices")
	_corners()
	print("Scope  ",periods.size()," devices x 8 tickets  ",shots," frames  ",checks," checks  ",failed," errors")
	print("Mean frame synthesis %.3f ms" % (float(time_us)/shots/1000.0))
	quit(0 if failed == 0 else 1)
