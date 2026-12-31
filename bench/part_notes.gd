extends RefCounted
## Bench notes identify function without consulting the hidden fault. Each
## entry follows the physical socket order used by Teardown.MODULES.
const T=preload("res://bench/teardown.gd")
const Pad=preload("res://bench/repair.gd")
const BOARD={
	"pad":"The sticks, buttons and triggers share this input board. When several controls disappear together, compare their common supply with the individual channels.",
	"mouse":"The tracking board turns changes in the sensor image into movement. A scroll wheel can fail while the cursor still tracks.",
	"keyboard":"Keys share rows and columns on this matrix board. Notice which keys fail together. A whole row tells a different story from a single sticky switch.",
	"arcade":"The controls board scans the gate and buttons. Compare opposite directions. Look for an extra input when the lever returns to center.",
	"handheld":"The logic board reads both sticks and runs the display. Compare neutral positions before looking at their maximum travel.",
	"console":"Storage, ports and cooling all meet here. Compare behavior right after startup with behavior after a sustained load.",
	"pc":"The system board links the processor, memory and expansion cards. A blank screen tells you very little about which link failed.",
	"mini":"Cooling is tight around this system board. A steady feed and normal idle temperature can coexist with a sharp rise under load.",
	"laptop":"This system board shares power between two fans, the display and memory. Check whether the symptom follows load or starts at idle.",
	"gpu":"The graphics board shares power across its processor and memory. A warm spot carries more information when you know the load that produced it.",
	"radio":"The tuner selects a station before the amplifier drives the speaker. Reception and volume give clues about different parts of the path.",
	"player":"The transport board controls tape movement. The motor can spin without the reel taking up any tape.",
	"speaker":"The amplifier board drives two output paths. Compare both sides with the same signal before blaming a shared input.",
	"synth":"The voice board turns key events into sound. A missed press and a sound that cuts out after the press have different causes.",
	"reader":"The display board changes the image in pulses. A page can remain visible even after power is gone.",
	"phone":"The logic board links the camera, battery and charge port. A working camera says little about the condition of the port.",
	"tablet":"The digitizer board turns contact positions into coordinates. Seeing a picture and registering a touch are separate functions.",
	"camera":"The image board collects sensor data before saving it. A good live view and a missing photo point to different stages.",
	"tv":"The decoder handles picture and sound before they branch. A clear soundtrack helps narrow down a blank display.",
	"router":"The network board routes data through the ports and radios. Compare a cable connection with wireless reception."
}
const MODULE={
	"pad":[
		"The pack feeds the controller through a keyed lead. The external socket can have power while the pack connection is open.",
		"A small off-center rotating weight makes the left grip vibrate. Compare the two motor seats with the pack isolated.",
		"The right motor makes the grip vibrate. A good reading at the left seat gives you a useful comparison."
	],
	"mouse":[
		"The cell supplies the sensor and wheel. The seat check looks at the fixture contacts. It cannot tell you how long the battery will last.",
		"Rotation passes through the wheel into an encoder. Slow movement in both directions can reveal missed steps.",
		"The optical sensor reads movement across the surface. Compare its tracking response with a click or scroll event."
	],
	"keyboard":[
		"Closing a key joins a row to a column. Compare neighboring keys to distinguish a shared line from a single failed switch.",
		"This small board carries power and data into the keyboard. A loose data contact can interrupt every key at once.",
		"The long key needs support at both ends. Try the same force on the left edge, center and right edge."
	],
	"arcade":[
		"The cover screens the logic section. The fixture checks the cover contact with the seat, separate from a button response.",
		"The tray holds the cells against their spring contacts. A loose terminal can interrupt several controls together.",
		"The gate limits the path of the lever. Compare the diagonal travel with the four main directions."
	],
	"handheld":[
		"The battery feeds both sticks through the logic board. Check a shared symptom against the rest of the controls.",
		"The left stick reports two axes and a center point. Compare the value after you release it from each direction.",
		"The right stick can reach both limits but still drift at rest. Watch the return to center after a slow circle."
	],
	"console":[
		"The storage card holds data used at startup. Compare the seating of its edge with the way the console behaves on boot.",
		"Copper spreads heat away from a small area. The fixture checks the seat. Testing its cooling effect takes a load cycle.",
		"The shield surrounds the front connectors. Look for a gap along one edge and compare both ports.",
		"The fan moves air through the sink. A good seat does not tell you how well the blades move air."
	],
	"pc":[
		"This card produces the video signal. A loose edge can break the connection even when the fans still spin.",
		"Memory A shares a bus with its partner. Compare the two seats before drawing conclusions from a startup failure.",
		"Memory B has its own contact row. Matching readings on both sockets can help rule out uneven seating.",
		"The supply feeds several parts of the tower. This model stays sealed. Its fixture only checks the external seat.",
		"The cooler carries heat away from the processor. A spinning fan alone cannot prove good thermal contact.",
		"The processor sits on a dense contact array. The fixture measures the seat as a whole. A complete load run tests performance.",
		"The tray locates the board inside the case. A skewed mounting surface can put uneven pressure on the connectors.",
		"The vent rail leaves room for airflow. Compare the path toward the exhaust with the cooler position."
	],
	"mini":[
		"The finned sink spreads heat into the airflow. Inspect the narrow channels from the side using the low light.",
		"The fan pod pulls air through the fins. Its contact and the airflow it produces are separate things to check.",
		"The tray carries the intake filter. Even with a sound seat, blocked mesh can starve a fan of air."
	],
	"laptop":[
		"The pack feeds the board when the adapter is absent. The seat reading checks the mating contacts only.",
		"The left fan covers one side of the heat spreader. Compare it with the right fan under the same load.",
		"The right fan can lose its connection while its partner keeps spinning. Check both seats.",
		"Memory A sits close to the second bank. Compare how far the contacts enter each socket.",
		"Memory B shares the same type of edge as A. A small tilt can leave one end short of the contact row."
	],
	"gpu":[
		"The memory bank holds picture data. A video fault can develop under load even if the idle picture looks clean.",
		"An array of thin fins increases the area exposed to moving air. The end view shows the gaps best.",
		"The copper block carries heat to the fin pack. Check the heat curve separately from the mounting contact."
	],
	"radio":[
		"The speaker turns the amplifier output into motion. Compare changes in volume with changes in tuning.",
		"The battery tray keeps pressure on the cell ends. A broad power loss can start at one small contact.",
		"The wheel sets the tuning position. A smooth turn should produce a smooth change in the station reading.",
		"The aerial picks up the incoming signal. Weak reception and low speaker volume can sound very similar."
	],
	"player":[
		"The transport holds the tape against the moving parts. Look for a reel that stops while the motor is still active.",
		"The motor drives the reel through a belt. With no mechanical load it can spin freely and draw less power.",
		"The carrier keeps the belt in line. Watch the reel and motor together when comparing their movement."
	],
	"speaker":[
		"The left driver converts the audio signal into motion. Compare it with the same pattern sent to the right channel.",
		"The right driver has its own connection. Check it independently before suspecting the amplifier.",
		"The crossover separates frequency bands. One missing band can sound like a weak speaker even when another band plays clearly."
	],
	"synth":[
		"The keybed sends press and release events. Compare the time of a missed event with the start of the sound.",
		"Voice A is one sound path. Alternate notes so you can compare it with the second path.",
		"Voice B can drop out independently. A repeated pattern of missing notes is a useful clue.",
		"The flat cable carries several signals in parallel. Look along both edges to spot uneven engagement."
	],
	"reader":[
		"The plate supports the display. An old image can persist while the next update fails.",
		"The cell feeds short bursts during a page refresh. Check demand during a change, as well as between updates.",
		"The page switch reports a press and release. Look for a second command from a single press."
	],
	"phone":[
		"The cell keeps the phone running between charges. Check the port response separately from this seat reading.",
		"The camera module collects the image before processing. Compare the live picture with a saved frame.",
		"The port sits on its own board. Check whether data and charging drop out at the same time."
	],
	"tablet":[
		"The left cell is one half of the pack. The fixture checks its connector independently of the other half.",
		"The right cell has a separate seat. Compare the two contact readings under identical conditions.",
		"The flat cable carries touch coordinates. A picture can look normal even when a whole strip stops responding."
	],
	"camera":[
		"The sensor converts light into an image signal. Check a live view independently of a write to the card.",
		"The slot carries power and data to the storage card. A successful preview alone cannot confirm a successful write.",
		"The sensor flex carries several lines together. Check both edges where it meets the connector."
	],
	"tv":[
		"The driver prepares the signal for the panel. Compare a missing picture with what the audio path is doing.",
		"The left speaker reproduces its own channel. Use the right speaker as a reference when checking a dropout.",
		"The right speaker has a separate lead. If both sides fail, compare the signal upstream.",
		"The ribbon carries rows of picture data. An uneven seat can disturb part of the image while audio continues."
	],
	"router":[
		"The shield surrounds the radio circuitry. The fixture checks its mounting contact separately from signal strength.",
		"The port block groups the wired sockets. Compare a failure at one port with behavior on the others.",
		"The antenna leads connect the radio to the aerials. A wired connection can stay healthy during a wireless dropout."
	]
}
const COMMON={
	"td_wire":"The loom carries several conductors in one plug. Check the witness mark and compare the seat with the incoming supply.",
	"td_gate":"K1 secures the edge of the interface card. The keeper and the captive fastener hold different parts of the card.",
	"td_edge":"P1 carries current across the board edge. A film on the mating surface can pass a visual check and still restrict the circuit.",
	"td_link":"L1 joins two pads. A fine break may only show in low light. Compare the path across the link with a spare.",
	"td_card":"C1 handles the board interface. The fixture compares the forward voltage of a junction with a known range.",
	"td_new_card":"The spare is a reference for the C1 junction. You can compare its reading with the original before spending money.",
	"td_new_link":"Use the spare to see how a continuous link responds. Checking it here leaves it in the tray."
}

static func controls(r:Dictionary)->Array:
	if T.lifted(r):
		var visible:=T.visible_ids(r)
		return ["td_main","td_edge","td_gate","td_card","td_link","td_new_card","td_new_link",T.CARRIER].filter(func(id):return id in visible)
	if T.name_of(r)=="pad":return ["td_main","td_wire"]+Pad.MODULES.slice(0,3)
	var accessible:=T.visible_ids(r)
	return ["td_main","td_wire"]+T.modules(r).filter(func(id):return id in accessible)

static func title(r:Dictionary,id:String)->String:
	if id in Pad.MODULES:return Pad.NAMES[id]
	if id=="td_new_card":return "Spare C1"
	if id=="td_new_link":return "Spare L1"
	return T.part_label(r,id)

static func description(r:Dictionary,id:String)->String:
	var kind:=T.name_of(r)
	if id=="td_main":
		if T.lifted(r):return "The reverse side carries the P1 edge, L1 link and C1 interface. Compare them individually in the fixture. Removing a part changes what you see here."
		return BOARD[kind]
	if id in COMMON:return COMMON[id]
	if kind=="pad":return MODULE[kind][Pad.MODULES.find(id)]
	return MODULE[kind][T.modules(r).find(id)]

