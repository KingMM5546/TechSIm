# TechSim · Issues at the workbench

**20 neighborhood models · 46 lessons · 160 cases**

**13 specialist instruments · 39 test settings · 7 calibration methods**

Every model has two issues of its own and six circuit faults shared across the catalog. A repeated symptom can have a different cause. The same customer can also bring in two devices. Each needs its own diagnosis, repair and sign-off.

For a surprise case, use **Play → Practice → Blind case** on the title screen. For a specific exercise, use **Play → Practice → Choose a fault**. In the campaign, lessons appear once per issue. Revisit them through **Tab → Field notes**. For a measured comparison on the bench, open **J → Measurements**.

The [specialist index](#specialist-index) covers the four contract families and the final instrument. These become available through F4 during a campaign. The companion Field Manual also lets you hide the answers.

The rest of this list contains spoilers. All readings and procedures refer to fictional game fixtures.

## Six shared faults

| Issue | How to distinguish it | Fixture materials |
| --- | --- | ---: |
| Oxidized contacts | The edge has high resistance. Film beneath the socket can escape inspection. Demand makes the voltage drop. | $0.80 |
| Loose harness | The harness mark is short of its socket. The isolated link still conducts. | $0.00 |
| Cracked link | The narrow link is open and the harness is seated. | $1.75 |
| Failed card | The feed and path can both pass. Check the card under load. | $5.50 |
| Harness + link | A displaced plug hides the link. Measure the isolated path before committing to a single fault. | $1.75 |
| Contacts + card | The edge has high resistance and the card runs hot or draws excess power. | $6.30 |

Two examples show why it pays to compare tests. On a controller, a missing link and 0 W fit four faults. Check supply voltage and isolated continuity. On the arcade stick, high resistance and dull contacts still leave two possibilities. A load test can separate a contact problem from a double fault.

The material line is deducted from the return. Supplies for model-specific service come from the shop bins. A bent clip costs an additional $0.50.

## Forty model-specific issues

| Device | Instrument | Local service issue | Removable assembly |
| --- | --- | --- | --- |
| **ARC R1** · Wireless controller | Input dock | Battery lead | Right motor seat |
| **Acorn M2** · Wireless mouse | Input dock | Wheel encoder | Sensor seating |
| **Finch FM** · Pocket radio | Signal meter | Aerial terminal | Speaker contact |
| **Aster 65** · Mechanical keyboard | Input dock | Key stabilizer | USB board seat |
| **ARC S2** · Game console | Thermal probe | Blocked fins | Fan seating |
| **Grove C1** · Desktop PC | Thermal probe | Dry die contact | Second memory slot |
| **Loop K7** · Cassette player | Audio analyzer | Drive belt | Drive motor seat |
| **Harbor R6** · Wi-Fi router | Signal meter | Loose coax leads | Tilted antenna module |
| **Pip 8** · Pocket arcade | Input dock | Return spring | Joystick gate seat |
| **Oriole C3** · Compact camera | Display tester | Sensor flex | Storage seat |
| **Lumen T22** · Portable TV | Display tester | Creased flex | Panel driver seat |
| **Ferry S8** · Stereo speaker | Audio analyzer | Woofer lead | Crossover socket |
| **Coast Go** · Handheld console | Input dock | Debris under stick tab | Loose stick module |
| **Mica P4** · Mobile phone | Signal meter | Port debris | USB board seat |
| **Canvas D9** · Drawing tablet | Display tester | Digitizer flex | Right cell seat |
| **Grove L14** · Laptop | Thermal probe | Memory seating | Right fan seat |
| **Leaf E6** · E-reader | Display tester | Page key film | Display seat |
| **Lark 25** · Mini synthesizer | Audio analyzer | Keybed ribbon | Voice B seat |
| **Grove N5** · Mini PC | Thermal probe | Fan intake | Fan pod seat |
| **Cinder X2** · Graphics card | Thermal probe | Cooler contact | Memory bank seat |

## What the customer notices

Compare the complaint with the evidence. The instruments in the game and the companion field manual show the readings behind each case.

### ARC R1 · Wireless controller

**Input map** · Press Power to check the link. Each stick has two axes and a click. Check for zero at rest. Compare − and + for weak rumble.

**Battery lead** · “I knocked it off the couch last night. No light, nothing. Did I kill it?”

Trace energy from the source. A plug can look connected while its contacts sit just short of the socket.

**Right motor seat** · “The buttons work, but only one side buzzes when I hit a curb.”

Compare two identical vibration motors. One weak channel with normal input signals points downstream of the controls.

### Acorn M2 · Wireless mouse

**Scroll encoder** · Each wheel step should return one pulse. Test both switches. Drag the palm crosshair into the ring and compare the sensor dot with the crosshair.

**Wheel encoder** · “I scroll down and the page goes right back up. It’s driving me nuts.”

An encoder turns motion into a sequence of pulses. A missed transition can look like a reversal.

**Sensor seating** · “I draw straight lines but the pointer keeps jumping sideways.”

A tilt can disturb the sensor’s working distance. Compare motion with button events before changing the wheel.

### Finch FM · Pocket radio

**FM dial** · Compare the RF and audio meters at 91, 97 and 106 MHz. A strong carrier with silent output suggests the signal reached the tuner.

**Aerial terminal** · “This used to pick up the game from my kitchen. Now all I get is static.”

Start at the edge of the signal path. A working tuner still needs an input from the aerial.

**Speaker contact** · “I still get stations, but the sound keeps cutting out.”

A steady tuning indicator with intermittent audio suggests a fault in the output stage. Check the speaker’s contacts.

### Aster 65 · Mechanical keyboard

**Keyboard matrix** · A working switch sends a press and a release. Compare the two ends of the long stabilizer. Watch which signals stay active after you lift your hand.

**Key stabilizer** · “The spacebar sticks unless I hit it dead center. I type for a living.”

A wide key needs both ends to travel together. Compare the pressed event with the release event.

**USB board seat** · “The whole keyboard quits for half a second. Even the lights blink.”

Unrelated switches rarely fail at the same instant. Check their common data path, including the small USB board.

### ARC S2 · Game console

**Airflow sensors** · Compare fan speed with exhaust flow and junction temperature. Read all three before drawing a conclusion.

**Blocked fins** · “It sounds like a hair dryer. Halfway through a game it just shuts off.”

A spinning fan tells you its motor works. It cannot prove air is making it through the fins.

**Fan seating** · “The fan rattles. The screen goes dark when a game loads.”

A clear air path does little if the motor loses contact. Compare the speed signal with the rise in temperature.

### Grove C1 · Desktop PC

**Thermal map** · Compare idle and loaded readings. The fan reports rotation. The core sensor reads inside the chip. The vane measures actual air. RAM checks both banks.

**Dry die contact** · “My PC keeps overheating. I don’t even have anything open. What am I doing wrong?”

Heat has to cross the gap between two surfaces. A broken contact pattern can limit transfer even with clear fins.

**Second memory slot** · “It keeps freezing when I have more than a couple tabs open.”

Compare the memory channels under the same load. A failure in just one bank points toward its module or socket.

### Loop K7 · Cassette player

**Tape transport** · Watch both reels under each transport setting. Their speeds can differ, but both should move under steady playback.

**Drive belt** · “I found my dad’s old tapes. I can hear the motor, but the tape won’t go.”

Compare input motion with output motion. The belt transfers torque between the pulleys.

**Drive motor seat** · “It starts, plays all wobbly and slows down.”

Both directions share a motor. Check its seating if speed wavers in both directions with a healthy belt.

### Harbor R6 · Wi-Fi router

**Range sweep** · Compare gateway replies near, halfway and far. Signal normally weakens with distance. Check whether replies drop at the same point on a second pass.

**Loose coax leads** · “The Wi-Fi works if I sit right next to it. Even the couch is too far away.”

A nearby receiver can mask loose antenna leads. A weak path through both connectors loses replies even at the middle mark.

**Tilted antenna module** · “It’s fine near the router, but not across the hall anymore.”

If the middle reading is sound and only distant replies go missing, inspect the radio module seat. Compare its alignment with the two coax leads.

### Pip 8 · Pocket arcade

**Stick gates** · Compare the lever’s position with the returned position. Each gate should register once. No gate should remain held after release.

**Return spring** · “My little guy keeps going left even when I let go. Can you save my high score?”

A switch can stay active because of a mechanical load. Check how it returns to the center.

**Joystick gate seat** · “If I push the stick up and right, it catches before the corner.”

The gate limits travel. A skewed corner can block a diagonal even when the switches and return spring work.

### Oriole C3 · Compact camera

**Viewfinder** · Compare a stored reference frame with the live preview. They share a display but take different paths to it.

**Sensor flex** · “I can still see my old photos. When I try to take a new one, it’s just black.”

A working display rules out many causes. Compare the live image path with stored image playback.

**Storage seat** · “The preview looks right. Half my pictures don’t save.”

The live sensor and saved image travel along different paths. A steady preview can coexist with a failing storage connection.

### Lumen T22 · Portable TV

**Panel patterns** · Look for marks that repeat at the same position in different test patterns. Compare a grid with a solid field.

**Creased flex** · “I can hear the weather report just fine. The picture’s all stripes, though.”

A flex cable carries many parallel signals. A crease can interrupt some lines and leave the rest working.

**Panel driver seat** · “It flashes a line across the screen. Sound keeps going.”

An identical stripe across unrelated images can follow one driver channel. Check the driver connection before replacing the panel.

### Ferry S8 · Stereo speaker

**Frequency sweep** · Sweep from low to high. Tap L/R to isolate each channel and repeat. Compare left and right at the same frequency. The display works with sound off.

**Woofer lead** · “It’s loud enough, but where did the bass go? It comes back if I tilt it.”

Compare the low and high parts of the signal. One driver can fail while another continues playing.

**Crossover socket** · “It goes really thin for a second and then sounds normal again.”

A crossover divides the signal by frequency. Losing just one band can point to a connection at that split.

### Coast Go · Handheld console

**Stick center** · When you let go, both axes should settle at zero. A marker that keeps drifting without pressure is different from a missing direction.

**Debris under stick tab** · “The camera keeps spinning. I’m not even touching the right stick.”

Read the resting position before pushing to the stops. Trapped debris can offset the center even with no input.

**Loose stick module** · “I can move around fine. The camera barely turns to the right.”

A shared supply fault would usually affect both sticks. Compare the end stops before assuming the sensor is worn.

### Mica P4 · Mobile phone

**USB link** · The dock’s plug runs in a test cradle. Compare the data link at the center and both edges of its travel.

**Port debris** · “My car keeps saying the phone’s gone. Tried three different cables already.”

A plug can supply power and still miss a data contact. Compare the two paths before changing a board.

**USB board seat** · “The cable clicks in and it charges. File transfers keep stopping.”

A charge indicator confirms one route through the plug. The data pins have their own contacts and can be less tolerant of movement.

### Canvas D9 · Drawing tablet

**Pen grid** · Compare the pen’s motion with the trail left on screen. Change the angle of your stroke and see whether a gap moves with your hand.

**Digitizer flex** · “See this gap in the line? It happens with every brush. I thought it was the pen.”

A repeatable gap at the same coordinate points to a sensor row or its connection.

**Right cell seat** · “I get weird gaps in my sketches when the battery’s low.”

Compare a long stroke with brief taps. A weak source connection can disturb an otherwise healthy sensor under sustained demand.

### Grove L14 · Laptop

**Memory banks** · Each bank holds 8 GB. Check them separately, then together. F8 applies the same fan speed target to both sides. Compare the measured speeds.

**Memory seating** · “It’s so slow now. It says eight gigs. I’m sure I paid for sixteen.”

A second bank gives you a reference. Compare detection and seating on both sides.

**Right fan seat** · “One side feels hot. The other side is blowing cold air.”

With two fans, compare each speed signal against its own air path. An average can hide a stalled side.

### Leaf E6 · E-reader

**Page controls** · Watch the page count. Use the touch surface and both switches to ask the display for a new page.

**Page key film** · “I keep having to tap the screen. The next-page button quit halfway through my book.”

Compare two switches that share a circuit. A single missing event points to a local path.

**Display seat** · “The page count changes, but I see bits of the old page.”

An input can be registered even when the image does not update. Check refresh separately from button events.

### Lark 25 · Mini synthesizer

**Keybed monitor** · Check the reference tone, then compare note-on and note-off across octaves. If alternate keys drop, repeat one pitch to test the voice cycle.

**Keybed ribbon** · “I took this to rehearsal and half the keys went quiet. The little pads still work.”

When adjacent keys go quiet together, look for a path they share.

**Voice B seat** · “Sometimes the notes go quiet. It’s different keys every time.”

A synth can assign successive notes to different voices. A repeating skip across pitches can follow a voice board instead of a key.

### Grove N5 · Mini PC

**Fan sensors** · The fan sensor reports revolutions per minute. Check the speed against chip temperature and exhaust before interpreting a low reading.

**Fan intake** · “This tiny thing used to be quiet. Now it screams at me and puts up a fan warning.”

A stalled intake produces a different speed trace from poor heat transfer. Check the speed signal first.

**Fan pod seat** · “The little fan cuts out and the whole box slows to a crawl.”

A speed signal that drops out at a repeatable step can indicate a loose fan pod. Compare it with the rise in temperature.

### Cinder X2 · Graphics card

**Frame pacing** · Compare the measured frame rate with each preset as the fixture warms. A faster fan alone cannot tell you if the chip is cooling.

**Cooler contact** · “Games run fine for about five minutes. Then I get a slide show and a wall of heat.”

A local hot spot and a cool edge can share a cooler. Compare contact and the pressure across the chip.

**Memory bank seat** · “Textures go stripey. It happens before the card gets hot.”

Compare the first cold frames against the later ones. Early corruption with stable temperature points away from cooler contact.


## Specialist index

These jobs use a separate receiving desk. You can investigate several suspects on one ticket. Each setting travels through one or more modules. A weak reading means at least one module on that route is faulty. A fully normal reading clears the entire route. To distinguish two faults on the same route, disconnect the stand and align the reader over each installed module.

**Worked example.** On the Velvet Loop, a normal reading at 3 ips clears A and B. Weak readings at both 5 and 7 ips share C. Check the pulse head with the spectral reader before recording C. Your case can have a different return. The readings on the closed machine and the physical scan on the open machine both count.

**Try it another way.** Suppose the deck turns at 21 rpm instead of 30 at 3 ips. The capstan and servo both drive that setting. A healthy pulse head tells you about neither of them. Scan A. If the reference is 635 nm with a 6 nm tolerance, a reading of 634 nm clears the capstan. Which part of the original path is left?

In Cozy, find one weak response and scan at least one module. If several fault sets still fit, the log suggests a scan to separate them. You keep your clean-call bonus while gathering evidence. Engineering requires two different settings, including a weak response, plus enough scans to narrow the answer to one set. From Field service onward, Engineering requires at least two scans. Both modes need all three for the last case. Test all three settings again after refitting and connecting the stand.

### Reading the tables

The middle columns give the three healthy outputs in control order. Letters in each cell identify the modules that signal depends on. The right column names the three modules in order. A module is suspect when its reading falls outside the scanner’s displayed reference band.

### Contraband

Spectral reader · ±6 nm. One faulty module. This is the port’s recovery service for goods held in bond.

| Instrument and settings | First | Second | Third | A · B · C |
| --- | --- | --- | --- | --- |
| **Velvet Loop deck** · 3 / 5 / 7 ips | 30 rpm · A+B | 50 rpm · A+C | 70 rpm · B+C | Capstan · Servo · Pulse head |
| **Glow Arc light** · Red / Green / Blue | 86 lx · A+B | 92 lx · B+C | 78 lx · A+C | Emitter · Diffuser · Ballast |
| **Vista Pocket viewer** · Frame 1 / 2 / 3 | 36 lm · A+C | 64 lm · B+C | 80 lm · A+B | Focus rail · Shutter · Light pipe |

### Field service

Thermal camera · ±3 °C. One or two faults. These are retired weather and survey instruments.

| Instrument and settings | First | Second | Third | A · B · C |
| --- | --- | --- | --- | --- |
| **Gust field vane** · Gate 2 / 4 / 6 | 48 rpm · B+C | 96 rpm · A+B | 144 rpm · C | Bearing · Pick-up · Counter |
| **Ridge inclinometer** · 10° / 25° / 40° | 10° · A+C | 25° · B | 40° · B+C | Gimbal · Scale · Damping |
| **Sleet barograph** · Stroke 1 / 2 / 3 | 12 mm · B | 24 mm · A+C | 36 mm · A+B | Bellows · Linkage · Stylus |

### Orbital lab

Dark-field microscope · ±4 points. Two faults. These fictional flight instruments have a shared test stand at Tramworks.

| Instrument and settings | First | Second | Third | A · B · C |
| --- | --- | --- | --- | --- |
| **Iris star camera** · 4 / 8 / 12 mm | 18 counts · A | 72 counts · B+C | 162 counts · C | Baffle · Sensor · Preamp |
| **Halo sample wheel** · 60° / 120° / 180° | 60° · A+B | 120° · B | 180° · C | Indexer · Coupler · Encoder |
| **Solstice wing** · 30° / 60° / 90° | 45 mA · B+C | 78 mA · A | 90 mA · B | Bias rail · Wing bus · Junction |

### First contact

Interference scope · ±9°. The first three instruments each have two faults. All three modules on the one-off Pine beacon need work.

| Instrument and settings | First | Second | Third | A · B · C |
| --- | --- | --- | --- | --- |
| **Whorl** · Moon 1 / 2 / 3 | 3 arcs · A+B | 5 arcs · C | 7 arcs · B | Shell · Tide · Eye |
| **Singing reef** · Spire 1 / 2 / 3 | 4 lights · A | 6 lights · C | 8 lights · B+C | Seed · Chorus · Funnel |
| **Moving atlas** · Gate 1 / 2 / 3 | 5 stars · B | 7 stars · A+C | 9 stars · A | Meridian · Crown · Path |
| **Pine beacon** · Horizon 1 / 2 / 3 | 3 stars · A+B | 6 stars · C | 9 stars · B | Whorl · Reef · Atlas |

### At the cradle

| Control | What to try |
| --- | --- |
| Drive | Turn the white line to the mint index. |
| Ribbon | Slide each clamp until the stripe crosses both contacts. |
| Cleaning | Sweep the entire length of each strip. |
| Bond | Touch the marked points in order. A stray tap breaks the path. |
| Rings | Match white notches to amber pairs. A ring also turns its neighbor in reverse. |
| Pearls | Read the returning sequence, then touch the pearls in that order. |
| Chorus | Use the three lower pearls to bring blue bars to amber marks. A touch also raises the channel to its right. |

A missed point on a bond or pearl path counts as a correction immediately. Each card can cost you one correction in total, including failed SET checks.

If the readings disagree, use the physical log. You can leave the bench between observations and return to the same instrument. Returning an unresolved case forfeits its fee. Taking that same offer again keeps its correction history.
