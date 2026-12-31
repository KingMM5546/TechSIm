# Bench model kit

The approved V06 and V07 views establish the furniture, drawer inserts and warm material palette. V08 guides the ground tweezer tips. R07 adds the stock tray and the consumables. The original meshes and printed graphics are authored in this directory. Reference images are excluded from the game.

All dimensions are centimetres in the workbench scene. Positive Y points up, positive Z toward the technician. The mat top is Y 0, the wood top is Y −0.28 and all job tray contact planes are Y 0.58. A held tool's working point is its origin. Its grip runs along positive Z. The probe tips sit at X ±0.5. The drawer runners are represented only when open. Rear and upper views share the same storage layout.

## Building

Use Python 3.13 on Windows with NumPy, Pillow, mapbox-earcut, Shapely and embreex. The scripts use Windows system fonts for original printed labels. The first argument is the offline texture directory used by `production/materials.py`. The two required CC0 sets are [Wood066](https://ambientcg.com/view?id=Wood066) and [Concrete034](https://ambientcg.com/view?id=Concrete034) from ambientCG. Keep the original 1K JPG names under folders of those names. The local embreex installation can also live in the scan directory under `ao`.

Run these commands at the repository root.

```powershell
python -B production/table/build.py <scan-directory>
python -B production/table/verify.py
godot --headless --import -- --fixture
godot --headless -s bench/bench_test.gd -- --fixture
```

Optional group arguments after the scan directory are `lamp iron meter loupe solder tools mat casework drawer supplies`. The mat group also generates the wide surface. The supplies group also generates the held stock items. Mesh files refer to their shared PBR maps by relative URIs. Keep the entire `assets/table` directory together. Import metadata preserves the UIDs, enables mipmaps for all shared maps and prevents aggressive simplification of small metal parts.

The standalone table interaction check in `verify_table.gd` is intended for a disposable copy of the project. Copy the script to the root of that copy and run `godot --headless --fixed-fps 60 -s verify_table.gd -- --fixture`. It checks projected contacts, four tools in each of the twelve valid homes, probe ownership, lamp, LCD and wide-device clearance. The test is independent of the user's saves.

## Integration

`bench/furniture.gd` loads the static assets, owns visible tool homes, provides the optional clear mat for larger devices and places the live LCD and the adjustable task light. Code in the bench controller selects items and applies repair actions. Empty controller staging areas are printed registration marks. On the wide bench, staged items temporarily use the first clear drawer slots and the saved layout stays unchanged.

The worktop and instruments use original textures plus the two cited material scans. The optical microscope comes from the project's separately prepared scope mesh. The artwork describes a fictional game station, with apparent material wear and compact supplies scaled to the available bench footprint.

