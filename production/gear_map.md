# Interior model contract

The three GLBs use the workbench axes of `production/gear.py`. All measurements are in centimetres. Positive Y faces the technician when viewed from above. Each named mesh is at identity relative to the device root and carries its vertices in that device's coordinates. Translate a removed assembly by the same offset on each of its named pieces. Spin an installed rotor around Y at the point listed for that device.

Use the existing exterior `Base` and `Lid` nodes. The new `Inside` mesh holds the fixed interior on all three devices. Reveal the other meshes according to repair state. All anchors below are device-local and precede the bench pose.

## ARC S2 console

`res://assets/device/console_inside.glb` follows the grille and port layout of `console.glb` and the approved R04 console study.

| Mesh | Point (X, Y, Z) | Purpose |
| --- | --- | --- |
| Inside | (0, 0, 0) | Motherboard, sockets, copper pipes, cooler, storage and exhaust path |
| Fan | (-6.206, 4.76, -0.271) | Lift with Rotor and LooseLead. Radius 6.31. Vertical envelope 2.95 to 5.22 |
| Rotor | (-6.206, 4.76, -0.271) | Rotating impeller and hub |
| Lead | (1.45, 3.20, 7.12) | Plugged fan cable |
| LooseLead | (-0.35, 3.55, 6.43) | Unplugged fan cable |
| Lint | (-1.79, 2.66, 1.74) | Cleanable dust patch under the fan, approximately 3.0 by 5.8 in XZ |

Show only one cable pose. Start with Lead visible. Unplug, lift the fan, clean the exposed lint, refit and reconnect.

## Grove C1 desktop

`res://assets/device/pc_inside.glb` follows the left service panel of `pc.glb` and the approved R05 PC study.

| Mesh | Point (X, Y, Z) | Purpose |
| --- | --- | --- |
| Inside | (0, 0, 0) | Backplane, mainboard, CPU, RAM, graphics assembly, power and cables |
| Cooler | (-2.8, 13.42, -5.24) | CPU cooler with fan frame and heat pipes. Width 10.5 |
| Rotor | (-2.8, 13.42, -5.24) | Rotating fan and hub |
| Lead | (4.64, 3.87, 1.49) | Plugged fan cable |
| LooseLead | (3.11, 4.36, 1.63) | Unplugged fan cable |
| Screw0 | (-7.03, 13.49, -9.47) | Upper left |
| Screw1 | (1.43, 13.49, -9.47) | Upper right |
| Screw2 | (-7.03, 13.49, -1.01) | Lower left |
| Screw3 | (1.43, 13.49, -1.01) | Lower right |
| OldPaste | (-2.8, 4.82, -5.24) | Dried compound on the 4.26 by 4.26 processor lid |
| FreshPaste | (-2.8, 4.82, -5.24) | New compound, 0.17 high |

Show one cable pose and at most one paste mesh. Start with Lead and OldPaste. Unclip the cable, release all four screws, lift Cooler with Rotor and LooseLead, wipe the lid, apply compound, refit the cooler, secure the screws and reconnect.

Raise each captive screw by 0.26 when loose. The cooler feet sit at Y 4.065. When parked, align their lowest point with the tray surface. This leaves the loose lead and the screw ends just clear of the tray. An overhead pitch above 79 degrees keeps the fan connector visible past the graphics card in a zero-yaw view.

## Lumen T22 portable TV

`res://assets/device/tv_inside.glb` fits the rear opening of `tv.glb` and the approved R06 TV study. Closed parts stay below Y 2.38. Open latches can reach Y 2.68.

| Mesh | Point (X, Y, Z) | Purpose |
| --- | --- | --- |
| Inside | (0, 0, 0) | Pressed chassis, mainboard, stereo units, panel driver board and ZIF receptacles |
| Latch0 or Open0 | (11.06, 2.245, -3.46) | Upper socket bar, 4.94 by 0.70 in XZ |
| Latch1 or Open1 | (0.29, 2.245, 11.438) | Lower socket bar, 4.94 by 0.70 in XZ |
| Damaged or Ribbon | (5.42, 2.232, 5.34) | Bad or replacement flex, 3.52 wide, blue stiffeners |
| Tape | (5.42, 2.232, 5.34) | Amber securing strip, 1.56 by 3.69 in XZ |

Start with Tape, Damaged, Latch0 and Latch1. Remove Tape first. Swap each latch to its Open mesh, lift Damaged, fit Ribbon, relock the two bars and reapply Tape. During the overlap, give Tape priority over the flex in the picking logic.

These are fictional game mechanisms. Image studies provide visual direction. The three authored exteriors determine the actual port, enclosure and retaining screw locations.

## Production and validation

The interiors are deterministic local builds. Run the commands below from the project root using the same Windows Python environment as `production/gear.py`. The generator uses NumPy, Pillow, SciPy, Shapely 2, mapbox-earcut, the Windows Consolas bold font and embreex for ambient occlusion. Pass `--ao-dir` a local directory containing embreex if it is installed separately.

```powershell
python -B production/inside_gear.py console pc tv
python -B production/inside_gear.py --check
```

The first command rebuilds the selected devices and checks each export. Pass `--output` to build in a separate folder. The second command verifies the files already on disk without rendering or rebuilding. Checks cover the mesh names and transforms, triangle indices, normal lengths, numeric data, case clearances, parked cooler position, rotation axes, screw centres and TV latch positions.

