# Build 2 workbench interaction contract

This is the implementation brief for the creator's revised mouse and test flow on 28 December 2026. It supersedes the first alpha's front view, press-and-drag fastening and fixed return holes.

## Ownership and flow

The session owns each repair, power-driver selection, stock ledger and equipment inventory. A bench borrows one repair, the shared drawer layout and current stock while its session is active. Input adapters invoke bench commands, which check tool and station prerequisites, apply a change via repair.gd or service.gd, then emit changed on success. Camera movement, temporary diagnostics, holding a screw or moving an uncommitted part never transfers ownership. HUD rendering and coach prompts read the same state.

The repair tracks four socket states. Each cover has four housing screws. Some internal assemblies also use captive fasteners. Each empty socket contributes one loose screw to the tray. Two housing screws of the same length and pitch are interchangeable on a device. The tray subtracts a compatible screw once on the first tightening turn. A different pitch or length is rejected without changing the device, inventory or selection. UI labels identify profiles independently of source holes.

## Acceptance before implementation

1. In a 1280 x 720 logical viewport, the serviceable device stays entirely above the mat through yaw and pitch changes. No covered component can be manipulated through the panel. Every screw that is visible near the top of the window accepts a press. Reference failures are in build/two/bench_begin.log.
2. Holding right and moving toward a corner moves the camera toward that corner in all bench views while keeping the equipped tool. A wheel zoom follows the pointer. Recenter and scope return restore a usable viewpoint. Switching focus cancels any uncommitted gesture.
3. A held manual driver loosens counterclockwise and tightens clockwise. Vertical swipes, straight motion, tiny jitter and turning the wrong direction produce no mechanical progress. A complete manual circle seats or removes one screw in two half-turn increments. Each increment commits once. A click with an intentionally equipped electric driver performs the full action. Optional assist provides a keyboard or click alternative for people unable to make circles.
4. Diagnosis and verification take place in a side panel. No test can be run with absent equipment, without a connection or with an exposed case. A sweep commits only on completion. Cancelling, changing jobs or leaving focus cannot grant credit. Reopening invalidates the test. A wrong tool or unavailable action names a recovery path.
5. The current step gives one instruction and the relevant binding. Optional target coaching points to real exposed work. The side panel, information overlays and drawer editor cannot trigger work underneath. Rendered fixtures cover manual and electric drivers, repair stages, diagnostic gates, compact and wide displays and reduced motion. Input fixtures cover focus loss.

Synthetic fixture inputs are regression evidence. Human comfort, realism, reaction speed and hardware accuracy remain playtest questions.

## How to play

- Open **Tests** on the right with G or the tab. Use the yellow phone to buy or borrow a missing tester, then collect the delivery. Each device needs its own tester type. Connect the lead and check startup. Cut the service feed if prompted before opening the case.
- Follow the paper ticket in the lower left. H toggles target coaching. Use 1 for the driver, 2 for the pick, 3 for tweezers and Space for an empty hand. A remapped action shows its assigned key. The full controls and drawer locations are available through the Controls menu.
- Hold the left button on a screw. Circle counterclockwise to loosen or clockwise to tighten. Release after the check mark. Optional motor assistance comes from the purchased, delivered and equipped electric driver. The separate accessibility setting supports a click or Enter per half turn with the manual driver.
- In Tech mode select a screw from the tray before installing it. The letters S, M and L mean short, medium and long. F is fine pitch and C is coarse. Match both letters. Hover over the head to see the full description. A mismatch leaves the selected screw in hand. Cozy mode can choose the matching screw automatically. PH00 or PH1 identifies the bit fitted for the device.
- Right-drag toward the detail you want to see, even over the test panel. Scroll to zoom under the pointer. Left-drag open space to orbit. R recenters the device. T shows the bench, X restores the device and C toggles the microscope.
- Close the housing and seat every screw before verification. Connect the tester again, restore power when prompted and run the remaining checks. A controller in Tech mode needs a drag to each edge of each stick and four presses each for the D-pad and face keys. Choose **Finish testing** when complete.
- Esc cancels a sweep. Focus loss cancels pending input. U reopens a repaired device and clears its previous verification.

## State and simulation

`turns` holds four integers from 0 through 2. Zero means removed, one partly threaded, two seated. The optional `assignment` is a compatible one-to-one permutation of tray identities. Omitted storage takes the identity order. Compatibility checks and mesh variants use the device’s profile table in `fasteners.gd`. All measurements, fit profiles and tester readings are fictional game data.

`equipment` grants access to the appropriate tester group. An outstanding delivery sets `tester_ordered` solely for guidance. The active connection, in-flight sweep and pointer capture stay local to the bench. A full startup sweep lasts 1.05 seconds, a large-device check 1.55 seconds and an automatic controller bank check 0.62 seconds. Controller `samples` remembers partial four-direction input as bit masks until the bank passes or the job reopens. The session records each accepted change through the existing signal.

## Local verification

All fixtures use synthetic ticket data. Reproduce from the project root with Godot 4.7.2. The shared workstation used the existing serialized launch script.

```powershell
& ./build/playtest/run.ps1 -Log build/two/bench_turn_rerun.log -EngineArgs @(
    '--headless','--quit-after','2000','-s','bench/turn_test.gd','--','--fixture'
)
& ./build/playtest/run.ps1 -Log build/two/bench_render_rerun.log -EngineArgs @(
    '--audio-driver','Dummy','--disable-vsync','--fixed-fps','30','--resolution','960x540',
    '--quit-after','500','-s','bench/visual_test.gd','--','--fixture','--compact'
)
```

Substitute the script paths below for other checks. Append `--all` after `--fixture` for hardware. For 1280 × 720 captures use `1280x720` and omit `--compact`. The exports of the fixture renders and logs are local to `build/two`.

| Fixture | Observations | Log file |
| --- | --- | --- |
| bench/orbit_test.gd | Eight original failures, zero remaining. The ARC S2 minimum at 0.5 rad was −5.393. A screw at y=36.2 now accepts a press. | bench_begin.log, bench_finalorbit.log |
| bench/navigation_test.gd | 882 checks. All 80 housing screw centers on 20 devices hit before and after pointer zoom. The minimum visible housing bound was +0.056 across the sampled poses. Five HUD zones clear and restore, including the controls and tooltip. | bench_finalnavigation.log |
| bench/turn_test.gd | 1,786 checks, including 1,008 synthetic gesture traces, compatible and incompatible fits, focus loss and edge screws. Half turns committed during the same process frame as the movement. | bench_finalturn.log |
| bench/diagnostics_test.gd | 1,172 checks across 20 models for missing, ordered and connected testers, interruption, verification, temperature labels and reopening. | bench_ordered.log |
| bench/bench_test.gd | 323 controller assertions covering both difficulty modes, rejected actions, live audio cue IDs, tools and refitting. | bench_postdock.log |
| tests/hardware.gd --all | 2,000 checks across the other 19 devices in both modes. | bench_postcable.log |
| tests/bench_drawers.gd | 3,068 drawer and organizer checks. | bench_finaldrawers.log |
| bench/assistance_test.gd | 64 keyboard-only checks with remapping, overlay interruption and 28 accepted changes. | bench_assist.log |
| bench/visual_test.gd | 21 captures at each size using the real HUD and a fixture identity, including tester operation, scope, drawer, motor and the zoomed corner case. | bench_v1280.log, bench_v960.log |

A future physical playtest should check edge capture with a mouse on the actual window border, circle comfort with a trackpad, legibility at the chosen display scaling and whether the tool and tester hints are sufficient without coaching. Automated viewport inputs do not emulate the physical operating system cursor boundary.
