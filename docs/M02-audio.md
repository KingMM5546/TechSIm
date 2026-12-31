# M02 interaction audio

The player chose Mechanical B on 28 December 2026. All edits use local TechSim recordings already processed by production/foley.py. The source recordings retain their existing terms. No new service, external sample, visual asset or music edit is involved. The original paid, select and ticket WAVs remain on disk for archival use.

## Listening

The nine-second Counter-Mix.wav in Downloads/TechSim-M02 is a Godot master recording. It uses the normal pause mix with Sunpatch, ambience, ducking, both effects buses and the Workshop limiter. Events are scripted at 0.75 second intervals for comparison. This is an audition, not a recording of a live shift.

| Approx. seconds | Sound |
| --- | --- |
| 0.25 | Same-day supply confirmation |
| 1.00 | Rush driver purchase |
| 1.75 | Intake ticket |
| 2.50 | Payment received |
| 3.25 | Rejection |
| 4.00 | Driver in hand |
| 4.75 | Manual screw release and parking |
| 5.50 | Tweezers |
| 6.25 | Fan connector |
| 7.00 | Swab on fins |
| 7.75 | ZIF latch |
| 8.50 | Television signal pass |

## Editing

Run production/counter_audio.py from the repository root with Python, NumPy, SciPy and SoundFile. It writes 44.1 kHz PCM clips to assets/audio/actions and generates audio/actions.gd with bus membership and per-cue dB trims. The recipe rows give source, rate, duration, optional second contact and delay. The script rejects repeated waveforms. Run Godot with --headless --import afterwards. No need to run the original foley builder.

UI buttons invoke only their callback. main.gd commit chooses exactly one result after the shop operation. Navigation has its own callbacks. Bench effects use the state after a successful action. Failed actions go through bench_feedback. Changes of view caused by a repair are silent. The metal tray contact is baked into the screw release. Dock sweeps have a start sound and a separate measured completion or cancellation. Every sound uses bounded polyphony and a small random rate offset. Repeated footsteps also rotate takes. Continuous camera motion stays quiet.

## Checks

Run these serially with Godot 4.7.2 from the project root. The shift tests use the isolated fixture save. Create build/v2 before recording.

~~~powershell
& $gd --headless --fixed-fps 30 -s tests/audio.gd -- --fixture
& $gd --headless --fixed-fps 30 -s tests/workshop.gd -- --fixture --fast
& $gd --headless --fixed-fps 30 -s tests/workshop.gd -- --fixture --fast --tech
& $gd --headless -s tests/listen.gd -- --fixture
& $gd --headless -s tests/cleanup.gd -- --fixture --app
~~~

The listening test writes build/v2/Counter-Mix.wav in real time. Keep fixed FPS off for this test. The last 0.45 seconds request master mute. File measurements describe digital output only. Hardware latency and speaker response depend on the listening device.
