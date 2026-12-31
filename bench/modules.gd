extends RefCounted
## One additional fault tied to a removable, model-specific assembly.
## Index 0 is a physical tray ID. Steps use the same object and fastener state
## as optional teardown. The spoken symptom and the observation stay distinct.
const PART=0
const NAME=1
const SYMPTOM=2
const QUOTE=3
const VISUAL=4
const READ=5
const LESSON=6
const DATA={
"pad":["motor_r","Right motor seat","Weak rumble","The buttons work, but only one side buzzes when I hit a curb.","The right motor sits proud of its rubber seat.","The right rumble channel cuts in and out.","Compare two identical vibration motors. One weak channel with normal input signals points downstream of the controls."],
"console":["td_aux3","Fan seating","Noisy fan","The fan rattles. The screen goes dark when a game loads.","A gap shows under one side of the fan frame.","Fan speed falls as the core gets hotter.","A clear air path does little if the motor loses contact. Compare the speed signal with the rise in temperature."],
"pc":["td_aux2","Second memory slot","Random freezes","It keeps freezing when I have more than a couple tabs open.","One end of the second memory stick sits high.","Memory B drops data in a paired load test.","Compare the memory channels under the same load. A failure in just one bank points toward its module or socket."],
"tv":["td_aux0","Panel driver seat","Flicker","It flashes a line across the screen. Sound keeps going.","One edge of the panel driver board is lifted.","Columns flicker across several test patterns.","An identical stripe across unrelated images can follow one driver channel. Check the driver connection before replacing the panel."],
"radio":["td_aux0","Speaker contact","Audio crackles","I still get stations, but the sound keeps cutting out.","One side of the speaker frame sits above its post.","Tuning holds. Audio cuts across all presets.","A steady tuning indicator with intermittent audio suggests a fault in the output stage. Check the speaker’s contacts."],
"mouse":["td_aux2","Sensor seating","Cursor skips","I draw straight lines but the pointer keeps jumping sideways.","The sensor window is tilted in the shell.","Tracking skips. Clicks still arrive on time.","A tilt can disturb the sensor’s working distance. Compare motion with button events before changing the wheel."],
"router":["td_aux2","Tilted antenna module","Range drops","It’s fine near the router, but not across the hall anymore.","An antenna clip sits at an angle on its seat.","Midway holds. A few replies return at the far mark.","If the middle reading is sound and only distant replies go missing, inspect the radio module seat. Compare its alignment with the two coax leads."],
"player":["td_aux1","Drive motor seat","Uneven playback","It starts, plays all wobbly and slows down.","The motor bracket misses its locating pin.","Speed wavers in both play and rewind.","Both directions share a motor. Check its seating if speed wavers in both directions with a healthy belt."],
"camera":["td_aux1","Storage seat","Missing pictures","The preview looks right. Half my pictures don’t save.","The memory slot sits high on its locating tab.","Preview works. Frames drop during storage.","The live sensor and saved image travel along different paths. A steady preview can coexist with a failing storage connection."],
"keyboard":["td_aux1","USB board seat","Keys cut out","The whole keyboard quits for half a second. Even the lights blink.","The USB board is lifted at one mounting hole.","Two presses drop in a row. Then input resumes.","Unrelated switches rarely fail at the same instant. Check their common data path, including the small USB board."],
"speaker":["td_aux2","Crossover socket","Sound fades","It goes really thin for a second and then sounds normal again.","The crossover lead sits high at the split.","Right midrange cuts out. Bass and treble hold.","A crossover divides the signal by frequency. Losing just one band can point to a connection at that split."],
"reader":["td_aux0","Display seat","Broken refresh","The page count changes, but I see bits of the old page.","The display plate is raised along the edge.","Refresh misses a strip. Taps register.","An input can be registered even when the image does not update. Check refresh separately from button events."],
"phone":["td_aux2","USB board seat","Data drops","The cable clicks in and it charges. File transfers keep stopping.","A corner of the USB board lifts with the plug.","Charge holds. Data drops during movement.","A charge indicator confirms one route through the plug. The data pins have their own contacts and can be less tolerant of movement."],
"tablet":["td_aux1","Right cell seat","Pen stutters","I get weird gaps in my sketches when the battery’s low.","The right cell is skewed in its holder.","Small gaps recur along the pen stroke.","Compare a long stroke with brief taps. A weak source connection can disturb an otherwise healthy sensor under sustained demand."],
"arcade":["td_aux2","Joystick gate seat","Stick catches","If I push the stick up and right, it catches before the corner.","One gate corner is raised above its mount.","The stick misses the diagonal. Buttons work.","The gate limits travel. A skewed corner can block a diagonal even when the switches and return spring work."],
"handheld":["td_aux2","Loose stick module","Uneven aim","I can move around fine. The camera barely turns to the right.","The right stick housing is visibly tilted.","Right X clips. Left stick has full range.","A shared supply fault would usually affect both sticks. Compare the end stops before assuming the sensor is worn."],
"synth":["td_aux2","Voice B seat","Missing notes","Sometimes the notes go quiet. It’s different keys every time.","One end of voice board B stands above its slot.","Alternate notes drop on the B voice.","A synth can assign successive notes to different voices. A repeating skip across pitches can follow a voice board instead of a key."],
"laptop":["td_aux2","Right fan seat","Throttling","One side feels hot. The other side is blowing cold air.","The right fan is sitting askew in its recess.","Right fan output falls under load.","With two fans, compare each speed signal against its own air path. An average can hide a stalled side."],
"mini":["td_aux1","Fan pod seat","Fan cuts out","The little fan cuts out and the whole box slows to a crawl.","The fan pod rocks against its connector.","The fan signal drops at the next load step.","A speed signal that drops out at a repeatable step can indicate a loose fan pod. Compare it with the rise in temperature."],
"gpu":["td_aux0","Memory bank seat","Image breaks up","Textures go stripey. It happens before the card gets hot.","One edge of the video memory bank sits high.","Corrupt frames appear before any heat rise.","Compare the first cold frames against the later ones. Early corruption with stable temperature points away from cooler contact."]
}

static func get_part(kind:String)->String:
	return DATA[kind][PART]

static func heat_problem(kind:String)->bool:
	return kind in ["console","mini","laptop"]

static func key(kind:String)->String:
	return kind+"-seat"

