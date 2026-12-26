# QA protocol

Use Godot 4.8. No tests run on original player saves. Set HOME, XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to a fresh writable test directory. Import first:

```sh
godot --headless --path game --editor --import --quit
cd game
python qa/p13/run_all.py
python qa/p13/run_final_exact.py
```

The full P13 historical run had 34 legacy checks after focused Archive label retest; 25/26 later tasks directly in the run, with the historical P10 landscape expectation failing and its P10B successor passing 57/57. Retain both. Final exact rerun 8/8; gallery motor 72/72 (14 native approach fixtures); 770 surfaces sampled. Do not convert prior results into new results. The fresh baseline import ran successfully in Godot 4.8, zero SCRIPT/SHADER/ERROR lines. Full original raw outputs in game/qa/p13.
  
Production acceptance requires normal input journeys, save roundtrips, physics/interaction gates, portrait/landscape UI and varied sizes, screenshots from rendering (label offline geometry previews as such), export/signature checks and actual phone performance. Native engine testing is not physical-device QA.

## Repeatable jobs without rewriting evidence
Run `python tools/run_native_qa.py --phase p13 --out qa-output/p14-run01` from the repo root (or use `--phase p15` when the P15 source is available). The output directory must not already exist. This tool uses isolated fresh profiles per case; the original historical P13 runner reused /tmp paths, so using the new runner avoids cross-run persistent Vault data. It returns nonzero on any failed contract and preserves raw logs. Historical tests with outdated geography assumptions must remain visible, not be counted as passed. The new runner supports `--case` and `--workers`.

## Accord (P19) current restore and runner

Start with the current input contract in RESTORE_ACCORD_1_0.md; run
`python tools/verify_repo.py --require-assets`, then fresh import before tests.
The default `--phase p19` preserves all 63 legacy/historical jobs and adds eight
P16–P19 native cases plus the P20 original-catalog retention case. To focus on the latest changed systems, use e.g.:

```sh
python tools/run_native_qa.py --phase p19 --workers 1 --case p19/arm_link_gate --case p19/monument_gate --case p18/economy_gate --out qa-output/accord-smoke
```

Use a new output directory. A nonzero job, script error or failed original check
stays a failure. The P19 49/49 route includes preseeded prerequisites and
native fixture actions: it is **not** the continuous clean New Game campaign.
Record full New Game → Chapter I/II → finale and save/relaunch separately,
as well as real handset installation and sustained touch gameplay. A native
headless step-time benchmark is not Android GPU frame rate.

## P21 — Current QA checkpoint
Use docs/RESTORE_ACCORD_REACH_1_1.md and the default p21 runner. All historical tests remain unchanged; run p19 separately for comparison. See P21_VALIDATION.md for evidence and limitations. Never count old failed or timed-out jobs as pass; successor tests prove only their actual covered behavior.


## P22 — Cancellation and bilingual ledger stability
The default runner phase p22 adds new successor gates without modifying any historical contract. Use an isolated fresh output directory. Run --phase p19 to repeat the original inherited jobs and preserve failures; run the new p22 cases individually for focused validation. See P22_VALIDATION.md. The P21 archive remains a pinned asset source; current Git carries the newer scripts. P22 does not ship a replacement APK.


## P23 — Civic forecourt population, native geometry and persistence
Default phase p23 adds the four current civic gates (p23/civic_courts_gate, p23/civic_geometry_gate, p23/civic_save_locale_gate, p23/civic_lifecycle_gate) on top of P22. Use separate fresh user profiles. Labeled approach fixtures between districts do not count as a full campaign. The native touch interaction checks run with actual screen-touch events. See P23_VALIDATION.md. External asset bytes are unchanged; existing P21 APK is not a P23 export.

## P24 FPP / touch controls
Run the unchanged legacy suites plus the separately named native successors with `tools/run_native_qa.py --phase p24 --out <fresh-directory>`. P24 tests are `p24/fpp_controls_gate` `p24/surge_input_route` and `p24/tool_effects_gate`. See [P24 validation](P24_VALIDATION.md) and [owner reference](P24_OWNER_REFERENCE.md). Headless geometry/input evidence is not rendered or handset evidence.


## P25 forecourt seam
Run `tools/run_native_qa.py --phase p25 --case p25/forecourt_apron_gate --out <fresh-directory>` to verify every exterior apron, original gate threshold and real motor. The Mirage offline art review is separately exported and rendered in Blender; it cannot establish native raster or Android GPU acceptance.
