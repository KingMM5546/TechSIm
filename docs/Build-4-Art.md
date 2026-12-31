# TechSim · After Hours
## [Art Director] The working room

**Approved direction.** The original Game Bible 0.1 review, reference 9fe20e6a1226, establishes the approach to the neighborhood, desk, overview, drawers and close work in V03, V04, V06, V07 and V08. Build 4 follows the player's choice of After Hours B. The dusk house, horizontal title menu and soft green focus color connect a quiet first shift to the larger workshops. Existing character, device, music and environment assets remain part of the project.

**Visual priorities.** The device and the part being touched get the clearest silhouettes, highest contrast and strongest metal highlights. The green cutting mat anchors the scale. Cream enamel, dark rubber, brushed metal and copper show what can be pressed, turned and measured. A bright outline can help a new player find a target. In Engineering the appearance of a suspect contact should still give a clue with that outline switched off.

**Implemented.** The title, pause pages and business book share the same dark greens, type and tab order. At the desk, short tool labels and a collapsible lesson leave room for the cursor. The Tests drawer holds the choice of experiment, evidence and record button. The controls are on the modeled device or its physical test stand. A closed light or meter can give a useful negative result.

Eight original 3840 × 2160 story illustrations in `assets/chapters/` mark two new addresses, four changes of specialty, a signal and the homecoming. The player can revisit unlocked images and the accompanying narration in **F4 → Memories**. The story images are separate from the playable shops. The sky survey creates a print to mount in the upstairs gallery.

## [3D Artist] What to inspect

| Subject | Treatment | In the game |
| --- | --- | --- |
| Local devices | Parting lines, curved shoulders, recessed fasteners, screened legends, grille holes, sockets and contact surfaces distinguish the 20 models. The neighborhood versions economize on small details. | Play → Practice. Turn the unit, follow the edge with the pick, then compare the open shell with the part on the mat. |
| Parts | Seated components stay on the original device. A tray well fills only when its part comes out. The controller retains the pack and motors until lifted. A PC adds its own chassis carrier. An engraved locator on the reverse identifies the magnified service region and the model-specific board. | Open the housing and press V. Release a module, then press I. Change the light, flip the object and test the two marked contacts. |
| Bench | The raking lamp, meter, microscope, two drawers, stock and held tools use physical geometry. The DM-220 pointer turns to match the LCD. A locked feed stays dark on the continuity fixture. | T, D and C change the working distance. Use 4 on a service point. Compare the continuity setup with supply voltage. |
| Service detail | Three contacts and the witness stripe identify J1. Thirteen P1 lands carry the surface film. C1 sits behind its keeper. The soldered and clip-in L1 links have distinct housings and retainers. | Compare the inspection lens, live board, Field notes and rework station. |
| Commission PC | Five removable modules share one case. The cooler obstructs the processor. Assembly position, probe position and tray occupancy are distinct. | Custom PCs → Service. Lift the cooler to attach the probe, then fit it again to test. |
| Pine & Third | A small computer store with street glazing, a delivery hatch, display stock, biscuit jar, repair counter and space for a cart and cobot. | Look across the store during a delivery. Try the jar and visit Bean. |
| Tramworks | An old depot with overhead services, glass lab, production rows, stairs and a gallery. A carrier follows the actual shipment through the active stations. | Watch a shipment change stages. Visit the loft and examine the print after a school observation. |
| Specialist lab | Thirteen instruments carry their own controls and output mechanisms. Reels, filters, vanes, scales, shadows, projectors and moving points report what happens at the selected setting. | Move the real control through its three settings. Remove each keeper, lift the cover and inspect the installed modules. |

## [Technical Artist] Source and checks

The project runs on Godot 4.7.2 stable using GL Compatibility. The meter split in `production/dm220.py` preserves all 14,796 triangles and the original meter file. `bench/furniture.gd` aligns the independent selector with the detents in `production/table/instruments.py`. The service surfaces and their turntables share contact coordinates. The part tray keeps mounted meshes attached to the correct housing. A lost pointer cancels unfinished moves.

The new component plates use the game's geometry, exported by `production/service_plates.gd` and rendered in Blender 5.2 Cycles by `production/service_plates.py`. A normal import uses the supplied images. The offline Field Manual has 64 plates and 13 specialist portraits. The art under `assets/observatory/` comes from `production/darkroom4.py`. The registration shader moves one exposure while the reference stays fixed. The six prints are fictional night skies.

The two purchased workshops are authored in `locations/`. The walking areas measure about 9.27 × 8.24 m and 22.27 × 14.72 m. The glass gallery is 3.216 m above the larger floor. Streets and exterior architecture are scenery. Both interiors, including the upper floor, are walkable. The address changes which equipment is available. The customer queue, carried job rules, shelf and company books are shared.

### Repeating the review from the source package

After the initial editor import, use the private fixture helper described in README.md. In PowerShell set $gd to the Godot 4.7.2 console executable. Run the following commands individually from the project folder. Captures go into the project's build directory. They do not overwrite a player's campaign.

```powershell
& production/fixture.ps1 -Engine $gd -Test finish4 -Options '--revision=Review' -Window 1600x900
& production/fixture.ps1 -Engine $gd -Test finish_parts4 -Options '--revision=Review' -Window 1600x900
& production/fixture.ps1 -Engine $gd -Test finish_live4 -Options '--revision=Review','--sweep' -Window 1600x900
& production/fixture.ps1 -Engine $gd -Test desk_fittings4 -Window 1280x720 -Capture
& production/fixture.ps1 -Engine $gd -Test indicators4 -Window 1280x720 -Capture
& production/fixture.ps1 -Engine $gd -Test lab4_contacts -Window 1280x720 -Capture
& production/fixture.ps1 -Engine $gd -Test locations_walk -Options '--deep'
```

**Verified during production.** The review included closed, opened, oblique, magnified and flipped views, both tray states, physical probe positions, rendered responses and matches between the teaching plates and the interactive targets. Checks included keyboard alternatives, focus loss, drag cancellation, low light, the two room layouts, delivery routes and carrier clearances. Sampled camera positions cannot certify every possible angle or arrangement of loose props.

**Release evidence.** The handoff beside the executable identifies the packaged revision, test evidence and limits. The separate gallery contains selected playthrough frames. The design notes and asset notices describe sources and the distinction between fiction and real equipment. Final human review should consider readability on the player's display, grading difficulty and the rhythm of repeated repairs.
