# TechSim

**Garage 01 · Two tickets at a physical bench**

A first playable for Windows PC, built in Godot 4.7.2. Maya and Eli both have wireless controllers that stopped working after a fall. Diagnose them, keep the parts separate and pay for a better driver. A complete shift ends after both owners collect their controllers.

[Milestone report and screenshots](docs/M01.md) · [Continuity and hardware notes](docs/continuity.md)

## Play

Run TechSim.exe or open project.godot in Godot and press F5. Start **Tech** for manual handling and a timed day, or **Cozy** for click controls and an untimed day. Sleeping advances the deadline in both modes.

1. Walk forward to the right-hand drop-off. Use **E** once per customer and issue two numbered tickets. Walk right along the wall to the shelf, store the batch, then select Maya.
2. Carry the controller to the green workbench. Press **Z** and click the round power button. Inspect the rear with **X**. Get the driver out of the drawer. In Tech, drag each screw upward twice. In Cozy, click twice.
3. Use the nylon pick on the case. Inspect the open board with **C**. Use tweezers on the plug body. Tech requires a drag to the socket. Secure the wires at the guide with the pick.
4. Press **T**, then **Space**. Click the shell in the left tray. Use the driver to reinstall four screws. In Tech, select each parked screw and click the matching hole twice. With the powered driver, one action is enough.
5. Use **Z**, empty your hand and test power again. In Tech drag each stick to its four extremes, click all four arms of the D-pad and each face key. Check the status light. **J** shows the service record. For rework use **X**, then **U**. Reopening clears the test.
6. Back out with **Esc**. Shelve the tested unit to notify the owner. Spend 10–30 seconds in active play while they return. Menus pause time. Fetch the matching ticket and settle at the left-hand pickup.
7. Buy the powered driver at the yellow phone. Rush costs $30. Standard costs $25 and arrives after sleeping on the couch. An unfinished overnight order costs five reputation. Compare the driver on the second job.

## Controls

| Action | Input |
| --- | --- |
| Walk, look, use | WASD, mouse, E |
| Bench overview, front, back, flip | T, Z, X, F |
| Orbit, move, zoom, reset | Drag, Shift-drag, wheel, R |
| Drawers, change drawer, arrange | D, Q, A |
| Driver, pick, tweezers | Click the tool or press 1, 2, 3 |
| Empty hand, cancel drag | Space or right-click, Esc during drag |
| Microscope, job sheet, reopen | C, J, U on the rear |
| Back one level, pause in garage, toggle sound | Esc, Esc, M |

In arrangement view drag a tool or bit insert into an empty recess. The top row is the mat. The lower rows are the two drawers. Selecting another tool returns the first to its reserved recess. Job trays travel separately.

The automatic save lives at `%APPDATA%\Godot\app_userdata\TechSim\shift_v1.save`. Resume starts in the garage with the saved order in hand. Starting over requires confirmation. This is a fictional repair simulation. Its procedure is specific to the in-game controller.

## Development

Use Godot 4.7.2 stable with GL Compatibility and matching Windows x86-64 export templates. Run from the repository root with the Godot executable on PATH as `godot`. The input tests use a separate test save. Run them serially.

```powershell
godot --headless --import
godot --headless -s shop/test_shop.gd
godot --headless -s shop/test_transition.gd
godot --headless -s bench/bench_test.gd
godot --headless --fixed-fps 60 -s garage/traverse.gd
godot --headless -s tests/isolation.gd -- --fixture
godot --headless -s tests/shift.gd -- --fixture
godot --headless -s tests/shift.gd -- --fixture --tech
New-Item -ItemType Directory -Force build
Set-Content build/.gdignore -Value ''
godot -s tests/shift.gd -- --fixture --tech --capture
godot --headless --export-release "Windows Desktop" build/TechSim.exe
```

The project uses original procedural geometry, system fonts and five cuts from the handoff's synthesized Felt & wood study. Godot is provided under the [MIT license](https://godotengine.org/license/). Keep the engine and component notices with exported builds.
