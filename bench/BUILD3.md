# Inside a repair

Open **Tests** with G, connect the correct tester, capture readings, then record a diagnosis. Disconnect the fixture when prompted. Use the driver to park the housing screws and the nylon pick to release the lid.

The open assembly still supports the device's original service procedure. Select a circuit board with an empty hand, click **Parts**, or press **V** for a wider look at the hardware. Each bay shows its actual assembly at a useful size. A numbered bay holds a part in place. **OUT** marks a part resting on the mat. Fit it again before tightening the retainers. The same positions hold the same components across saves.

- Press **1** to select the driver. Then hold the left mouse button on a screw and make a counterclockwise circle to back it out, clockwise to tighten. When equipped, the electric driver handles the turn on a click. A captive screw stays in its own well.
- **Space** puts a tool down. Use an empty hand to lift or replace an assembly. Check the plug and fasteners before pulling. A second pull against resistance can bend the retaining clip. Straighten the marked clip with **3** tweezers. There's a $0.50 repair charge.
- Use **2** for the nylon pick and **3** for tweezers. Some engineering repairs need a drag to the matching terminal or a wipe across the contacts. **4** takes a spot reading. These readings change as you work. Use **J → Measurements → Probe log** to compare the first and latest results. Only a full test in the drawer counts for sign-off.
- Use **C** for the microscope. In an unguided repair the lens follows the selected area. The wheel zooms to the pointer. Right-drag pans the camera, and **R** resets it.
- **H** switches optional guidance on or off. A highlighted goal is one route through a repair. It does not restrict which modules you may handle.
- Refit the components, tighten the retainers and press **V** to return to the housing. A controller's battery goes back on its usual connector in assembly view. Close the lid and test again. If it fails, **U** reopens the job after you leave the test drawer. The completed work and material costs remain.

The simulation uses fictional low-voltage fixtures. The measurements and operating steps are for the game.

## Two-channel oscilloscope

The **Oscilloscope** button appears in Tests when the correct tester is connected and on the measurement list. Drag a lead to choose a point on the simulated fixture, set the volts and milliseconds per division and pick a rising or falling trigger. A is the trigger channel. Both channels can go to the same jack. Reference uses dashed lines. AC subtracts each trace’s mean. The return line expresses three sensor events as pulses. Page five of Field notes identifies them for the current model. The current repair state drives all six taps, so you can compare faults that mask each other across retests. Only regular readings count toward diagnosis and pickup.

## Playtest reference

| Service point | How to inspect it | Available work | Kit charge |
| --- | --- | --- | --- |
| J1 loom | Measure across the harness and check the alignment mark. | Reseat the connector. | $0 |
| P1 contact fingers | Inspect the gold contacts and compare their resistance to the nominal range. | Use the contact pen from the kit. | $0.80 |
| L1 link | Look at the bridge and measure continuity. | In Engineering, isolate the two-pad mount, wick the joints, transfer the link, apply flux, solder and verify. Cozy also permits a tweezer swap. | $1.75 |
| C1 interface | Compare the card's junction reading with the spare. | Open the keeper, park its screw and exchange the card. Secure both again. | $5.50 |

Each device has an original procedure, six shared fault variants and a fault in a specific removable assembly. A double fault can improve on one circuit while remaining unfit for pickup. A trial fit, returning the same part, or handling a healthy board does not record a replacement. Unnecessary kit work is still charged. A new install or a cleaning action is charged once. Handled subassemblies include the board, cards, retained modules and their attached soldered parts. The two L1 pad joints have independent heat, flux, wear and quality on applicable Engineering tickets. Other soldered packages remain with their parent assembly.

## Inspecting individual components

In Parts, point at a board or component and press **I**. You can also open the caddy with **B** and choose **Inspect parts in 3D**. Drag the part to rotate it, right-drag to pan, use the wheel to zoom or double-click to fit. Try Low light and move the cursor to sweep a light across the model. Change parts using the left and right arrows. The lifted board shows the service side.

The training fixture measures a single pair of contacts. Choose Ω for resistance or Vf for a diode measurement and drag from A to B. A diode needs the leads in the indicated order. A reversed diode check or mismatched range leaves the log untouched. Readings share the probe log with tool 4. Press I or Esc to return to the mat.

## Implementation notes

The parts mat is an inspection layout. It rescales components into separate bays, with the reverse side shown as an enlarged service area for the shared interface. It uses the project’s existing model libraries. The controller has three serviceable modules in addition to its board. The other 19 devices have 68 model-specific bay assemblies. Across the 20 models, 149 internal retainers have independent states. This excludes the four housing screws on each model.

The authoritative data is the ticket's casefile and teardown dictionaries. Parts, camera and tool selection are session-local. The state persisted for each internal retainer is omitted when seated, −1 for backing out, 0 for parked, or 1 for tightening. The state also preserves detached components, a keeper latch, any damage, the number of bent clips and the work ledger. Reopening invalidates verification. Legacy tickets without either dictionary keep their earlier rules.

Jig projections use separate cached mesh fragments. The controller and the 16 newer devices reuse their original model definitions. The three earlier merged imports use triangle ownership in assembly_map.gd to preserve the original normal maps, tangent frames, finishes and colors. If the original imports change, use tests/teardown_map.gd with the shared engine launcher, then run tests/teardown_map.py in the existing production environment from the repository root. The latter compares the existing constructors to the engine import and writes only the ownership table. The game does not depend on Python.

The inspection viewer projects the live 3D meshes without changing their parents. The visible coating on P1 uses the material shader in contact_face.gdshader. Each model has its own board note and separate descriptions for its modules in part_notes.gd. The offline field manual uses the same descriptions. The exam3 and exam_models3 fixtures exercise the meter, camera and physical projections.

## Isolated checks

From the project root, run one fixture at a time with the console binary. No player save or shift is required.

~~~powershell
& $gd --headless --quit-after 5000 -s tests/teardown.gd -- --fixture --all
& $gd --headless --quit-after 5000 -s tests/teardown_guidance.gd -- --fixture --all
& $gd --headless --fixed-fps 30 -s tests/exam_models3.gd -- --fixture
& $gd --audio-driver Dummy --disable-vsync --fixed-fps 30 --resolution 1280x720 -s tests/exam3.gd -- --fixture --capture
~~~

The primary fixture drives the viewport with synthetic mouse and keyboard input and calls the instrument result API directly. It covers all device and diagnosis combinations, optional service, failure and reopening, spot readings, persistence, checks for malformed state and verification. The keyboard fixture follows the optional guide with short gestures on four models. Render review saves sample states for the desktop, controller, radio, laptop and TV under build/three. Full instrument gestures and campaign playthroughs use their own integration fixtures.
