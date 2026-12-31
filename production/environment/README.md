# Street garage

The V01 intake view sets the scale and material palette for the oak service counter and the separate drop-off and pickup pads. V02 guides the raised sectional door, daylight and residential street. The lounge follows V05, including the rust corduroy sofa, resting dog, empty paw-print cup, espresso area and the display cabinet. The scene reuses the workbench instruments, supply phone, plants, microscope, sleeping dog and customer devices used in gameplay.

## Scene layout

The garage floor is 11 × 9 m. Positive Y points up. The service opening faces negative X. The shelf, workbench and supply desk line the negative Z wall. The couch faces the middle of the room from the positive X wall. The display case and stereo sit along the positive Z wall. The neighborhood beyond the roadway is a distant picture plane. The walkable garage, counter, driveway, trees, hedges and flower borders are built in 3D. Visitors use both lanes and the sidewalk, while the technician stays inside the garage.

- `garage/garage.gd` owns collision, the first-person camera, reach and bearing, the analog clock and five ticket indicators. Its `set_motion(false)` switch stops dog breathing, wrist sway, foliage motion, dust and steam. Customer actions and the clock still communicate gameplay state.
- `garage/finishes.gd` applies the baked surface colors, reflection environment, directional sunlight and local lights. The single shadow projection spans the fixed room and forecourt. Static furniture beyond the opening’s projected bounds receives light without adding shadow geometry.
- `garage/device_staging.gd` displays the ticket state supplied by the shop. Customer handoff, trolley and shelf use full-size models in metres. First-person models use a shorter projection inside the player capsule to avoid clipping. The pickup animation starts from the same world transform before returning to life size.
- `garage/visitors.gd` and `garage/people/` manage skinned visitors, routes and handoffs. The actor implementation is documented in [the character notes](../people/README.md).
- `assets/table/` uses centimetres. The garage scales those instruments to the worktop footprint. When changing a cable endpoint, keep the local offsets in `workwall.py` and `garage.gd` together. See [the bench notes](../table/README.md).

## Offline sources

Keep both GLBs, `atelier.hdr`, the `surface/` folder and their import settings together under `assets/environment/`. The game runs from these files. A rebake requires the offline art sources and Python tooling.

The build reads these CC0 ambientCG 1K JPG sets from the local scan directory, each in a subdirectory named for the set. The source list is maintained in [materials.py](../materials.py).

| Surface | Scan IDs |
| --- | --- |
| Oak and planks | Wood049, Wood066, WoodFloor040 |
| Floors, masonry and walls | Concrete030, Concrete034, Bricks059, Plaster001 |
| Upholstery, hardware and counter pads | Fabric036, Metal032, Rubber004, Leather001 |
| Exterior | Grass001, Ground037, Road007 |

The reflection panorama is Poly Haven’s CC0 `studio_small_08_1k.hdr`. Place it in the scan directory. The four approved ImageGen sources belong under `ArtReview/assets/` alongside that directory. Their original PNG bytes are preserved in the indicated albedo maps.

| Approved source | Game map |
| --- | --- |
| E01-neighborhood.png | distant_neighborhood_base.png |
| E02-rug.png | burgundy_kilim_base.png |
| E03-oak.png | bark_base.png |
| E04-oak-twigs.png | oak_twigs_base.png |

Signage, the dial, repair diagrams, placards, mountain print and textiles are authored in the build scripts. The print layouts use locally installed `ROCKB`, `GILB____` and `consolab` Windows fonts. The game contains the finished artwork.

## Rebuild and verify

Use Windows Python with NumPy, Pillow, mapbox-earcut and embreex. The local embreex module may also live in the scan directory under `ao/`. Run from the repository root. Replace the two paths below with the existing scan directory and a scratch output location.

```powershell
$env:TECHSIM_SCANS = "D:/Art/production"
$check = "D:/Art/garage-rebuild"
python -B production/environment/build.py --out $check --rays 72
python -B production/environment/verify.py --out $check --compare assets/environment
```

The optional `--only garage` and `--only street` flags allow a single model to be updated. The full production bake uses 72 fixed directions for ambient occlusion with a 1.18 m range. The verifier checks the glTF chunks, bounds on triangle indices, normals, texture links, named geometry, image integrity and optional file equality against a second build.

## Runtime checks

After importing the game with Godot 4.7.2, run these commands from the repository root. All three checks create isolated scenes and leave saves untouched.

```powershell
godot --headless --path . --script garage/traverse.gd
godot --headless --path . --script garage/layout_test.gd
godot --headless --path . --script garage/exchange_test.gd
```

The first walks eight routes and checks approach, directional prompts and counter collision. The second projects the actual prop vertices into tray, shelf and camera space and checks the motion preference. The third runs all five drop-offs and returns, checks the clock and measures continuity at transfer. It also exercises a batch action during a handoff.

To save a set of fifteen scripted room and equipment views, provide a display and an empty output directory. The shots contain staged ticket states without the gameplay HUD, repair scene or audio.

```powershell
godot --path . --resolution 1280x720 --fixed-fps 30 --script production/environment/review.gd -- "D:/Art/garage-views"
```
