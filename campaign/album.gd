extends RefCounted
## Short first-person recollections, archived as the business grows.
const CHAPTERS=["","Keep the lights on","A key of my own","Field notes","The old tram depot","Flight hardware","Beyond the crater","The answer","Home again"]
const PULSES="Three little pulses. A pause. Then an arc of light all the way over the houses."
# Silence between the controller memory and the first pulse in scene_signal.
const PULSE_START:=3.825
const STORIES={
	"corner":["PINE & THIRD","A key of my own",
		"Rosa was my first visitor. She held the door while I brought the bench in, then put a little jar of dog biscuits on the counter.",
		"Kit saved the first delivery for the new address. The port crew needs someone with a spectral reader."],
	"freight":["PORT RECOVERY","The orange case",
		"The customs tag says contraband. Underneath, somebody wrote a kid’s name in marker. Wren’s trying to get these things back to the people they belong to.",
		"Three devices. No manuals. The spectral reader came with a set of good samples to compare them against."],
	"range":["SURVEY CORPS","A line in the dust",
		"I called the field station to ask how they found me. Turns out the guy who runs the weather tent used to fix tape decks with Wren.",
		"These military-grade instruments are going back to work on a civilian survey. One bad reading can send the whole team to the wrong hill."],
	"works":["TRAMWORKS","The last stop",
		"The trams stopped coming here before I was born. You can still see the rails in the floor. We built the new line right along them.",
		"From the mezzanine I can see all the way to the glass lab. It’s a good place for a clean bench, once we can afford the optics."],
	"orbit":["FLIGHT LAB","Thirty seconds of night",
		"Jae brought me a camera that’s seen sixteen sunrises a day. On its last pass it caught a half-minute of darkness where a bright star should be.",
		"The flight team sent the rest of the instruments down. Before they name a discovery, we have to rule out the hardware."],
	"arrival":["DEEP SKY LAB","What fell to Earth",
		"The samples from the crater feel like china. Run a finger around the rim and every light in the shop gets a little brighter.",
		"The machines can’t make sense of them. The interference scope can. There’s a pattern in there, and it changes when I touch it."],
	"signal":["PINE STREET   /   02:14","Somebody answered",
		"I carried the beacon home and set it where I fixed Maya’s controller. "+PULSES,
		"Bean woke up and barked once. The sky blinked back."],
	"home":["PINE STREET   /   MORNING","Room on the couch",
		"Rosa came over for coffee. She asked if I still needed the garage with two shops running across town.",
		"I told her about the radio on my bench. It belongs to the kid next door. He wants to learn how to fix it himself."]
}
const ENDLINE="The shops stay open. Press F4 to take new cases or sponsor the school’s sky survey."


# A later visit from Maya doesn't tell us what happened on that first Monday.
# Older campaigns don't have a receipt for the first controller.
static func narration_start(data:Dictionary,id:String)->float:
	if id=="signal" and not data.get("career",{}).get("first_controller",false):
		return PULSE_START
	return 0.

static func story(data:Dictionary,id:String)->Array:
	var lines:Array=STORIES[id].duplicate()
	if narration_start(data,id)>0.:
		lines[2]=PULSES
	return lines
