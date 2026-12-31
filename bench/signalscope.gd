extends RefCounted
## The simulator's fixture samples one repeating frame. Each channel is a
## voltage relative to fixture ground, with no offset, gain or UI coupling.
## The return line encodes normalized sensor events for the fixture.
const Diagnosis = preload("res://bench/diagnosis.gd")
const Parts = preload("res://bench/teardown.gd")
const SAMPLES := 1024

enum Shape { PULSE, MOTOR, LEVEL, SWEEP }
enum Effect { OK, LOST, LOW, SKIP, CHATTER, SLOW, FADE, CLIP, OFFSET, HELD }
const CLEAN := [Effect.OK, Effect.OK, Effect.OK]
# Frame in ms, three event labels, envelopes, local and module deviations.
# The timing and labels always describe the instrument, never its findings.
const PROFILES := {
	"pad": [8.0, ["Buttons","Rumble L","Rumble R"], [Shape.PULSE,Shape.MOTOR,Shape.MOTOR],
		CLEAN, [Effect.OK,Effect.OK,Effect.CHATTER]],
	"mouse": [4.0, ["Click","Tracking","Wheel"], [Shape.PULSE,Shape.SWEEP,Shape.PULSE],
		[Effect.OK,Effect.OK,Effect.LOST], [Effect.OK,Effect.SKIP,Effect.OK]],
	"radio": [12.5, ["Scan","Lock","Audio"], [Shape.SWEEP,Shape.PULSE,Shape.LEVEL],
		[Effect.OK,Effect.LOST,Effect.LOST], [Effect.OK,Effect.OK,Effect.CHATTER]],
	"keyboard": [5.0, ["Letter","Space","Release"], [Shape.PULSE,Shape.PULSE,Shape.PULSE],
		[Effect.OK,Effect.HELD,Effect.LOST], [Effect.SKIP,Effect.SKIP,Effect.SKIP]],
	"console": [10.0, ["Fan","Airflow","Cooling"], [Shape.MOTOR,Shape.LEVEL,Shape.LEVEL],
		[Effect.OK,Effect.LOW,Effect.LOW], [Effect.FADE,Effect.FADE,Effect.LOW]],
	"pc": [6.25, ["RAM A","RAM B","Cooling"], [Shape.PULSE,Shape.PULSE,Shape.LEVEL],
		[Effect.OK,Effect.OK,Effect.LOW], [Effect.OK,Effect.SKIP,Effect.OK]],
	"player": [14.0, ["Motor","Play","Rewind"], [Shape.MOTOR,Shape.MOTOR,Shape.MOTOR],
		[Effect.OK,Effect.LOST,Effect.LOST], [Effect.CHATTER,Effect.SLOW,Effect.FADE]],
	"router": [9.6, ["Wired","Near","Far"], [Shape.PULSE,Shape.LEVEL,Shape.LEVEL],
		[Effect.OK,Effect.CLIP,Effect.LOW], [Effect.OK,Effect.OK,Effect.FADE]],
	"arcade": [8.333, ["Buttons","Center","Diagonal"], [Shape.PULSE,Shape.PULSE,Shape.PULSE],
		[Effect.OK,Effect.HELD,Effect.OK], [Effect.OK,Effect.OK,Effect.LOST]],
	"camera": [12.0, ["Live","Playback","Store"], [Shape.SWEEP,Shape.SWEEP,Shape.PULSE],
		[Effect.LOST,Effect.OK,Effect.OK], [Effect.OK,Effect.OK,Effect.CHATTER]],
	"tv": [11.111, ["Audio","Lines","Columns"], [Shape.LEVEL,Shape.SWEEP,Shape.SWEEP],
		[Effect.OK,Effect.CHATTER,Effect.OK], [Effect.OK,Effect.OK,Effect.CHATTER]],
	"speaker": [7.2, ["Low","Mid","High"], [Shape.LEVEL,Shape.LEVEL,Shape.LEVEL],
		[Effect.LOST,Effect.OK,Effect.OK], [Effect.OK,Effect.SKIP,Effect.OK]],
	"handheld": [6.667, ["Left X","Center","Right X"], [Shape.SWEEP,Shape.LEVEL,Shape.SWEEP],
		[Effect.OK,Effect.OFFSET,Effect.OK], [Effect.OK,Effect.OK,Effect.CLIP]],
	"phone": [4.8, ["Charge","Data","Motion"], [Shape.LEVEL,Shape.PULSE,Shape.PULSE],
		[Effect.OK,Effect.OK,Effect.LOST], [Effect.OK,Effect.SKIP,Effect.CHATTER]],
	"tablet": [10.667, ["Tap","Stroke","Hold"], [Shape.PULSE,Shape.SWEEP,Shape.LEVEL],
		[Effect.OK,Effect.SKIP,Effect.OK], [Effect.OK,Effect.OK,Effect.FADE]],
	"laptop": [9.0, ["RAM A","RAM B","Fan R"], [Shape.PULSE,Shape.PULSE,Shape.MOTOR],
		[Effect.OK,Effect.LOST,Effect.OK], [Effect.OK,Effect.OK,Effect.LOW]],
	"reader": [16.0, ["Back","Next","Refresh"], [Shape.PULSE,Shape.PULSE,Shape.SWEEP],
		[Effect.OK,Effect.LOST,Effect.OK], [Effect.OK,Effect.OK,Effect.SKIP]],
	"synth": [7.68, ["Low key","High key","Voice B"], [Shape.LEVEL,Shape.LEVEL,Shape.LEVEL],
		[Effect.OK,Effect.LOST,Effect.OK], [Effect.OK,Effect.OK,Effect.LOST]],
	"mini": [13.0, ["Intake","Fan RPM","Cooling"], [Shape.LEVEL,Shape.MOTOR,Shape.LEVEL],
		[Effect.LOW,Effect.CHATTER,Effect.LOW], [Effect.FADE,Effect.FADE,Effect.LOW]],
	"gpu": [5.5, ["Frame","Clock","Cooling"], [Shape.SWEEP,Shape.PULSE,Shape.LEVEL],
		[Effect.OK,Effect.FADE,Effect.LOW], [Effect.CHATTER,Effect.OK,Effect.OK]],
}

static func period_ms(model:Dictionary) -> float:
	return model.period

static func volt(model:Dictionary, jack:int, t_ms:float) -> float:
	if jack < 0 or jack > 5 or not is_finite(t_ms): return 0.0
	var period := period_ms(model)
	var sample := fposmod(t_ms, period) * SAMPLES / period
	var left := floori(sample)
	var wave:PackedFloat32Array = model.waves[jack]
	return lerpf(wave[left % SAMPLES], wave[(left + 1) % SAMPLES], sample - left)

# A rounded gate avoids jumps at the timebase and preserves sub-sample edges.
static func _gate(x:float, start:float, end:float, edge:float) -> float:
	return smoothstep(start-edge, start+edge, x) * (1.0-smoothstep(end-edge, end+edge, x))

static func _event(shape:int, effect:int, u:float) -> float:
	if effect == Effect.LOST: return 0.0
	if effect == Effect.HELD: return 1.17 * _gate(u, -0.57, 1.27, 0.062)
	if effect == Effect.SLOW: u = (u-0.31) * 1.22
	if absf(u) >= 1.0: return 0.0
	var peak := 0.0
	match shape:
		Shape.PULSE: peak = 1.17 * _gate(u, -0.57, 0.57, 0.062)
		Shape.MOTOR: peak = (1.02 + 0.103*cos(5.0*PI*u)) * _gate(u, -0.63, 0.77, 0.22)
		Shape.LEVEL: peak = 0.995 * (1.0-u*u)
		Shape.SWEEP: peak = (0.815 + 0.414*u) * _gate(u, -0.78, 0.78, 0.11)
	match effect:
		Effect.LOW: return peak * 0.28
		Effect.SKIP: return peak * (1.0-_gate(u, -0.18, 0.20, 0.05))
		Effect.CHATTER: return peak * (1.0-_gate(u, -0.40, -0.18, 0.05)-_gate(u, 0.1, 0.33, 0.05))
		Effect.FADE: return peak * (1.0-0.93*smoothstep(-0.41, 0.16, u))
		Effect.CLIP: return minf(peak, 0.46)
		Effect.OFFSET: return peak * 1.24
	return peak

# A 1.5 V DC rising trigger selects only the sync at 8% of a frame.
# Even full-scale transducer events stay below it. Event centers are
# spaced 0.25 frames apart at 27%, 52% and 77% of the same timebase.
static func _packet(x:float, shapes:Array, effects:Array) -> float:
	var slot := clampi(floori((x-0.145)*4.0), 0, 2)
	var u := (x-0.27-slot*0.25) / 0.09
	return 3.10*_gate(x, 0.08, 0.134, 0.006) + _event(shapes[slot], effects[slot], u)

static func make(r:Dictionary, reference:=false) -> Dictionary:
	var kind := Parts.name_of(r)
	var profile:Array = PROFILES[kind]
	var salt:int = r.get("casefile", {}).get("serial", 1) % 5
	var stage:String = r.get("stage", "diagnose")
	var pending := []
	if not reference:
		for id in Parts.required(r):
			if stage != "test" or not Parts.fixed(r, id): pending.append(id)

	# Intake fixtures supply the closed unit. At retest the actual pack lead
	# or service switch takes precedence over the original complaint.
	var live := stage in ["diagnose","isolate"]
	if stage == "test":
		live = r.get("connected", false) if kind == "pad" else r.get("applied", false)
	if kind == "pad" and "original" in pending: live = false
	if reference: live = true
	var harness_open:bool = "harness" in pending
	var link_open:bool = "link" in pending
	var limit:bool = "card" in pending
	var effects:Array = CLEAN
	var scale := 1.28 if limit else 1.0
	if "original" in pending:
		effects = profile[3]
		if kind == "player": scale = 0.61
		if kind == "speaker": scale = 0.57
	elif "module" in pending:
		effects = profile[4]

	# A small current-limited pulse exercises the path independently of
	# the power sweep. Each adjacent pair uses the same resistance as its
	# isolated board spot probe (J1 0.12 Ω, P1 serial trim, L1 0.09 Ω).
	var edge := 3.8 + salt*0.30 if "contacts" in pending else 0.16 + salt*0.04
	var pulse := (0.354 + 0.002*Diagnosis.watts(r)) * scale
	var idle := 5.0 + (salt-2)*0.02
	var phase := 0.41*salt + float(profile[0])
	var source := PackedFloat32Array()
	source.resize(SAMPLES)
	var j1 := source.duplicate()
	var p1 := source.duplicate()
	var l1 := source.duplicate()
	var c1 := source.duplicate()
	var response := source.duplicate()
	for n in SAMPLES:
		var x := float(n) / SAMPLES
		var ripple := 0.014*sin(8.0*TAU*x+phase) + 0.003*sin(19.0*TAU*x+salt)
		source[n] = idle + ripple
		if not live: continue
		if harness_open:
			# Feedthrough on the unpowered bus. With J1 open there is
			# insufficient excitation to resolve an additional open at L1.
			j1[n] = 0.11 + salt*0.02 + ripple*0.2
			p1[n] = j1[n]
			l1[n] = j1[n]
			continue
		if link_open:
			j1[n] = source[n]
			p1[n] = j1[n]
			continue
		var demand := _gate(x, 0.36, 0.65, 0.023)
		var amps := 0.012 + pulse*demand
		# Each current-limit cycle leaves a small matching notch in J1
		# and a much larger one after C1. Both use the same clock.
		var burst := 0.0
		var cycle := 0.0
		if limit:
			burst = _gate(x, 0.177, 0.363, 0.016) + _gate(x, 0.677, 0.863, 0.016)
			cycle = 0.5 + 0.5*sin(25.0*TAU*x+phase)
			amps += burst*(0.028 + 0.07*cycle)
		j1[n] = source[n] - 0.12*amps
		p1[n] = j1[n] - edge*amps
		l1[n] = p1[n] - 0.09*amps
		var logic := 3.30 + 0.009*sin(12.0*TAU*x+phase) - 0.05*amps
		# A resistive edge costs headroom under demand. A failing card
		# limits locally in the two outer slots, even with a good feed.
		logic = minf(logic, l1[n]-0.50)
		if limit: logic -= 0.06 + burst*(1.15 + 0.40*cycle)
		c1[n] = maxf(0.0, logic)
		var gain := smoothstep(3.03, 3.18, logic)
		response[n] = 0.067 + ripple*0.23 + gain*_packet(x, profile[2], effects)
	return {"period":profile[0], "events":profile[1].duplicate(), "waves":[source,j1,p1,l1,c1,response]}
