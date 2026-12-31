# Customers and handoffs

Five skinned visitors use the approved Runway GLBs. Each character has 33 joints, including a forearm twist, two finger hinges per hand, separate thumbs, lids and smile corners. Animation lives in `garage/people`. The skin files contain the rest skeleton and weights. Dropping a GLB into an empty scene will show a T-pose.

## Asset build

Run the following from the project root with NumPy, SciPy, Pillow and mapbox-earcut installed.

```sh
python production/people/skin.py PATH_TO_ORIGINAL_GLBS --out PATH_TO_SCRATCH_FOLDER
```

The source folder contains `maya.glb`, `eli.glb`, `jo.glb`, `sam.glb` and `nina.glb`. Use `--only eli` to iterate on one fitting. Review the results before replacing the corresponding GLB in `assets/people`. Never use that directory for the source. The skinning step expects the original mesh, axis order and scale. Godot extracts texture sidecars during import.

Measurements in the fitting table use millimetres and mirror about X. Runtime coordinates are metres with +Y up and +Z facing the technician. The positive X arm is the customer's left. Bind rotations are identity. Four weights per vertex drive the original geometry. UV islands are welded only while smoothing weights. The hands use shared knuckle and fingertip motion for each group of four fingers.

## Runtime

- `garage/visitors.gd` projects Shop snapshots into the two counter lanes. It never owns payment, order or inventory. Advance its clock in the same frames and by the same amount as the shop clock.
- `customer.gd` keeps the skin, prop, shadows and ticket together for one visit. `stride.gd` plants alternating feet and computes a path through the driveway. `pose.gd` solves knees and elbows, then composes gaze, breath, shoulders and fingers.
- `grasp.gd` stores individual grips measured on the finished models. Refit the contact points after changing handle geometry, device dimensions or the wrist and knuckle joints. `handoff.gd` expects the origin at the bottom center, front toward +Z, controls up for the gamepad.
- The drop mat contact is `(1.046, 1.0655, .78)` in visitor space. On `exchange_completed`, staging takes over at that same pose. On collection, staging calls `begin_return` with the world transform of the technician's held model before removing it. The visitor brings it back to real scale, slides it across the mat and lifts it. In a batch without a held model, the incoming device starts at the technician's edge of the mat.

## Review

Import with Godot 4.7.2, then use these commands from the project root. The test uses the real skins, synthetic shop snapshots and fixed time increments. It checks wrist angles, both transfer directions, simultaneous arrivals, passing on the sidewalk, rapid handoffs, a paused clock, closing and a change of day. Its ankle residual measures the joint relative to the planned footprint. It does not measure every deformed vertex of the shoe.

```sh
godot --headless --path . --script production/people/line_test.gd
godot --fixed-fps 24 --path . --script production/people/review.gd -- ABSOLUTE_EMPTY_DIRECTORY --proof
```

The second command needs a display and an existing capture directory. Omit `--proof` to write sequential JPEGs at 24 fps and a `frames.txt` transfer log. The footage uses the garage scene with scripted camera moves and queue updates. Cuts skip waiting time between customers. It excludes repair gameplay, UI and audio. No save state is accessed.
