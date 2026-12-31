extends RefCounted
## Context copy is derived from evidence and physical state. The Engineering
## route never identifies a module before the player's recorded diagnosis.
const C=preload("res://specialists/catalog.gd")
const K=C.Kit
const Lab=C.Lab
const TRACK:=["","Restitution","Field service","Orbital lab","First contact"]
const DEVICE:={
	"loop":"Turn the lower-left wheel to 3, 5 or 7. Read the reel speed.",
	"glow":"Use the lamp’s R, G or B button. Compare the light from each colour.",
	"vista":"Drag the orange slider under the picture to a numbered frame.",
	"gust":"Slide the air gate to a mark. Check the cups and the tachometer.",
	"level":"Move the cradle to a test angle. Compare the pointer with the tilt.",
	"pen":"Pull the bellows handle to a stroke mark. Compare the pen travel.",
	"iris":"Turn the lens ring to a stop. Compare the light from the test star.",
	"halo":"Turn the index wheel. Check where the sample actually stops.",
	"sun":"Pull the gold tab to an angle mark. Compare the wing output.",
	"whorl":"Turn the pearl ring to a moon. Count the arcs that light up.",
	"reef":"Press a spire. Count the lights that answer it.",
	"atlas":"Carry the star to a gate and compare the new constellation.",
	"beacon":"Drag the glint to a horizon. Watch for a reply from the sky."
}
const SCAN:=["",
	"Turn BAND until the bright line meets the central slit.",
	"Slide the orange tab until the crosshair finds the heat source.",
	"Turn FOCUS until the two rings sit on top of each other.",
	"Turn PHASE until the two peaks meet."
]
const PRINCIPLE:=["",
	"The stand converts module output into light. A weak signal shifts the peak below its range.",
	"The camera stores the rise under load. Each part has its own limit. Check for excess heat.",
	"The instrument counts scattered light. A high count means less light reaches the detector.",
	"Aligned peaks reveal the delay in degrees. Compare that angle with the reference band."
]
const SIGN:=["",
	"One module is out. A normal reading clears its whole path.",
	"One or two modules may be out. Test each against its own temperature limit.",
	"Two modules share the loss. Look for stray light beyond the reference.",
	"Two modules are faulty. One fault can affect several paths."
]
const TOOL:={
	"drive":"Turn the slot until its white line meets the mint index.",
	"ribbon":"Slide each clamp until its stripe meets both contact marks.",
	"clean":"Sweep across each strip from one end to the other.",
	"bridge":"Touch the bond points in the order shown. A stray contact breaks the path.",
	"orbit":"Drag each white notch onto its amber pair. Each ring pulls the next in reverse.",
	"weave":"Touch each pearl in the order of the returning signal.",
	"chorus":"Press the three lower pearls. Match each blue bar to its amber line. Each key also lifts its right neighbour."
}
const LEFT:=["","Peak shift","Excess rise","Scatter","Phase drift"]

static func inspecting(s:Dictionary)->bool:
	return s.isolated and s.open and s.tray==-1

static func complete(s:Dictionary)->bool:
	return s.signed and s.fixed==s.marked

static func posted(s:Dictionary)->bool:
	# A selection rejected before the Cozy comparison was added may still
	# fit the current readings. In that case, offer the comparison first.
	return s.marked!=0 and bool(s.refused&(1<<s.marked)) and C.next_evidence(s)==""

static func review(s:Dictionary)->String:
	if s.marked not in K.pool(s.id):
		if s.id=="beacon":return "Check the readings for all three modules."
		match K.tier(s.id):
			1:return "Mark one suspect module for this instrument."
			2:return "Mark one or two suspect modules for this instrument."
			_:return "Mark two suspect modules for this instrument."
	var conflict:int=(s.marked^K.faults(s.id,s.roll))&s.scans
	if conflict&s.marked:return "A marked module’s scan is within tolerance."
	if conflict:return "An unmarked module’s scan is outside tolerance."
	if C.failed(s)&~K.failing(s.id,s.marked):
		return "A weak output has no marked module on its path."
	return "A marked module lies on a path that tested normally."

static func mode(s:Dictionary,pane:int)->String:
	if s.proof==7:return "verified"
	if pane!=-1:return "reader"
	if s.tray!=-1:return "well"
	if s.open:return "modules"
	if s.isolated:return "hatch"
	if complete(s):return "retest"
	return "test"

static func scan_value(s:Dictionary,n:int,current:bool)->int:
	var faults:=K.faults(s.id,s.roll)
	if current:faults&=~s.fixed
	return K.reading(s.id,s.roll,n,faults)

static func trial_value(s:Dictionary,n:int,current:=false)->int:
	var faults:=K.faults(s.id,s.roll)
	if current:faults&=~s.fixed
	return K.response(s.id,s.roll,n,faults)

static func controls(s:Dictionary)->String:
	var p:int=s.tray
	if not s.signed:return "Inspect freely. Return the card with FIT to record a diagnosis."
	if not (s.marked&(1<<p)):return "The measurements cleared this part. Use FIT to put it back."
	if s.fixed&(1<<p):return "Calibration held. Press FIT to return this card to its bay."
	return TOOL[K.repair(s.id,p)]

static func title(s:Dictionary,pane:int)->String:
	match mode(s,pane):
		"verified":return "Signal received" if s.id=="beacon" else "All checks passed"
		"reader":return K.TOOLS[K.tier(s.id)]
		"well":return K.module(s.id,s.tray)
		"modules":return "Service bay" if s.signed else "Inspection"
		"hatch":return "Reassembly" if complete(s) else "Rear cover"
		"retest":return "Final checks"
	return "Live test"

static func next_step(s:Dictionary,pane:int,glass:String,guide:bool)->String:
	match mode(s,pane):
		"verified":return "Every measured output now matches its reference."
		"reader":
			if glass!="":return "Reading locked. Compare it with the reference and return to the board."
			return SCAN[K.tier(s.id)]
		"well":
			if s.signed and s.marked&(1<<s.tray) and not (s.fixed&(1<<s.tray)):
				return "Press SET to check the adjustment, then FIT to return the module."
			return controls(s)
		"modules":
			if complete(s):return "Drag the cover grip down onto the bay."
			if s.signed:return "Pull a marked catch down to lift its module. Check every affected part."
			if posted(s):return review(s)
			if guide and not s.tech and C.next_evidence(s)=="":
				return "Check the recorded response against "+K.codes(K.faults(s.id,s.roll))+"."
			if not C.failed(s) or K.count(s.survey)<C.min_trials(s):
				return "Need more live readings? Pull the cover down, turn the keepers clockwise and switch on."
			var issue:=C.next_evidence(s)
			if issue:
				if K.count(s.scans)>=C.min_scans(s):return issue
				return "Select a module to scan. Pull its catch down to inspect the underside."
			return "Mark the suspect modules in the log. A normal result clears its whole path."
		"hatch":
			if complete(s):
				if s.locks:return "Turn each loose keeper clockwise to secure the cover."
				return "Switch on at the right to check the whole instrument."
			if not C.failed(s) or K.count(s.survey)<C.min_trials(s):
				if not s.locks:return "Switch on for live tests. Release the keepers to inspect the modules."
				if s.locks==C.full_mask(s.id):return "Lift the centre grip to inspect. For live tests, secure the cover and switch on."
				return "Release all keepers to inspect. For live tests, secure the cover and switch on."
			if s.locks==C.full_mask(s.id):return "Drag the centre grip up to lift the cover."
			return "Turn the keepers a quarter turn counterclockwise to release the cover."
		"retest":return "Run all three settings again. Every reading must match its reference."
	if s.signed:return "Switch off to finish restoring the open fault."
	if not s.survey:return DEVICE[s.id]
	if not C.failed(s):return "Good result. Try another setting to reproduce the complaint."
	if K.count(s.survey)<C.min_trials(s):return "Check a different setting to narrow down the fault."
	return "Compare another setting or use the orange switch to isolate and turn the device."

# Resolve an explicit request from the visible job, including restored
# sessions. This never consults hidden fault masks or a calibration target.
static func instruction(s:Dictionary,pane:int,glass:String,control:="")->String:
	var tier:=K.tier(s.id)
	var tested:=C.failed(s) and K.count(s.survey)>=C.min_trials(s)
	match mode(s,pane):
		"verified":return "spec_done"
		"reader":
			if glass:return "spec_read"
			return "spec_reader" if tier==1 else "spec"+str(tier)
		"well":
			if not active_tools(s):return "spec_seat"
			if control=="bond":return "spec_set"
			return "spec_"+K.repair(s.id,s.tray)
		"modules":
			if complete(s):return "spec"+str(tier)+"_check"
			if s.signed:return "spec_lift"
			if not tested:return "spec_lower"
			if posted(s):return "spec_review"
			return "spec_modules" if C.next_evidence(s) else "spec_compare"
		"hatch":
			if complete(s) or not tested:
				return "spec_secure" if s.locks else "spec_on"
			return "spec_uncover" if s.locks==C.full_mask(s.id) else "spec_release"
		"retest":return "spec_"+s.id
	if s.signed or tested:return "spec_off"
	if s.survey:return "spec_more"
	return "spec_"+s.id

static func sequence(s:Dictionary)->String:
	var symbols:=PackedStringArray()
	for n in Lab.sequence(s,s.tray):symbols.append(str(n+1))
	return "   ".join(symbols)

static func conclusion(s:Dictionary)->String:
	if s.id=="beacon":return "All three scans are in. Mark each module outside its band."
	return SIGN[K.tier(s.id)]

static func rerun(s:Dictionary)->String:
	var carried:int=s.proof if complete(s) else s.survey
	var choices:=PackedStringArray()
	for i in 3:
		if not (carried&(1<<i)):choices.append(K.mark(s.id,i))
	return "  ·  ".join(choices)

static func active_tools(s:Dictionary)->bool:
	return s.tray!=-1 and s.signed and bool(s.marked&(1<<s.tray)) and not (s.fixed&(1<<s.tray))

