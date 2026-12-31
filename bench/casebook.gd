extends RefCounted
## All scale readings belong to the fictional bench simulator. The test fixture
## uses a synthetic common bus to compare cards across otherwise unlike devices.
const Catalog = preload("res://shop/catalog.gd")
const PROBES:=["supply","path","visual","response","load"]
const Modules=preload("res://bench/modules.gd")
const WORK:=["original","contacts","harness","link","card","module"]
const ISSUES:=[
	["original"],["contacts"],["harness"],["link"],["card"],
	["harness","link"],["contacts","card"],["module"]]
const SHARED:=["Oxidized contacts","Loose harness","Cracked link","Failed card","Harness + link","Contacts + card"]
# Diagnosis, visual comparison, functional test and what the underlying principle teaches.
const LOCAL:={
"pad":["Battery lead","The white plug is proud of its keyed socket.","Power light stays dark. No receiver link.","Trace energy from the source. A plug can look connected while its contacts sit just short of the socket."],
"console":["Blocked fins","A dark mat spans the cooler fins.","Fan reports speed but the air barely moves.","A spinning fan tells you its motor works. It cannot prove air is making it through the fins."],
"pc":["Dry die contact","The contact imprint stops halfway across the lid.","Temperature rises fast even with a spinning fan.","Heat has to cross the gap between two surfaces. A broken contact pattern can limit transfer even with clear fins."],
"tv":["Creased flex","A fold runs across the panel ribbon.","Horizontal bands repeat across all four patterns.","A flex cable carries many parallel signals. A crease can interrupt some lines and leave the rest working."],
"mouse":["Wheel encoder","Dust clings to the slotted wheel.","The wheel loses every third pulse.","An encoder turns motion into a sequence of pulses. A missed transition can look like a reversal."],
"radio":["Aerial terminal","The aerial eyelet is off its brass stud.","The tuner scans. It finds no stations.","Start at the edge of the signal path. A working tuner still needs an input from the aerial."],
"router":["Loose coax leads","Both antenna plugs sit at an angle.","Midway drops replies. None return at far.","A nearby receiver can mask loose antenna leads. A weak path through both connectors loses replies even at the middle mark."],
"player":["Drive belt","The belt rides outside the pulley groove.","Motor turns but the second reel stands still.","Compare input motion with output motion. The belt transfers torque between the pulleys."],
"camera":["Sensor flex","The sensor ribbon sits outside its guide.","Stored pictures work. Live preview stays black.","A working display rules out many causes. Compare the live image path with stored image playback."],
"keyboard":["Key stabilizer","One end of the wire rides above its keeper.","Space reports held after release. Letters return.","A wide key needs both ends to travel together. Compare the pressed event with the release event."],
"speaker":["Woofer lead","The woofer plug sits clear of the white socket.","High tones pass. The low sweep disappears.","Compare the low and high parts of the signal. One driver can fail while another continues playing."],
"reader":["Page key film","Residue covers the forward contact.","Refresh works. Only page forward is silent.","Compare two switches that share a circuit. A single missing event points to a local path."],
"phone":["Port debris","Debris sits inside the port guard.","A movement cycle drops the data link.","A plug can supply power and still miss a data contact. Compare the two paths before changing a board."],
"tablet":["Digitizer flex","The wide strip has slipped past its guide.","A pen stroke breaks across the same strip.","A repeatable gap at the same coordinate points to a sensor row or its connection."],
"arcade":["Return spring","One spring foot lies outside the bracket.","The left switch stays down at center.","A switch can stay active because of a mechanical load. Check how it returns to the center."],
"handheld":["Debris under stick tab","A crumb raises the right locating tab.","The right axis idles 24 percent off center.","Read the resting position before pushing to the stops. Trapped debris can offset the center even with no input."],
"synth":["Keybed ribbon","The end of the keybed ribbon is skewed.","The upper octave is silent. Pads still sound.","When adjacent keys go quiet together, look for a path they share."],
"laptop":["Memory seating","One memory retaining clip is out of line.","One of two banks answers. Only 8 GB detected.","A second bank gives you a reference. Compare detection and seating on both sides."],
"mini":["Fan intake","A dust pad touches the fan blades.","No stable fan speed under test load.","A stalled intake produces a different speed trace from poor heat transfer. Check the speed signal first."],
"gpu":["Cooler contact","The thermal imprint is thin at one edge.","Clock speed drops when a local hot spot forms.","A local hot spot and a cool edge can share a cooler. Compare contact and the pressure across the chip."]
}
const DIARY:=[
	["Local assemblies","Verify the supporting circuits before blaming the main card. A device can fail at a single moving part, lead or sensor."],
	["Contact resistance","A thin film adds resistance. A small current can pass, then the voltage at the far side sags when demand rises. Compare the contact path with the load response."],
	["Harness seating","A cable can look aligned from above. A shifted witness mark and a missing feed at the receiving end tell a different story."],
	["Broken paths","An open path interrupts current. Compare the rail upstream with the reading across the isolated link. OL means the meter is beyond its range."],
	["Card faults","The support path can pass while the circuit it feeds fails. Compare the rail, continuity and a response under load before replacing a card."],
	["Two breaks","One fault can hide a second. Trace the feed and the isolated board path separately. A good upstream reading alone cannot prove either branch."],
	["Interacting faults","A weak contact and a failing card can affect the same measurement. Compare path resistance with how the card responds as demand changes."]
]
static func options(kind:String)->Array:
	return [LOCAL[kind][0]]+SHARED+[Modules.DATA[kind][Modules.NAME]]

static func title(kind:String,v:int)->String:
	return options(kind)[v]

static func lesson_key(kind:String,v:int)->String:
	if v==7:return Modules.key(kind)
	return kind if v==0 else "circuit"+str(v)

static func lesson(kind:String,v:int)->String:
	if v==7:return Modules.DATA[kind][Modules.LESSON]
	return LOCAL[kind][3] if v==0 else DIARY[v][1]

