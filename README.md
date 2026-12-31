# TechSim · Neighborhood Repairs

**[Download Build 4 for Windows x64](https://github.com/KingMM5546/TechSim/releases/download/v0.4.0/TechSim-Build-4-Windows.zip)** · [Release notes and checksums](https://github.com/KingMM5546/TechSim/releases/tag/v0.4.0) · [Continue development on a new PC](HANDOFF.md)

![TechSim After Hours title screen with the workshop lights on at dusk](docs/build4/after-hours.png)

A controller comes in with no power. Compare the pins, open the shell and find out which part of the circuit let your neighbor down. Get it working before pickup and put the money toward Sunday's bills.

**To play**, download the 1.1 GB Windows ZIP above, choose **Extract All**, then open `TechSim.exe` in the extracted folder. Keep `Field Manual` beside it. For a quick bench session choose **Play → Practice → Blind case**. To build from source, start with the [workstation guide](HANDOFF.md). The GitHub source ZIP contains the Godot project. The playable ZIP is attached to the release.

Build 4, After Hours, is an offline Windows x64 game made with Godot 4.7.2 stable and the GL Compatibility renderer. Play with a keyboard and mouse. Run **TechSim.exe** from the extracted playtest or open **project.godot** in the editor.

## Start on Pine Street

**Play** opens Cozy, Engineering and Practice. Start a shift to meet Bean, press the wall switch by the couch and take Maya's controller at drop-off. Operate the tester on the device, find the cause and slide the pick all the way around the rim. A perfect first return pays $43.75. Save $180 for Rosa each Sunday. Subsequent careful repairs can earn a bonus as soon as you store the job and notify its owner.

**F4** opens Career & travel. Return twelve paid repairs across six models, restore the garage, reach level four and pay the first Sunday bill to qualify for Pine & Third. Buy the store with $695 beyond the house reserve. The second shop is Tramworks. Run commercial repairs there and investigate flight hardware and extraterrestrial instruments by hand. A new shift varies the customers, paired devices, faults and local sponsorship.

**Practice** provides a separate, fully stocked bench. Choose a known repair or try a blind case on any of the 20 models. Practice leaves the campaign, money and 50 local achievements alone.

**Continue** resumes this computer's run. On a new installation with a verifiable Build 3 campaign, it offers a preview and asks before copying the previous run. Starting a replacement run needs confirmation. Use **Options** for narration, captions, controls, input assistance, the mixer and display settings.

![Checking the left stick on the live ARC R1 input map](docs/build4/input-map.png)

## Learn the controls

- **F1** shows the controls for your location. At the bench, watch the screw motion and the path around your actual device.
- **F3** repeats the current hint. First-encounter guidance, speech and player captions have independent settings.
- **G** opens Tests. **J** opens the ticket. **V** opens Parts when the housing is off. **I** lets you inspect components.
- **Tab** opens the planner from the garage. Check the shelf, pin a station, budget for Sunday and study an illustrated lesson.
- **F8** opens photo mode in the garage, from pause or at the mat. Hang a print by the keys.

Read [How to play](docs/How-to-play.txt) for the full loop, [the live test guide](bench/live/playtest.md) for the controls on each model, and [the repair catalogue](docs/Build-4-Issues.md) for 46 lessons, 160 neighborhood cases and 13 specialist instruments. The catalogue contains spoilers. The [design notes](docs/Build-4-Design.md) include interface and device references. The [art review](docs/Build-4-Art.md) covers the workbench and the two stores.

The included Field Manual is an interactive offline companion. Keep its Illustrations directory with the HTML. The [manual build notes](production/manual3/README.md) describe how to regenerate it from the simulator. Values and procedures are fictional game mechanics.

## Local files

Back up the entire folder at `%APPDATA%\Godot\app_userdata\TechSim - Build 4`. It contains the campaign in home.save, the previous good checkpoint in home.save.bak, achievements, preferences and the Photos directory. Earlier releases have separate folders.

## Reproduce a playtest

Open PowerShell in this folder. Set $gd to the Godot 4.7.2 console executable. The first import runs one asset at a time to limit memory use on the laptop. Let the editor finish the full scan before running a test. This [Godot import setting](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-editor-import-use-multiple-threads) applies to the editor. The packaged game already contains the converted assets.

The fixture helper waits for the engine lock, keeps the test profile inside this project's build directory and restores the original environment afterward. Run the commands one at a time. Look for the completion line and zero errors. No command here is needed to play.

~~~powershell
New-Item -ItemType Directory -Force build
if (!(Test-Path -LiteralPath build/.gdignore)) {New-Item -ItemType File build/.gdignore}
& $gd --headless --import
& production/fixture.ps1 -Engine $gd -Test menu4
& production/fixture.ps1 -Engine $gd -Test transfer4
& production/fixture.ps1 -Engine $gd -Test coach4
& production/fixture.ps1 -Engine $gd -Test seam4_rules
& production/fixture.ps1 -Engine $gd -Test seam4
& production/fixture.ps1 -Engine $gd -Test live4 -Options '--sweep'
& production/fixture.ps1 -Engine $gd -Test merit4_campaign
& production/fixture.ps1 -Engine $gd -Test roster4
& production/fixture.ps1 -Engine $gd -Test merit4_balance -Options '--company','--holdout'
& production/fixture.ps1 -Engine $gd -Test batch4
& production/fixture.ps1 -Engine $gd -Test counter4_matrix
& production/fixture.ps1 -Engine $gd -Test late_intake4 -Options '--tech'
& production/fixture.ps1 -Engine $gd -Test advance4
& production/fixture.ps1 -Engine $gd -Test debt4
& production/fixture.ps1 -Engine $gd -Test career4
& production/fixture.ps1 -Engine $gd -Test business4 -Options '--reference-only'
& production/fixture.ps1 -Engine $gd -Test shift4
& production/fixture.ps1 -Engine $gd -Test rework4
& production/fixture.ps1 -Engine $gd -Test trade4 -Options '--all-contracts','--guides'
& production/fixture.ps1 -Engine $gd -Test trade4 -Options '--rework','--guides'
& production/fixture.ps1 -Engine $gd -Test trade4 -Options '--stage=extra-clean','--guides'
& production/fixture.ps1 -Engine $gd -Test build3 -Options '--week'
& production/fixture.ps1 -Engine $gd -Test build3 -Options '--week','--tech'
& production/fixture.ps1 -Engine $gd -Test practice3 -Options '--models' -Window 1280x720 -Capture
& production/fixture.ps1 -Engine $gd -Test visual3 -Options '--all' -Window 1280x720 -Capture
& production/fixture.ps1 -Engine $gd -Test cards3
~~~

Install the matching Windows release template before exporting. Use the Windows Desktop preset. Place the Field Manual directory beside TechSim.exe for the in-game link. The Windows export excludes the fixtures and authoring files. The campaign fixtures compress travel and waits, then operate the game through the viewport. Matrix tests prepare cases directly. The long economy simulations also compress repeated service steps.

The advance4 test prepares two old-balance checkpoints for debt4. Run career4 before business4, shift4, rework4 or trade4 to generate the paid checkpoints. The rework4 test adds two corrected cases and a later cleaning assignment for the final two guided runs. The roster4 route follows a seeded Build 4 schedule. The older merit4_campaign fixture keeps a comparison against the earlier appointment list. Use the company option above for current sponsor and cash calculations.

## Project guide

- ui/opening.tscn, service/load_queue.gd, main.gd and ui/after_hours.gd handle startup, input and the title screen.
- ui/interface.gd, ui/paper_hud.gd, ui/preferences.gd, ui/controls.gd, ui/planner.gd and ui/field_library.gd manage prompts, settings, navigation and study.
- ui/coach.gd and audio/player_lines.gd select the player's recorded dialogue and captions. The 171 included clips play offline. Audio playback, effects and the radio live in audio/ and assets/audio/.
- shop/season.gd, dispatch.gd, workshop.gd, letters.gd and journal.gd handle tickets, upgrades, mail and campaign saves. service/transfer.gd handles the optional copy from Build 3.
- shop/rewards.gd defines bonuses. The separate local achievement record is shown by ui/awards.gd.
- bench/seam.gd and seam_profile.gd define the interrupted and continuous opening gestures. bench/live/ and ui/meters/ connect a model to its input map, instruments and readouts. bench/diagnosis.gd, casebook.gd, modules.gd, teardown.gd, spot.gd and micro.gd define faults, evidence and rework.
- bench/signalscope.gd and sweep.gd use the same trace data as the interactive manual. The scope and notebook never commit a diagnosis.
- campaign/firm.gd owns progression and travel. streets.gd builds the visitor calendar. orders.gd, line.gd and survey.gd own specialist offers, commercial shipments and the observatory. ui/career.gd connects those systems to F4.
- locations/ builds the storefronts and production floor. specialists/ owns the physical instrument assemblies. instruments.gd defines the reference table, catalog.gd validates operations, and bench.gd and hud.gd handle the player’s actions.
- garage/ handles the room, street, visitors, dog, renovations and physical interactions. shop/designs.gd, lab/commission.gd and ui/commission_desk.gd handle custom PCs.

The optional QA tools under production/ stage a local source copy, exercise a hash-verified copy of the release in an isolated profile and validate local playtest archives. The gameplay reel uses recorded game inputs. Travel, waits, selected examples and progression are staged. Earlier build notes are historical. The game imports and exports from the included assets. Reauthoring tools can require separate original inputs.

Keep the [asset notices](docs/Asset-notices.txt) and [engine notices](docs/Godot-notices.txt) with playtest copies.

