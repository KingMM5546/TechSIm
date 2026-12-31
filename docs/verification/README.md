# Verifying the Build 4 handoff

The Windows release is the original tested package. A clean clone carries the same game scripts, scenes, resources, import settings and test fixtures as that build. Changes to the README, ignore rules and two retired M02 notes make the source easier to use on a new computer. New documentation, two screenshots, Git attributes and the verification helper are outside the original game inputs.

## Quick checks

In PowerShell at the project root run `.\production\verify_build4.ps1`. To also check a downloaded Windows ZIP and extracted directory, supply their actual locations.

~~~powershell
.\production\verify_build4.ps1 -WindowsZip "$HOME\Downloads\TechSim-Build-4-Windows.zip" -PlayerFolder "$HOME\Downloads\TechSim-Build-4-Windows"
~~~

The check reads existing files and reports mismatches. It does not remove extra files or overwrite edits. The Windows ZIP has 1,104,808,955 bytes. It contains 171 files totaling 1,225,585,847 bytes. The archive puts the game at the root, alongside the manual, notices and extras.

| What to compare | SHA-256 |
| --- | --- |
| Windows ZIP | `b741e362b0f59a3f9a50cd5b0c1a5f6eefa610a681f5080ba1817428beb041d4` |
| TechSim.exe | `22133b0bdf0f60046a9e8293402b062611ea5cb764aeaa46ad2e6c5338d337ea` |
| Original source manifest | `06e138dd0c52285a1be4ebbfc617cd9fb3d2bcde8cadd5cca86d87901fd3b91b` |

- [Original file list](Build-4-original-sources.json) covers all 3,814 inputs as they were at export. The old README, .gitignore and two M02 handoff documents are included for provenance in this list.
- [Checkout comparison](Build-4-project.json) covers the remaining 3,810 unchanged inputs, including all 530 GDScript files. It excludes `README.md`, `.gitignore`, `docs/M02-HANDOFF.md` and `docs/M02-PLAYTEST.md`.
- [Player comparison](Build-4-Windows.json) covers all 171 files, including the package’s own 170-entry checksum list.
- The [independent assessment](RC14-assessment.md) and [receipt](RC14-receipt.json) describe the earlier review. Those results cover the tested Windows laptop. They include 238 source cases, 18 native scenarios and separate manual and media checks. The private test profiles, diagnostic logs and unused images stay outside this repository.

## What remains open

Run a real session on the new graphics hardware. Record the first startup and second startup separately. Check audio with a normal Windows close, input under high zoom, and the first collection of payment. A technical pass does not measure whether hidden information, feedback or progression feels right. See [the proposed next iteration](../../HANDOFF.md#build-5-starting-point).
