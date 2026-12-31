> Historical milestone. Use the [current workstation handoff](../HANDOFF.md) for Build 4 and later.

﻿> Superseded by [M02 playtest and next steps](M02-PLAYTEST.md). The Windows build is complete. The following notes are historical.

# TechSim M02 handoff • 28 December 2026

## Audio update, 28 December 2026

This update supersedes Priority 1 and the earlier request to start with purchases. The player chose B, mechanical clicks and coin rattle, after the local A/B preview. The active working tree now has 161 distinct action WAVs and the original music and source assets. All work was solo and local. No paid requests, commits, publishing or export. The prior source ZIP and reel predate this update. Keep local changes.

Listen to Counter-Mix.wav beside the Downloads handoff. It is a Godot master recording with the normal music and ambience. See docs/M02-audio.md for cue order, source, rebuild and tests. The first four actions are supply, rush driver, ticket and payout. The preview peaked at -11.1 dBFS with silence under master mute.

In build/v2, audio-final.log checks actual checkout clicks, cancellation, rejection and channel mute. fx-cozy.log and fx-tech.log are headless shift runs. fx-rendered.log is the subsequent full rendered Tech pass with dummy audio output, 109 checkpoints and all five names verified at both counters. It did not replace old screenshots. bench-sound.log passed 258 assertions. The current rest.py still places the arcade on the sofa, so no side table collision was added. Remaining non-audio tasks below are still open.

## Original handoff


## Next chat

Continue TechSim on this Windows PC. Work directly in %USERPROFILE%\source\repos\TechSIm on milestone/02-garage-production. Read this note first. Keep the existing local changes and untracked assets. Start with the purchase sounds. Work solo and locally to conserve credits, with no paid generation, agents or publishing unless I request it. Give me a short listening preview before a large audio pass.

## Current state

The playable M02 is in the working tree. The previous commit 24e1003 and the old README describe M01. M02 changes have not been committed or pushed. Do not reset, clean, or replace the working tree with a fresh clone. The GitHub reference is https://github.com/KingMM5546/TechSIm. The latest M02 Windows executable has NOT been exported. Run project.godot in Godot 4.7.2 stable or use the commands below. Keep Downloads\TechSim-M01 and the original shift_v1.save intact. The game imports a legacy save on first use and writes shift_v2.save separately. Tests use --fixture.

The user likes the current in-game assets and music, wants cozy lo-fi hip hop, high repair realism, props/boards/components over additional NPCs, actual in-hand models, polished animations, console/PC/TV variety, consumables and shop clarity. The newest feedback is “The sound to purchase things is absolutely horrible” and “Everything must have its own unique and very satisfying sounds.” The user wants to conserve credits. All previously authorized Runway budgets have been used (400 visual and 48 audio credits). Do not rerun paid generation. ImageGen first and user approval before any future Runway asset production. All prior art, music and sounds are available locally.

## Priority 1 • sound

I listened to the samples and traced the issue. No replacement has been made yet. The current purchase interaction stacks a generic UI thud with the ticket printer squeal for supplies, or a second select for the driver. The paid cue is a harsh noise burst. Replace all three and remove generic double triggers. Avoid putting these harsh sounds into user previews. Use a short, warm, low-volume tactile confirmation with a soft tail. Make purchasing supplies, buying a driver, accepting a ticket and receiving money unmistakably distinct. Check actions in the actual music mix as well as alone. Give each station, tool, consumable, part/fastener, test, menu action and success/failure its own appropriate sound, with subtle variations where actions repeat. Preserve the lo-fi mix, independent mute and master limiter.

- ui/interface.gd action emits select_sound for every button before its callback. main.gd connects it and commit() also plays a cue. ui/workshop.gd purchase() currently calls commit with ticket. main.gd buy() uses the default select and pay() uses paid. Design one authoritative sound per completed interaction. Failed and cancelled purchases must never sound successful.
- audio/cues.gd controls buses, level memory, playback and track transitions. bench/bench.gd effect() currently maps several distinct actions to the same cue. ui/input_tester.gd and ui/diagnostics.gd also emit sound. production/foley.py edits local original performances. Reuse existing sources. Existing processed stems are in assets/audio, original Felt sounds in audio. Production sources below include 12 Runway effects, 3 tracks and 6 additional recordings. The reel uses the older effects too.
- Verify sound dispatch counts, clipping and timing. Listen to a short real Godot mix. The earlier QA was mainly state, input and render verification.

## What is built

Five animated neighbors with claim slips, walking, handoffs and matching carried 3D devices. Larger detailed garage, street, clock, five physical bays, workbench, microscope, light and probes. Two ARC R1 controller jobs, ARC S2 console fan and lint, Grove C1 PC cooler/thermal paste and Lumen T22 TV flex and latches. Real 3D tools at the pointer. Power isolation and functional tests. Tab shift map, J job sheet, B supply caddy, phone inventory and powered driver. Starter stock lacks the $8 T22 flex. Validated consumption, cash reservation, receipts, carry-over and repeat rounds. Three lo-fi mixes with ambience, effects and separate levels. These are fictional game procedures.

WASD walk, mouse look, E interact, Tab board, Esc back. Bench Z/X front/service, T table, C scope, D/Q drawers, A arrange, 1 driver, 2 pick, 3 tweezers, 4 probes, B supplies, J ticket, H guide, Space empty hand, R reset, L lamp, U reopen. Tech requires upward drag for loosening, selected screw homes, connector drags and swab strokes. Cozy uses clicks.

## Remaining work

1. Finish the audio above. Preserve all approved models. The carried props show in first person and NPCs grip them. The extra first-person gloved hands were only planned. No carry.gd is integrated. The bible calls for no hands obscuring the precision bench cursor. Check garage/device_staging.gd, garage/people and production/people.
2. The V3 garage GLB is installed (SHA256 starts 84EBC33D). The V05 caption asks for the lounge arcade on a side table to keep a couch seat free. The last work on this was interrupted. Inspect production/environment/rest.py and Room-Review/08-rest.png. Only if the table is placed at (4.77,3.061) add _solid(4.77,3.061,.66,.65,1.16) after the sofa in garage/garage.gd. Recheck traversal.
3. Rerun the full rendered shift with the latest physical counter waiting change, audio and save compaction. Verify the five named people are at each counter when their panel opens. In the older renders a later order could open before the correct person stepped forward. The current Cozy headless run passed with the fix. Review body/HUD alignment, actual hand poses, the two tool drawers, and both difficulty modes. Run tests serially on this 8 GB Intel Iris Xe laptop. Read logs for SCRIPT ERROR and FAIL as well as exit codes. tests/cleanup.gd -- --fixture --app tests sound shutdown. The diagnostic --no-sky deliberately removes a newly created environment before first render and produced GL texture warnings. The ordinary full-game renderer finished cleanly.
4. Update README and docs/continuity.md for M02, exclude tests from export, include Godot and asset notices. Export to Downloads\TechSim-M02\TechSim.exe, smoke test the export and confirm the save path is safe. No publishing or pushing. Check generated sidecars and untracked files before a local checkpoint.

## Evidence and locations

- %USERPROFILE%\Downloads\TechSim-M02\TechSim-Handoffs.mp4 is a verified 28-second staged in-engine reel with the lo-fi mix, time cuts and no repair UI. It predates the final sidewalk correction.
- %USERPROFILE%\Downloads\TechSim-Runway\TechSim.html is an offline gallery. All 17 models passed QA, with original audio, three lo-fi comparisons and studies.
- Repo build\v2 contains actual play captures and logs. Try title.png, board.png, device.png, console_interior.png, pc_interior.png, tv_interior.png, tv_pass.png, store.png, paid.png. rendered.log recorded a full Tech pass and 112 screen checkpoints before the last minor fixes. fullcozy.log records the newer Cozy pass. Earlier suites passed 291 ledger, 126 transitions, 116 controller, 3,282 service checks and 319 rendered hardware checks. The 415-round save-size bug was fixed. A 500-round test passed 137,631 checks with a stable 32,412-byte save. Evidence in TechSim-Handoff\audit\logs\retest1_long.log.
- %USERPROFILE%\source\TechSim-Handoff is the private staging area. Its TechSim-Godot-v0.1\Game-Bible contains the chapters, reference pictures, inventory and approved direction. All 28 reference PNGs were reviewed. The original archive is Downloads\TechSim-Godot-Handoff-v0.1.zip. Staging ArtReview\assets contains ImageGen studies. Staging production contains raw audio, 3D sources, material data, and venv\Scripts\python.exe. Keep this folder. Repo production contains the builders and notes. Do not rebake everything merely to launch.

## PowerShell

~~~powershell
Set-Location (Join-Path $HOME 'source\repos\TechSim')
$godot='C:\Program Files\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --import
& $godot --headless -s shop/test_devices.gd
& $godot --headless --fixed-fps 30 -s tests/workshop.gd -- --fixture --fast --tech
& $godot --headless --fixed-fps 30 -s tests/workshop.gd -- --fixture --fast
# Optional rendered check. Ensure build/v2 exists first.
& $godot --disable-vsync --resolution 1280x720 --fixed-fps 30 -s tests/workshop.gd -- --fixture --capture --tech
# After testing
& $godot --headless --export-release 'Windows Desktop' "$HOME\Downloads\TechSim-M02\TechSim.exe"
~~~

Work was paused for this handoff. No new paid requests are pending.

