# Continuity register

Bible 0.1 · approved review `9fe20e6a1226` · M01

All 86 indexed files matched the handoff SHA-256 entries. All 28 PNGs were reviewed together. The filenames below are relative to Game-Bible/media in the private handoff. The build uses original meshes and controls. It does not ship reference pictures or the browser prototype.

## Reference decisions

| Sources | Decision for this build |
| --- | --- |
| garage-v01, garage-playable, street-garage-v02 | Keep the warm silhouettes, open driveway and separate technician area. Widen the aisle and preserve service direction. |
| counter-intake-v02, line-advance-v02, queues-v03, pickup-v03, vision/01-counter | Use both lanes. Stagger Maya and Eli so the second face reads. Show the corresponding owner and live claim number. Queue changes are discrete, with walking cycles deferred. |
| shelf-v03 | Reserve five bays, one tagged tray per order. The two-customer slice uses two. Never reuse the player's drawer slots for customer screws. |
| vision/source-workshop, vision/02-starter, vision/03-automation | Keep the shelf, pegboard, gold lamp, cream microscope, green cabinets and yellow phone in order. Reserve future expansion for an adjacent bay. |
| vision/source-corner, vision/05-lounge | Anchor the orange couch with one resting dog, warm downlight, greenery and a separate coffee/display area. |
| controller-v01, controllers-v02, bench-playable, bench-v03, vision/04-bench | Use the battery-first study for R1. Preserve direct tool swaps and numbered keys. Retire the permanent tool panel. Keep the second PCB layout for another model. |
| vision/06-overview, vision/07-drawer, vision/08-microscope | Four distinct homes override the inconsistent concept count. The shell parks separately. Store tools, mat staging and the bit insert by unique slot. Use one two-contact socket under the lens and on the mat. |
| dark-v02, paper-v02, shop-slip-v03, slip-playable | Use one cream slip for previews and settlement. Show late reputation separately from the guaranteed Perfect tip. |
| feedback/felt, feedback/relay | Use Felt & wood. Keep a textual result, amber guidance and mute. Relay is comparison material only. Five mechanical cuts from feedback/felt.wav are used locally. |

## ARC R1 service definition

Original fictional wireless controller. The handoff specifies four screws and a disconnected pack. A [single real controller reference](https://www.ifixit.com/Guide/DualShock+4+%28CUH-ZCT1U%29+Battery+Replacement/22074) provided context for cross-head fasteners, case clips and handling a connector by its body. That revision also has a rear interconnect. The R1 uses a passive rear housing and simplified snap-in modules. No teardown images, brand marks or real-world torque values are part of the game.

| Hole, rear facing up | Position on the model in cm, X and Z | Return home |
| --- | --- | --- |
| 1 | −5.70, −2.96 | Upper left |
| 2 | +5.70, −2.96 | Upper right |
| 3 | −6.60, +3.25 | Lower left |
| 4 | +6.60, +3.25 | Lower right |

PH00 is the simulated driver. Two manual inputs or one powered input represent a complete loosening action, independent of actual thread pitch. Keep fastener length, thread type, actual torque, boss depth and retention force open until one reference assembly is measured.

No initial power response → expose the rear → clear four fasteners → release clips → inspect plug → seat and route → refit housing → return screws → power and input checks → store and notify → match claim. The power test can pass with suboptimal routing. Missing routing costs 16 points, incomplete input coverage 7, and an unchecked lamp 1. Reopening invalidates verification. A detached pack, motor or board blocks reconnection. The controller is a gameplay model pending expert review.

## Next review

- Compare the bench at room and close range. Prop scale, task lamp, screw homes, driver state and bracket placement should match an approved physical drawing. Room props are simplified representations.
- Decide whether the second controller should be issued before or after sleep in the walkthrough. Taking it before improves the two-job demonstration, while waiting avoids a late penalty.
- Before Runway production, approve the R1 revision, an exploded assembly, both drawer layouts, station scale and a matched set of front, rear, open and lens views. Preserve stable part IDs, pivots and contact locations. Test the same repair route after each substitution.
- Later scope includes real part wear, ESD, consumables, soldering, new device families, hiring, weekly bills, product design and automation.
