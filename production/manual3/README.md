# TechSim Field Manual • Build 4

This is the offline companion to TechSim Build 4. It uses the same measurements and part descriptions as the game. Expand **Parts and screws**, then choose a board or component name to read about its role. Open **Oscilloscope** beneath the case controls to inspect the same intake ticket with two probes. **Tests → Open this ticket’s scope** takes you back to the current case without changing it. In **Tests**, compare the loom, contact fingers, two link types and card mounting. **Specialists** connects each live setting to its healthy output, signal path, reader and module adjustment. Later contracts require an explicit reveal, with a separate reveal for the last case. The workbook clears its session on reload.

## Folder layout

The authoring files can live at production/manual3 or build/four/manual4/author. Python finds the project by locating the parent project.godot. It uses the matching Build 4 data tables, artwork and an export of the live diagnosis readings.

Create build/four/cards.json by running tests/cards3.gd in the project's isolated editor fixture with the user argument --fixture. Use the project's normal serialized engine launcher. The HTML assembler does not launch Godot. Regenerate cards.json after changes to the game’s signal, diagnosis or ticket models. Include scope.html, scope.css, scope.js, scope_qa.py, study.js, study.css and study_qa.py alongside the other authoring files when moving or packaging the author folder.

Use Python 3.11 or newer. From the project root, set $py to the local Python interpreter. The first two commands require only the standard library. On this Windows machine the last command uses the existing Playwright package and the installed Microsoft Edge in an isolated, headless, offline session.

~~~powershell
& $py -B -X utf8 production/manual3/build.py --strict --art
& $py -B -X utf8 production/manual3/audit.py --cards build/four/cards.json --receipt build/four/manual4/final-plates.json
& $py -B -X utf8 production/manual3/qa.py --strict --out build/four/manual4/final-review
~~~

For a direct audit of the delivery copy, give audit.py --html "C:\full\path\TechSim Field Manual.html". Use --html with qa.py to open the same delivery copy, and --out to give the screenshots a separate folder. The switch --root points the image audit at the original game tree if necessary. Give audit.py --cards the matching fixture export to compare every embedded trace with its source. A receipt is optional. The default audit requires exactly 77 original PNGs. It checks names, hashes, aspect ratios, dimensions, complete PNG chunks and CRCs. The 64 plates include a 4K title image and ten matching fixture close-ups. Each plate is at least 2048 pixels wide. The 13 instrument portraits are 1600 × 900. The audit also checks 160 distinct practice cards and 46 lesson keys. It also checks the six nominal and 48 intake traces per model. The strict assembler rejects missing frames, invalid encoding or voltages outside the simulated fixture’s range. While local renders are still in progress, omit --strict during assembly and use --partial during an interim audit. Missing close-ups leave the caption and the measurement visible. The HTML does not substitute a different connector or card for a missing detail.

## Delivery

The HTML lives in build/four/manual4. Deliver **TechSim Field Manual.html** and the sibling **Illustrations** folder, preserving the models, seats, fixtures and instruments subfolders. All CSS, original vector diagrams, script and game data are embedded. Reuse an existing matching Illustrations folder to avoid a second large copy. The HTML is read-only, stores no history and needs no network. The design notes, source and QA outputs are optional authoring materials.

## Physical access and specialist data

The build reads the board stack, captive screw counts and available modules from bench/teardown.gd. The controller uses its three handheld assemblies. The other models use the same upper-to-lower seat dependencies as the 3D bench. In particular, the PC chassis tray stays under the board. A seat-only repair exposes just that seat. The diagram under Spot readings is a study of both faces together.

In Engineering, a new specialist order must be taken during an open shift before 5 PM. An already accepted case can continue after hours or on the next day.

The specialist workbook reads signal paths, nominal outputs and module functions from specialists/instruments.gd. It uses the controls and calibration descriptions from specialists/notes.gd and specialists/calibration.gd, plus campaign prices and chapter names. The inspector on a particular instrument has its own reference. Look up the tolerance here and use the live reference on the actual card.

After assembling the HTML, compare the embedded data against the runtime functions in the isolated editor fixture.

~~~powershell
& .\build\playtest\run.ps1 -Log build/four/manual4/parity.log -EngineArgs @('--headless','--fixed-fps','30','--quit-after','13000','-s','tests/manual4.gd','--','--fixture')
~~~

This read-only test opens the HTML under build/four/manual4 and checks 900 bench readings and all 5,120 evidence subsets, then compares all 20 access routes, 13 sets of evidence gates, 39 setting paths, 39 module adjustments and the equipment prices. It replays the 13 setting values photographed for tests/specialist_plates.gd at serial 352. If a portrait changes, check its readout in build.py and the teaching prompt in study.js. The test does not require a game profile or browser. The optional authoring manifest records plate hashes under `plates` and instrument hashes under `instruments`. Both use paths relative to Illustrations.

## Reading a scope capture

The scope uses the fixture in bench/signalscope.gd. The six jacks, in order, are Source, J1 jack, P1 edge, L1 out, C1 logic and Return. Each device has one reference set and eight sets indexed by case variant. The casebook intentionally presents the variants in a different order. The exporter stores one cycle per jack as 1,024 unsigned little-endian millivolt samples encoded in base64. The full catalogue has 1,080 traces and 1,105,920 captured values.

The workbook opens a frozen frame with A on Return and B on J1. Solid lines show the intake unit and dashed lines show the healthy one. Return represents three normalized sensor events following a synchronization pulse. The numbered buttons sample their expected times even when a signal is absent. A quiet feed can hide more than one problem.

- Adjust Time / div to zoom in or repeat the same capture. The horizontal grid spans ten divisions. Full frame shows exactly one period. For shorter spans, move Window start to examine a different part of the cycle.
- Both channels share eight vertical divisions. DC uses the fixture ground. AC subtracts each trace’s own cycle mean. Volts / div changes the display without changing the data.
- Drag the graph, tap an event or move the slider with the arrow keys. Each step advances one sample. Pin a sample and move again to compare the times and voltages. A new ticket resets the scope. These readings do not count toward the five tests or reveal the solution.
- In the game, connect the tester and open Oscilloscope in Tests. The live instrument also includes a trigger, free run, freeze and two draggable cursors. In the workbook, the captured period starts at sample zero.

## Interaction and validation

1. Open the HTML from disk. Compare the controller’s Supply with Inspection. Try an unsupported hypothesis and read the feedback. A fresh comparison becomes necessary. Directly revealing a solution is always available in the manual.
2. Search a two-fault case. Compare the probes on the study board. The graphic combines different physical views for legibility. The desktop game keeps the authoritative test state and stores spot readings at J → Measurements → Probe log.
3. Exercise a different model, its second removable-module issue and the fastener inventory. Enlarge an illustration, toggle actual size, pan with the browser and use Escape to return. Test both mouse and keyboard.
4. Open the scope. Compare the healthy overlay, move the cursor between event slots, pin a reading and inspect a different pair of jacks. Check the readouts in AC and DC, then return to the same meter.
5. Review First day, Tests and Workshop. Follow an example into the casebook, then read the custom-commission goals. Compare a pair of close-ups from an answer and return to the same point and meter.
6. Open Specialists. Try each setting and compare the path with the module list. Inspect each later chapter only after confirming the spoiler prompt. Choose Hide all spoilers or reload to remove the later material from view. The page never reads campaign progress.

The player-view QA script drives real browser controls for these routes, including filtering, wrong answers, keyboard focus, image zoom, narrow layouts and recovery. The exhaustive catalogue pass invokes the rendered DOM buttons while images are intentionally unavailable, proving the readings and lessons survive missing artwork. The specialist checks request the 13 portraits through their chapter controls and check all 39 path choices. The separate image audit verifies actual PNG originals. The scope test reads all 1,105,920 values back from SVG vertices with an independent decoder and checks 1,920 cursor readings. It also verifies keyboard, pointer and emulated touch input, reference controls, cursor deltas, isolation and small-screen layouts. A deliberately widened control, a broken fixture and six malformed scope records exercise the failure detectors. The --quick option skips the two exhaustive catalogue checks.

The reference uses the game’s simulated probe readings for a fixture with serial 12. Serial-dependent values can vary inside the game. The GDScript export supplies the diagnostic observations. Spot values come from the assembled state in bench/teardown.gd, mirrored in spot.js for study. Recheck those values and all controls after changing their contracts. Only Windows Edge has a browser receipt. The phone checks use viewport and touch emulation. Physical phones, other browsers and human comprehension require further playtesting.
