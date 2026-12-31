> Historical milestone. Use the [current workstation handoff](../HANDOFF.md) for Build 4 and later.

﻿# TechSim • playtest checkpoint • 28 December 2026

## Play this build

Open `%USERPROFILE%\Downloads\TechSim-M02\TechSim.exe` on Windows x64. The packaged game runs locally without Godot installed. Start Cozy to learn the bench or choose Tech for manual handling. If you see Resume, the game found a previous shift. Confirming a new game replaces M02 progress. Read `How to play.txt` for the first repair and controls.

The playable loop covers Maya and Eli's controllers, Jo's console, Sam's desktop, Nina's TV, the two service lines, five shelf bays, physical tool drawers, optics, parts, consumables, the powered driver, scoring, rework, return and repeat rounds. It includes the approved Mechanical B transaction sounds and all three lo-fi tracks. The intentionally missing $8 T22 flex is at the yellow phone. The repair steps are fictional game interactions.

The local Windows build is unsigned. Keep `Godot notices.txt` and `Asset notices.txt` with it. No upload, push or public distribution was made.

## Which copy to use

- `TechSim-M02-Windows.zip` contains the same executable, player guide and notices. Extract before launching.
- `TechSim-M02-Playtest-source.zip` is the corresponding playable source with local assets, tests and export preset. The older `TechSim-M02-source.zip` predates the approved sound change. The video also predates it.
- `M02-checksums.txt` records the three SHA-256 hashes. The EXE is 345,800,752 bytes, SHA-256 `54e811255f5e00f3a991ea91f90599e2b823a703cbbe5f2f3b739296dd6e3c99`.
- The isolated export source and logs are in `%USERPROFILE%\source\TechSim-Handoff\Playtest-M02-1228\source` and `checks`. Use this project or the playtest source ZIP to reproduce the game. The complete pre-expansion snapshot remains in `build\playtest\before.zip` in the repository.
- The development tree is `%USERPROFILE%\source\repos\TechSIm`, branch `milestone/02-garage-production`. HEAD `24e1003` is older than M02. The working tree includes the partial expansion and many untracked assets. Preserve it. Do not clean, reset or overwrite it with the snapshot. The root README and original continuity notes in that tree still describe M01.
- M02 saves to `%APPDATA%\Godot\app_userdata\TechSim\shift_v2.save`. It imports an older `shift_v1.save` when needed. M01 and the older save were left intact. The development branch targets `shift_v3.save`. Use the fixture flag for automated app runs and separate test data for migration.

## What was checked

Godot 4.7.2 stable, GL Compatibility, Windows x64, Intel Iris Xe. The export was made from the complete five-customer checkpoint before in-progress work began. Runtime scripts and assets matched the checkpoint. The staging export preset excludes tests, production scripts, docs and retired transaction recordings.

- Fresh import and Windows export completed. The export log contains all 161 approved action clips. The packaged EXE reached the start screen on the Intel GPU, then exited with code 0 after 75 frames. Dummy audio was used for this launch. The player's legacy save hash was unchanged.
- The matching source passed the audio fixture, a full Cozy shift with 104 checkpoints and a full Tech shift with 109. These headless fixtures drive the repair and menu controls, accelerate travel and waiting, and verify arrival, payment, carryover and exactly one confirmation per purchase. They are separate from the executable smoke test. Earlier rendered Tech evidence is in `build\v2\fx-rendered.log`. The approved in-engine audio audition is `Counter-Mix.wav`.
- Human comfort, target legibility, sound fatigue, timing on other PCs and real hardware accuracy remain open. No independent release sign-off is claimed.

## First human playtest

1. In Cozy, take both controller jobs. Move a tool between drawers, switch jobs mid-repair and resume. Confirm every screw and loose module belongs to the right device. Note the first unclear instruction.
2. Reconnect and route the lead, check the inputs, preview the Shop Slip, notify at the shelf and match the first claim. A perfect first repair pays $43.75 from a $35 fee. Try the powered driver on the second controller and compare the number of turns.
3. Try Tech drag gestures, wrong-tool feedback, reopening, the console, PC and TV. Check that the purchase sound is comfortable over the music. Test reduced motion, mute and a smaller window.
4. For a defect, record mode, ticket, last view, tool, exact action, expected and actual outcome, and any screenshot. Retain the save before retrying a problem with money or parts.

## Next development session

The creator asked to pause before the expansion was integrated. Resume from the development tree when requested. Read `%USERPROFILE%\source\TechSim-Handoff\TechSim-Godot-v0.1\Game-Bible\INDEX.json`, chapters 02–08 and 10–11, and the later audio approval. All 86 bible files matched the index at this audit. The bible distinguishes approved goals from proposed inventory and balancing choices. Use no paid generations without fresh approval. No more feature work is needed to run the packaged playtest.

1. **Restore a coherent development build first.** Keep the M02 executable separate. Two draft GDScript inference errors in `bench/bench.gd` and `lab/tower.gd` were corrected after the pause. The draft bench rerun passed 258 assertions. The draft tower assembled headlessly. Those isolated results do not prove the full development build. Run the fixture suites serially on this 8 GB machine. Avoid overlapping editor imports and rendered tests.
2. **Finish wiring the physical bench and accessibility.** Organizer and divider work, drawer travel, previews and reset are under `bench/`. An earlier drawer test logged 3,076 checks. Test the subsequent lesson overlay, reduced movement, assist, selected screw, focus recovery and click targets. Connect bindings, coach, assist, upgrades, optics, life and wear in `main.gd` before bench.start. Make UI prompts honor remaps, keep Esc available and allow text entry. Verify all eight Chapter 10 scenarios.
3. **Complete the business loop before enabling it for players.** Draft `shop/accounts.gd`, `equipment.gd`, `pricing.gd`, `cell.gd` and the v3 shop ledger exist. The older ledger, transitions and device regressions passed 291, 126 and 3,282 checks. New negotiation, suppliers, wear, weekly close and bankruptcy screens are unwired. The proposed $65 rent plus $15 utilities and equipment prices need balance tests. Protect the user from reaching day seven without a bill preview or a restart path. Test exact payment, one cent short, fresh reset, legacy import, ordered items, cash reconciliation and long-run archives.
4. **Link design, service and world.** `lab/products.gd`, parts and market passed 4,798 isolated checks. `lab/studio.gd` is a placeholder. Implement the design and dispatch UI, validate all three unlock conditions, and test on the actual product model. `service/mail.gd` is a placeholder. Advanced devices, ESD and solder joint wear are unfinished. Exercise cell stop, stock recovery, replay and manual return before exposing automation.
5. **Finish the room changes separately.** Lounge work, placement rules, a dog animation and room captures exist under `garage/` and `build/playtest/world`. The draft room suite reported 65 checks. Furniture menus, playable arcade, expansion route, station map, carry poses and shipping/rover integration are unfinished. The draft garage can return an arcade station ID that main does not yet handle. Resolve that before a full development run. Preserve the existing art, three music tracks, independent buses and approved transaction mix.
6. **Requalify before replacing this build.** Add the new screens and mechanisms to tests, check for SCRIPT ERROR and FAIL as well as exit codes, run a rendered shift, obtain a human playtest, then make a separate candidate. Keep engine and asset notices. No publishing or spending was authorized.

