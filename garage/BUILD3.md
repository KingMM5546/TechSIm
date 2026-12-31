# Home workshop / Build 3

The garage stays 11 by 9 m with a 3.5 m/s, 0.28 m radius character. Local +Y is up. A player looking from the workbench toward +Z sees the lounge at left, loading hatch at right.

    Z -4.50    | device shelf | service bench | phone | palm |
               |                                         |
    X -5.50    | parcel table      clear center    plant | X +5.50
               | drop-off                         Bean  |
               | pickup                          switch |
    Z +4.50    | lamp | project desk | radio | coffee bar |

The mounted switch above the couch arm resumes the original order route. The stereo uses a 2.22 m cabinet instead of a 5.40 m unit. The freed 3 m becomes the player's upgrade bench. A sagging row of bulbs, taped cracks, concrete stains, patched drawers and a plywood wall frame the first shift. The dead work light, patched plaster, crooked drawer fronts and spare-leads crate all leave when the first restoration is bought. The plans on the second-hand worktop show the eventual twin arms. Reaching each upgrade changes the room on the same footprint, so existing routes and saved positions stay usable.

## Quick playtest

Start at the couch. Aim down at Bean and press E. Take a sip from the little mug on the arm tray. Facing the mounted garage switch, turn right for the coffee counter, stereo and project desk. Pick a tin at the counter and brew. The empty mug moves under the spout. Sip from the mug or use the coffee menu. Water the low pot by the counter and then the high trailing plant above the stereo. A new shoot marks each one until morning.

Aim at a cabinet door under the coffee machine and open it. Hold the right mouse button on the old computer. Walk into the center, turn the wheel, look down and release to put it on the floor. Press Esc while carrying to cancel instead. Use the rolling cabinet to return misplaced objects. Right-click its top to try a different spot and check Undo last move.

Change radio genre and check the art on the small sleeve. Turn to the other end of this wall for upgrades. Walk to the repair bench opposite the radio and open the box of old leads on the left edge. After restoration compare the pendant, storage, patched drawers, taped wall cracks and starter bin with the first shift. The illuminated production station shows the current ticket and percentage when automated work starts.

## Playtest contract

1. Keep existing morning and skip routes, the switch and the customer loop. Approach each of the three new stations from the center aisle in under 7 m on the ground at every stage. Every primary interaction remains usable with no extra purchase. House chores do not change repair scoring or money. Players may ignore them.
2. Check that the machine only runs with active automation, stops after a state transition, clears the worktop, and uses static poses when reduced motion is on. Preserve the original assets, warm lights and personal corner. New material overrides are instance-local.
3. Use the crosshair and E for activities, right mouse to move loose props and the wheel to turn them. A dropped object should fall, collide, settle and survive a reload. Movement is restricted to the studio. Ignore unsupported objects, overlapping geometry, blocked cabinet displays and grabbed customer devices. Lose focus or press Esc to cancel. Room reset must be an explicit player action. Keep props off the walking collision layer to protect routes. Invalid state or leaving the garage must never maroon a device.
4. Check large furniture from the rolling cabinet, or right-click the floor lamp, rubber plant or cabinet. Choose a free pad while keeping yourself and your loose items out of its footprint. Move a piece and undo its last move on the paper floor plan.
5. Morning places one sip on the tray. A fresh brew supplies three. Use the machine or the mug, select a tin to change blend, watch the pour, and sip. Prevent overfill and negative levels. Plant states are independent. Water a plant once a day, check its new growth, and prohibit repeated pours. Pet Bean from the original corner.
6. Two jobs for a single owner use their own serial, model and physical bay. A second pickup cannot keep a paid claim in line. Prevent simultaneous actors for the same person. Check two arrivals, the first return, a second claim and both exits.
7. Use the original paper colors and keyboard flow. Retain normal frame budget by sharing baked mesh materials, sleeping rigid bodies, clear input ownership and single-pass motion on the studio. Verify with actual Godot snapshots, deterministic state tests and viewport inputs. Physical motion comfort, visible framing on other machines and human enjoyment remain for the player.

All geometry is local. The project scripts in garage/art/shopfit.py call the existing environment kit. To regenerate run the authoring venv's Python from the repository root with garage/art/shopfit.py --rays 48. Then run Godot 4.7.2 headlessly with -s garage/art/cook.gd -- --fixture StudioHome. It creates garage/fittings/StudioHome.scn from garage/art/.scratch/StudioHome.buf. No runtime Python dependency.


## House objects

Sixteen loose pieces have mass, contact, grab, rotation, gravity, collision and a settled transform. They include the cup on Bean’s tray, two spare cups, three coffee tins, watering can, vinyl, sleeve, tape box, handbook, crate and four exhibits. The coffee machine collects an empty mug when brewing. A tipped mug may spill. Loose belongings keep the morning coaster clear, and an item on top must be moved before lifting a stack. Loading the room, getting a fresh mug, or renovating the room rechecks each settled object’s support. A cup left on the old crate drops to the bench as the crate retires. Open the glass door on the appropriate side to lift an exhibit. The door can slide back when its path is clear. The room controller deliberately keeps the character collision separate from the belongings so a dropped exhibit cannot trap you.

The rolling cabinet, reading lamp and rubber plant have selectable floor pads and undo. Appliances, lights, work surfaces and furniture are fixed or constrained. The overhead storage follows the renovation. The two roller-track shades and string lights are on the workshop switch with the pendants and later upgrade rails. Built-in tools uncover field notes, shelves link to supplies, the register shows accounts, the printer reopens the last receipt, and the keys under the house print open the household ledger. The large objects and architectural details remain grouped. Screws in the garage shell, individual leaves, bundled leads, books in a shelf mesh and other fixed decorative pieces do not all detach.

The framed house uses the dusk plate. A record sleeve beside the turntable follows the current station’s genre. Only the current cover and the house print are loaded by this scene. The music meters read the current Music bus level without changing audio. The robot station takes the current job and percent from the game state, and remains idle between jobs.

## Local checks

Run scripts with the shared playtest launcher and a fresh fixture only. Render checks add --capture and use the 1280 × 720 viewport. All rendered outputs are in build/three/home-*.png.

- tests/home3_view.gd checks all tiers and the three new primary stations.
- tests/home3_physics.gd aims at 67 starter fixtures, 16 loose objects and each primary station and verifies startup, placement, reload, cancellation, the loss of a supporting object and upper cabinet or light controls at every tier.
- tests/home3_input.gd uses the real viewport, paper panels, bindings, save and reload. It sets a private fixture path before starting.
- tests/home3_claims.gd exercises different-device returns by a single owner, with and without an accelerated wait.
- tests/home3_validation.gd checks invalid poses, every furniture destination, gripper and bridge clearance, lighting and the simultaneous drop of all sixteen objects.
- tests/home3_art.gd and tests/home3_capture.gd compose the room and animation samples. Tests use acceleration to sample a mid-gesture pose. The input run checks the complete actions at normal duration.
- tests/home3_finish.gd verifies the salvage bin, house print, cabinet door, removal of the patched finishes on restoration and active machine controls in the live scene. It captures each cover and the room before and after restoration.
