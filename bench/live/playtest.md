# Live diagnostics • playtest sheet

## Player route

Choose Play → Practice, Wireless controller and Battery lead. Start the repair, open Tests with G, and slide the keyed plug left into the adapter. Try each instrument before choosing which evidence to record. The diagnostic guide is an optional illustrated explanation. Return to the instrument to continue the test.

- For supply, explicitly enable the 5 V fixture. Move black to COM, read IN with red, then move red to OUT. A negative reading with reversed leads is a useful observation but will not qualify. With continuity selected the power button must interlock. Isolate and span IN and OUT in either direction.
- For inspection, slide the head through all three stops. Compare the edge contacts, harness and link, and the local component beside its removable module. A healthy-looking face can still hide an electrical fault.
- For load, use the fixture dial or its two step keys. Hold Apply at the labeled rating. Try a short press and a deliberate over-limit setting before collecting a settled sample. Assist permits a tap to latch Apply.
- For the input map, circle each stick and then click its center. Press the four face buttons and four directions separately. Use the minus and plus keys on the controller to compare the left and right vibration motors. The count tracks attempts. The instrument can record that nothing came back.
- Review evidence, choose a fault and submit it. On a failed retest, U isolates and reopens the item even while a second instrument is open. An interrupted sample never commits by itself.

Wheel zoom follows the pointer. Over an encoder, frequency dial, range control or load dial it changes the setting. Right drag pans the device and R fits it. Esc releases a held input, returns from a guide or returns to the list. F3 replays the current guidance. F1 opens controls, F11 toggles fullscreen and M mutes unless you are typing a test letter. Physical-key capture is opt-in on the keyboard test. Esc releases it. Tab, Enter and the arrow keys offer control-by-control alternatives. The optional 440 Hz synthesizer test tone uses the Tools bus. All necessary responses remain visible when sound is muted.

## Device differences

| Model | What to manipulate and compare |
| --- | --- |
| Controller | Separate tilt, click, D-pad, buttons and each motor |
| Handheld | Both stick ranges and rest positions on the integrated LCD, clicks, directions and buttons |
| Arcade | Eight lever gates and both action buttons on the gate monitor |
| Keyboard | Individual key travel and release, including both ends of Space |
| Synth | Reference pad versus low, middle and high note-on and note-off events |
| Mouse | Left and right click, wheel pulses in both directions and pointer tracking |
| Laptop | F5 for bank A, F6 for bank B, F7 for paired memory, F8 for both fans at the same target |
| Desktop | Idle and load, fan tachometer, core sensor, air vane and paired RAM |
| Mini desktop and console | Idle and load, fan speed, core temperature and air movement at the exhaust |
| Graphics card | Idle, 3D scene and memory workload with clock, fan, frame and thermal readings |
| Radio | Move the tuner between three presets and compare RF level with audio return |
| Router | Slide the receiver from near to far, comparing signal and gateway replies |
| Phone | Seat the test connector and check the link across the fixture's permitted travel |
| Portable player | Play, rewind and fast-forward with both reels visible |
| TV | Compare remote-selected patterns for persistent lines |
| Camera | Compare live view, shutter capture and stored image |
| Tablet | Draw a continuous angled pen stroke through all three bands |
| E-reader | Try the two page keys and touch input while watching page number and image |
| Speaker | Sweep low to high over both channels, isolate left and right |

## Reproducible checks

Set $gd to the Godot 4.7.2 console executable. Run from the project root after the first import.

~~~powershell
& production/fixture.ps1 -Engine $gd -Test live4 -Options '--sweep'
& production/fixture.ps1 -Engine $gd -Test live4_edges -Window 1280x720 -Capture
~~~

The helper isolates the editor profile, adds the fixture flag and serializes the runs. Use the script base name without the extension. For a graphical run set -Window and use -Capture where captures are supported.

| Fixture | Suite option | Coverage |
| --- | --- | --- |
| tests/live4.gd | --sweep | Twenty model keys × all five real viewport tests |
| tests/live4_matrix.gd | none, --thermal, or --common | Input, system and shared instrument batches. Each uses eight fault variants and a repaired state |
| tests/live4_edges.gd | --capture | Power interlock, mistaken contact, interruption, short load, breaker trip, stale ticket, focus loss, failed retest, camera and guide controls |
| tests/live4_sections.gd | none | Compare source geometry, all mesh channels, transforms and materials before and after a repaired build |
| tests/live4_main.gd | --capture | Main scene through title, practice, measurements, diagnosis, lesson and repair view |
| tests/live4_hotkeys.gd | none | F3 guidance and F5 through F8 in the main scene |
| tests/live4_photo.gd | --capture or --quit-pending | Camera photo delivery, interruption, reuse, shutdown and keyboard focus |
| tests/live4_showcase.gd | --capture --collection | Wide and compact models, travel shots, thermal readouts, inspection, guide and timing |

The adapter contract is in [contract.md](contract.md). These checks use synthetic viewport events and fixed simulation steps. Timing from event dispatch to the engine's frame callback excludes physical mouse, display scanout and player response. Playtest comfort, lesson clarity and actual sensor equivalence require human evaluation. Fixture thresholds and service interfaces are fictional.
