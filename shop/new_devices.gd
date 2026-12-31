extends RefCounted
## Original workshop fixtures. Geometry is in centimetres, prices are in cents.
## A service row is [target id, tool, instruction, observation]. A ticket
## stores its row index, so row ids and ordering are part of the save format.

const IDS := [
	"radio","mouse","router","player","camera","keyboard","speaker","reader",
	"phone","tablet","arcade","handheld","synth","laptop","mini","gpu"
]

const NAMES := {
	"radio":"Pocket radio", "mouse":"Wireless mouse", "router":"Wi-Fi router",
	"player":"Cassette player", "camera":"Compact camera", "keyboard":"Mechanical keyboard",
	"speaker":"Stereo speaker", "reader":"E-reader", "phone":"Mobile phone",
	"tablet":"Drawing tablet", "arcade":"Pocket arcade", "handheld":"Handheld console",
	"synth":"Mini synthesizer", "laptop":"Laptop", "mini":"Mini PC", "gpu":"Graphics card"
}
const MODEL := {
	"radio":"Finch FM", "mouse":"Acorn M2", "router":"Harbor R6", "player":"Loop K7",
	"camera":"Oriole C3", "keyboard":"Aster 65", "speaker":"Ferry S8", "reader":"Leaf E6",
	"phone":"Mica P4", "tablet":"Canvas D9", "arcade":"Pip 8", "handheld":"Coast Go",
	"synth":"Lark 25", "laptop":"Grove L14", "mini":"Grove N5", "gpu":"Cinder X2"
}
const QUOTES := {
	"radio":2900, "mouse":3100, "router":3900, "player":3950,
	"camera":4900, "keyboard":4200, "speaker":4350, "reader":4600,
	"phone":4750, "tablet":5200, "arcade":4750, "handheld":5750,
	"synth":6100, "laptop":6550, "mini":6750, "gpu":8650
}
const FAULT := {
	"radio":"Only static", "mouse":"Scroll jumps", "router":"Weak Wi-Fi",
	"player":"Tape stalls", "camera":"Black preview", "keyboard":"Stuck spacebar",
	"speaker":"Bass cuts out", "reader":"Page key stuck", "phone":"USB drops out",
	"tablet":"Pen skips", "arcade":"Stuck left", "handheld":"Right stick drifts",
	"synth":"Silent keys", "laptop":"Missing memory", "mini":"Fan warning", "gpu":"Hot spot"
}
const KIT := {
	"radio":[], "mouse":["swab"], "router":[], "player":[],
	"camera":["tape"], "keyboard":[], "speaker":[], "reader":["swab"],
	"phone":["swab"], "tablet":["tape"], "arcade":[], "handheld":["swab"],
	"synth":["tape"], "laptop":["swab"], "mini":["swab"], "gpu":["swab","paste"]
}
const LINES := {
	"radio":"This used to pick up the game from my kitchen. Now all I get is static.",
	"mouse":"I scroll down and the page goes right back up. It’s driving me nuts.",
	"router":"The Wi-Fi works if I sit right next to it. Even the couch is too far away.",
	"player":"I found my dad’s old tapes. I can hear the motor, but the tape won’t go.",
	"camera":"I can still see my old photos. When I try to take a new one, it’s just black.",
	"keyboard":"The spacebar sticks unless I hit it dead center. I type for a living.",
	"speaker":"It’s loud enough, but where did the bass go? It comes back if I tilt it.",
	"reader":"I keep having to tap the screen. The next-page button quit halfway through my book.",
	"phone":"My car keeps saying the phone’s gone. Tried three different cables already.",
	"tablet":"See this gap in the line? It happens with every brush. I thought it was the pen.",
	"arcade":"My little guy keeps going left even when I let go. Can you save my high score?",
	"handheld":"The camera keeps spinning. I’m not even touching the right stick.",
	"synth":"I took this to rehearsal and half the keys went quiet. The little pads still work.",
	"laptop":"It’s so slow now. It says eight gigs. I’m sure I paid for sixteen.",
	"mini":"This tiny thing used to be quiet. Now it screams at me and puts up a fan warning.",
	"gpu":"Games run fine for about five minutes. Then I get a slide show and a wall of heat."
}
const TESTER := {
	"radio":"signal", "mouse":"inputs", "router":"signal", "player":"audio",
	"camera":"display", "keyboard":"inputs", "speaker":"audio", "reader":"display",
	"phone":"signal", "tablet":"display", "arcade":"inputs", "handheld":"inputs",
	"synth":"audio", "laptop":"thermal", "mini":"thermal", "gpu":"thermal"
}

# Service-side half-width, half-depth and top surface. Fastener centres are
# (+/-x, height, y or z). These dimensions drive the same part in both scenes.
const EXTENT := {
	"radio":Vector2(10.4,6.), "mouse":Vector2(4.3,6.7), "router":Vector2(11.,7.),
	"player":Vector2(5.6,7.25), "camera":Vector2(7.5,4.7), "keyboard":Vector2(16.8,6.8),
	"speaker":Vector2(12.,5.3), "reader":Vector2(7.,9.8), "phone":Vector2(4.5,8.),
	"tablet":Vector2(9.5,12.3), "arcade":Vector2(6.1,8.8), "handheld":Vector2(13.,5.5),
	"synth":Vector2(17.,8.), "laptop":Vector2(16.6,11.2), "mini":Vector2(8.55,7.5),
	"gpu":Vector2(14.3,6.62)
}
const HEIGHT := {
	"radio":4.6, "mouse":4.1, "router":4.1, "player":3.7, "camera":6., "keyboard":3.7,
	"speaker":5.35, "reader":1.65, "phone":1.45, "tablet":1.67, "arcade":3.92, "handheld":3.46,
	"synth":3.95, "laptop":2.45, "mini":5.8, "gpu":4.5
}
const SCREWS := {
	"radio":Vector3(9.23,-4.86,4.86), "mouse":Vector3(2.28,-4.27,4.1),
	"router":Vector3(9.73,-5.85,5.85), "player":Vector3(4.51,-6.11,6.11),
	"camera":Vector3(6.35,-3.54,3.54), "keyboard":Vector3(15.54,-5.54,5.54),
	"speaker":Vector3(9.48,-3.47,3.47), "reader":Vector3(5.96,-8.71,8.71),
	"phone":Vector3(3.46,-6.88,6.88), "tablet":Vector3(8.35,-11.12,11.12),
	"arcade":Vector3(4.88,-7.58,7.58), "handheld":Vector3(10.83,-3.64,3.64),
	"synth":Vector3(15.78,-6.73,6.73), "laptop":Vector3(15.39,-9.98,9.98),
	"mini":Vector3(7.33,-6.28,6.28), "gpu":Vector3(12.35,-5.24,5.24)
}

const DIAGNOSIS := {
	"radio":"Station scan empty  •  Aerial path open",
	"mouse":"Wheel encoder drops every third pulse",
	"router":"Near field only  •  Both antennas offline",
	"player":"Motor on  •  Take-up reel stationary",
	"camera":"Menus visible  •  No sensor frames",
	"keyboard":"Space held after release  •  Left side binds",
	"speaker":"Treble present  •  Woofer circuit open",
	"reader":"Refresh normal  •  Forward key silent",
	"phone":"Data link drops when the plug moves",
	"tablet":"Pen test  •  Dead strip down the middle",
	"arcade":"Stick centered  •  Left input still active",
	"handheld":"Right stick at rest  •  Horizontal offset 24%",
	"synth":"Right octave silent  •  Voice engine passes",
	"laptop":"Only one memory bank responds  •  8 GB",
	"mini":"Blocked intake  •  Fan stalled under load",
	"gpu":"Hot spot 108 °C  •  Clock speed dropping"
}
const TEST_NAMES := {
	"radio":["Station scan","Aerial gain"], "mouse":["Scroll count","Click return"],
	"router":["Radio range","Data transfer"], "player":["Tape speed","Stereo output"],
	"camera":["Live preview","Photo review"], "keyboard":["Spacebar","Key matrix"],
	"speaker":["Bass sweep","Stereo balance"], "reader":["Page advance","Ink refresh"],
	"phone":["USB handshake","File transfer"], "tablet":["Pen grid","Pressure ramp"],
	"arcade":["Neutral stick","Eight directions"], "handheld":["Stick center","Full travel"],
	"synth":["Keyboard scan","Voice output"], "laptop":["Memory count","Memory stress"],
	"mini":["Fan startup","Heat soak"], "gpu":["Hot spot","Frame pacing"]
}
const PASS := {
	"radio":["12 stations found","Clear reception  •  Stereo locked"],
	"mouse":["24 of 24 pulses in both directions","Both buttons release cleanly"],
	"router":["Both antenna paths online","200 packets sent  •  None lost"],
	"player":["4.76 cm/s  •  Reel tracking steady","Both channels clear"],
	"camera":["Live view at 30 fps","Full image saved and displayed"],
	"keyboard":["Both ends return freely","All switches respond once"],
	"speaker":["Woofer responds across the sweep","Both channels matched"],
	"reader":["Ten page turns  •  Ten key releases","No residual ink after refresh"],
	"phone":["Host recognizes the device","Transfer complete  •  No retries"],
	"tablet":["Continuous lines in all zones","Smooth response from light to firm"],
	"arcade":["All directions idle at rest","Eight directions registered"],
	"handheld":["Right stick rests within 1%","Smooth sweep in both axes"],
	"synth":["All 25 notes detected","Both outputs active  •  No dropouts"],
	"laptop":["Two banks online  •  16 GB","Stable under load at 62 °C"],
	"mini":["Fan starts at 1,100 rpm","Steady at 59 °C  •  Airflow clear"],
	"gpu":["Peak 76 °C  •  Core temperature 65 °C","60 fps  •  No clock drops"]
}
const GRADE := {
	"radio":["Aerial contact","Cable route"], "mouse":["Encoder","Wheel axle"],
	"router":["Antenna pair","Coax routing"], "player":["Drive belt","Belt tracking"],
	"camera":["Sensor flex","Flex strain relief"], "keyboard":["Stabilizer","Key travel"],
	"speaker":["Woofer plug","Wire clearance"], "reader":["Key contacts","Button mat"],
	"phone":["USB socket","Port guard"], "tablet":["Digitizer","Ribbon route"],
	"arcade":["Stick bracket","Return spring"], "handheld":["Stick module","Ribbon lock"],
	"synth":["Keybed bus","Cable anchor"], "laptop":["Memory bank","Slot clips"],
	"mini":["Fan connection","Intake filter"], "gpu":["Die contact","Cooler pressure"]
}
const INSPECTION := {
	"radio":"Aerial pinned and wire clear.", "mouse":"Wheel free and axle secure.",
	"router":"Both coax leads seated.", "player":"Belt centered in both grooves.",
	"camera":"Sensor flex secured.", "keyboard":"Spacebar returns evenly.",
	"speaker":"Woofer seated and lead tucked.", "reader":"Page switch aligned.",
	"phone":"Plug seats all the way.", "tablet":"Digitizer connection secure.",
	"arcade":"Stick returns to center.", "handheld":"Stick indexed and latched.",
	"synth":"Keybed cable secured.", "laptop":"Both memory clips engaged.",
	"mini":"Fan free and filter seated.", "gpu":"Cooler seated evenly."
}

const STEPS := {
	"radio":[
		["route","pick","Lift the red wire into its brass guide","The aerial terminal is in reach."],
		["pin","tweezers","Place the brass eyelet on the aerial post","The eyelet sits flat on the post."],
		["spring","pick","Fold the spring clip over the eyelet","The spring holds the wire against the post."]
	],
	"mouse":[
		["fork","pick","Unhook the axle clip","The wheel can slide out."],
		["wheel","hand","Slide the wheel clear of the encoder","There’s fluff in the encoder slot."],
		["fluff","swab","Clean the encoder slot","The slot is clear."],
		["axle","hand","Guide the wheel axle back into its slot","The wheel spins freely."],
		["catch","pick","Press the axle clip shut","The axle is locked in both bearings."]
	],
	"router":[
		["coax_a","tweezers","Seat the black lead on the left gold stud","The main antenna is connected."],
		["channel","pick","Tuck the white lead into the corner groove","The lead now clears the shield."],
		["coax_b","tweezers","Seat the white lead on the right gold stud","Both aerials are connected."],
		["keeper","pick","Close the cable keeper between the studs","The leads won’t lift out."]
	],
	"player":[
		["slack","tweezers","Free the slack belt from under the brass post","The belt is intact. It slipped off its track."],
		["hub","pick","Set the belt in the large flywheel groove","The belt is seated on the flywheel."],
		["belt","tweezers","Stretch the loose loop over the motor pulley","Both pulleys are linked."],
		["wind","hand","Turn the flywheel to check belt tracking","Both reels turn. The belt stays centered."]
	],
	"camera":[
		["peel","tweezers","Peel the loose tape from the sensor cable","The sensor flex is sitting crooked."],
		["unlock","pick","Raise the black sensor latch","The flex can move freely."],
		["sensor","tweezers","Slide the blue tab into the white socket","The contact line sits square."],
		["clamp","pick","Lower the sensor latch","Both ends of the latch are flush."],
		["tape","tape","Anchor the sensor flex over the dashed mark","The new strip holds the cable flat."]
	],
	"keyboard":[
		["felt","hand","Fold back the felt strip along the spacebar","The stabilizer wire is loose at one end."],
		["bar","tweezers","Place the bent wire end in the left saddle","The wire sits in both saddles."],
		["left_clip","pick","Close the left stabilizer clip","The left side springs back."],
		["right_clip","pick","Snap the right stabilizer clip shut","Both sides travel together."],
		["felt_back","hand","Press the felt strip back into the channel","The strip lies flat under the case."]
	],
	"speaker":[
		["buckle","pick","Release the foam strap at its blue buckle","The woofer connector is exposed."],
		["woofer","tweezers","Fit the loose white plug to the woofer header","The woofer connection clicks into place."],
		["tuck","pick","Tuck the red pair under the hook","The wires clear the cone."],
		["strap","hand","Fasten the foam strap across the lead","The strap holds the cable without pinching it."]
	],
	"reader":[
		["mat","pick","Lift the silicone pad beside the page buttons","A dark smudge covers the forward contact."],
		["contact","swab","Wipe the lower gold contact","Both contacts are bright."],
		["pad_edge","tweezers","Hook the silicone pad onto its locator peg","The cutout lines up with the peg."],
		["press","hand","Press the two rubber domes into place","The forward key springs back."]
	],
	"phone":[
		["shield","pick","Lift the small guard above the bottom port","There’s a felted plug of lint inside."],
		["clump","tweezers","Lift the grey tuft from the port recess","The port now has room for the plug."],
		["socket_wipe","swab","Clean the exposed port recess","The recess is clear."],
		["seal","pick","Seat the orange dust seal in its groove","The seal fits around the port."],
		["guard","hand","Press the port guard shut","The guard sits level with the frame."]
	],
	"tablet":[
		["strip","tweezers","Peel back the amber anchor at the top","A fold crosses the pen ribbon."],
		["loop","pick","Lift the trapped ribbon over the frame rib","The fold relaxes."],
		["digitizer","tweezers","Fit the pen ribbon to the blue header","The digitizer pins are engaged."],
		["track","pick","Smooth the ribbon into the side channel","The ribbon lies clear of the frame."],
		["tape","tape","Secure the ribbon at the printed corner mark","The bend is supported."]
	],
	"arcade":[
		["bolt0","driver","Loosen the left joystick bracket screw","Loosen the second screw."],
		["bolt1","driver","Loosen the right joystick bracket screw","The joystick gate is free."],
		["gate","hand","Raise the red gate around the stick","One spring leg is caught on the gate."],
		["return_leg","tweezers","Hook the loose spring leg onto the brass pin","The stick returns to center."],
		["center","hand","Lower the gate onto its two guides","The gate is aligned."],
		["seat1","driver","Tighten the right bracket screw","The right side is secure."],
		["seat0","driver","Tighten the left bracket screw","The bracket is secure."]
	],
	"handheld":[
		["tab","pick","Open the latch by the right stick","The stick cable is free."],
		["flex_out","tweezers","Pull the blue tab clear of the connector","The stick module is disconnected."],
		["module","hand","Slide the stick module aside","A crumb is caught under the locating tab."],
		["crumb","swab","Clear the module seat","The locating tab is clear."],
		["locate","hand","Line up the stick module with the two pegs","The module sits level."],
		["flex_in","tweezers","Insert the blue tab into the flat socket","The contact line is square."],
		["lock","pick","Close the stick latch","The stick cable is locked."]
	],
	"synth":[
		["anchor","tweezers","Peel off the loose keybed tape","The right half of the ribbon has lifted."],
		["pin_a","pick","Release the left end of the long clamp","The left side is free."],
		["pin_b","pick","Release the right end of the clamp","Both clamp ends are up."],
		["bus","tweezers","Set the striped ribbon square in the long slot","All contact fingers line up."],
		["bar_down","hand","Press the long clamp down evenly","The clamp is flush at both ends."],
		["tape","tape","Anchor the ribbon to the keybed","The full keybed is connected."]
	],
	"laptop":[
		["clip_l","pick","Release the left clip on the upper memory stick","The left clip is clear."],
		["clip_r","pick","Release the matching right clip","The memory stick tips up."],
		["slide","hand","Slide the raised stick out of its slot","A smudge crosses the gold contacts."],
		["contacts","swab","Wipe the exposed row of contacts","The contacts are clean."],
		["bank","hand","Slide the notched edge back into the upper slot","The contact edge is fully inside."],
		["flat","hand","Press the raised edge down between the clips","Both retaining arms snap in."]
	],
	"mini":[
		["unplug","tweezers","Disconnect the small white fan plug","The fan pod is isolated."],
		["rail","pick","Release the copper fan rail","The fan pod is free."],
		["pod","hand","Slide the fan pod along the rail","Lint has blocked the mesh intake."],
		["grille","swab","Clear the lint from the mesh","Air can pass through the intake."],
		["fan_home","hand","Slide the fan pod back until it locks","The fan rail clicks into place."],
		["fan_plug","tweezers","Fit the plug to the white fan header","The fan lead is connected."]
	],
	"gpu":[
		["bolt0","driver","Loosen the upper left spring screw","Release the opposite corner next."],
		["bolt3","driver","Loosen the lower right spring screw","Move to the upper right corner."],
		["bolt1","driver","Loosen the upper right spring screw","One spring screw remains."],
		["bolt2","driver","Loosen the lower left spring screw","The cooler can slide to the left."],
		["chamber","hand","Slide the copper cooler off the chip","There’s a gap in the old paste."],
		["old","swab","Clean the chip surface","The surface is clear."],
		["die","paste","Apply a fresh dose to the chip","The chip is ready for its cooler."],
		["sink","hand","Slide the cooler back onto the four guides","The cooler is centered over the chip."],
		["seat0","driver","Tighten the upper left spring screw","Move to the opposite corner."],
		["seat3","driver","Tighten the lower right spring screw","Move to the upper right."],
		["seat1","driver","Tighten the upper right spring screw","Finish at the lower left."],
		["seat2","driver","Tighten the lower left spring screw","The cooler sits level on all four guides."]
	]
}

# Tech mode requires the source and destination of these motions to agree.
# Cozy and gesture assist resolve the destination when the source is pressed.
const DRAG := {
	"radio":{"pin":"post"}, "mouse":{"axle":"notch"},
	"router":{"coax_a":"stud_a","coax_b":"stud_b"}, "player":{"belt":"pulley"},
	"camera":{"sensor":"sensor_slot"}, "keyboard":{"bar":"saddle"},
	"speaker":{"woofer":"header"}, "reader":{"pad_edge":"peg"},
	"phone":{}, "tablet":{"digitizer":"digitizer_jack"}, "arcade":{"return_leg":"hook"},
	"handheld":{"flex_in":"stick_jack"}, "synth":{"bus":"keybed"},
	"laptop":{"bank":"bank_slot"}, "mini":{"fan_plug":"fan_header"}, "gpu":{}
}

const ANCHORS := {
	"radio":{"route":"Aerial wire","pin":"Brass eyelet","post":"Aerial post","spring":"Spring clip"},
	"mouse":{"fork":"Axle clip","wheel":"Scroll wheel","fluff":"Encoder slot","axle":"Wheel axle","notch":"Axle slot","catch":"Axle clip"},
	"router":{"coax_a":"Black lead","stud_a":"Main antenna","channel":"Corner groove","coax_b":"White lead","stud_b":"Second antenna","keeper":"Cable keeper"},
	"player":{"slack":"Trapped belt","hub":"Flywheel groove","belt":"Drive belt","pulley":"Motor pulley","wind":"Flywheel"},
	"camera":{"peel":"Old anchor","unlock":"Sensor latch","sensor":"Sensor ribbon","sensor_slot":"Sensor socket","clamp":"Sensor latch","tape":"Flex anchor"},
	"keyboard":{"felt":"Felt damper","bar":"Wire end","saddle":"Left saddle","left_clip":"Left clip","right_clip":"Right clip","felt_back":"Felt damper"},
	"speaker":{"buckle":"Blue buckle","woofer":"Woofer lead","header":"Woofer header","tuck":"Cable hook","strap":"Foam strap"},
	"reader":{"mat":"Silicone pad","contact":"Forward contact","pad_edge":"Pad edge","peg":"Locator peg","press":"Button domes"},
	"phone":{"shield":"Port guard","clump":"Trapped lint","socket_wipe":"Port recess","seal":"Dust seal","guard":"Port guard"},
	"tablet":{"strip":"Old anchor","loop":"Trapped ribbon","digitizer":"Pen ribbon","digitizer_jack":"Pen header","track":"Side channel","tape":"Ribbon anchor"},
	"arcade":{"bolt0":"Left bracket screw","bolt1":"Right bracket screw","gate":"Joystick gate","return_leg":"Spring leg","hook":"Spring pin","center":"Joystick gate","seat0":"Left bracket screw","seat1":"Right bracket screw"},
	"handheld":{"tab":"Stick latch","flex_out":"Stick ribbon","module":"Right stick","crumb":"Module seat","locate":"Right stick","flex_in":"Stick ribbon","stick_jack":"Stick socket","lock":"Stick latch"},
	"synth":{"anchor":"Old anchor","pin_a":"Left release","pin_b":"Right release","bus":"Keybed ribbon","keybed":"Keybed slot","bar_down":"Ribbon clamp","tape":"Keybed anchor"},
	"laptop":{"clip_l":"Left clip","clip_r":"Right clip","slide":"Upper memory","contacts":"Contact row","bank":"Upper memory","bank_slot":"Memory slot","flat":"Raised edge"},
	"mini":{"unplug":"Fan plug","rail":"Fan rail","pod":"Fan pod","grille":"Intake mesh","fan_home":"Fan pod","fan_plug":"Fan plug","fan_header":"Fan header"},
	"gpu":{"bolt0":"Upper left","bolt1":"Upper right","bolt2":"Lower left","bolt3":"Lower right","chamber":"Copper cooler","old":"Old paste","die":"Chip surface","sink":"Copper cooler","seat0":"Upper left","seat1":"Upper right","seat2":"Lower left","seat3":"Lower right"}
}

# Source performances for production/device_contacts.py, indexed by model and action.
# Driver turns retain the existing indexed sound for each captive fastener.
const SFX := {
	"radio":{"route":"align","pin":"connect","spring":"lock1","load":"load_tv","signal":"signal_console"},
	"mouse":{"fork":"top","wheel":"motor_l_out","fluff":"lint","axle":"motor_l_in","catch":"lock0","load":"buttons","signal":"left"},
	"router":{"coax_a":"connect","channel":"align","coax_b":"fan_in","keeper":"lock0","load":"load_console","signal":"signal_pc"},
	"player":{"slack":"unroute","hub":"align","belt":"path","wind":"sample_left","load":"load_pc","signal":"signal_tv"},
	"camera":{"peel":"strip","unlock":"top","sensor":"path","clamp":"lock0","tape":"anchor","load":"load_tv","signal":"signal_tv"},
	"keyboard":{"felt":"lift","bar":"align","left_clip":"lock0","right_clip":"lock1","felt_back":"refit","load":"buttons","signal":"sample_buttons"},
	"speaker":{"buckle":"bottom","woofer":"connect","tuck":"align","strap":"refit","load":"load_console","signal":"signal_tv"},
	"reader":{"mat":"top","contact":"old","pad_edge":"align","press":"buttons","load":"load_tv","signal":"signal_tv"},
	"phone":{"shield":"top","clump":"damaged","socket_wipe":"lint","seal":"align","guard":"lock0","load":"load_pc","signal":"signal_pc"},
	"tablet":{"strip":"strip","loop":"unroute","digitizer":"path","track":"align","tape":"anchor","load":"load_tv","signal":"signal_tv"},
	"arcade":{"gate":"motor_r_out","return_leg":"align","center":"motor_r_in","load":"left","signal":"sample_dpad"},
	"handheld":{"tab":"top","flex_out":"remove","module":"motor_r_out","crumb":"lint","locate":"motor_r_in","flex_in":"path","lock":"lock1","load":"right","signal":"sample_right"},
	"synth":{"anchor":"strip","pin_a":"top","pin_b":"bottom","bus":"path","bar_down":"lock1","tape":"anchor","load":"sample_buttons","signal":"signal_tv"},
	"laptop":{"clip_l":"top","clip_r":"bottom","slide":"board_out","contacts":"old","bank":"board_in","flat":"lock0","load":"load_pc","signal":"signal_pc"},
	"mini":{"unplug":"fan_out","rail":"top","pod":"lift","grille":"lint","fan_home":"refit","fan_plug":"fan_in","load":"load_console","signal":"signal_pc"},
	"gpu":{"chamber":"lift","old":"old","die":"die","sink":"refit","load":"load_pc","signal":"signal_console"}
}

