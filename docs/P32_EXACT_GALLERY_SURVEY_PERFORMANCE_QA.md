# P32 – exact surveyed gallery performance (isolated QA)

Three runtime files changed in isolated candidate: chronology_landscape.gd, chronology_extension.gd, chronology_culture_art.gd. The original terrain and ramp equation retained; local exact integer-height cache, reuse actual floor survey for visual trim, cache repeated edge heights. Initial mismatch in interpolation was detected/rejected; final 44/44 byte-exact survey variables (14 authored galleries and 30 extra fractional cases). Clean pure A-B-B-A 44 cases mean 1059.45ms→135.79ms (-87.18%).

## Actual native Godot 4.8 entry profiling, 20 independent runs
Exact captured cultural/gallery static geometry and sampled colliders, dressing placement signatures and counts across each realm; additional Embervault second decks/ramps and monuments hashed. No geometry simplification.
| Realm | Build ms mean A→B | Peak slice ms mean A→B |
|---|---:|---:|
| Mirage | 825.00→545.22 | 218.32→64.41 |
| Astral | 682.95→383.76 | 107.26→81.38 |
| Tide | 540.56→506.10 | 72.68→74.93 |
| Embervault | 1116.33→626.39 | 143.43→96.24 |
Tide first set worsened (499.43→568.54 ms total, 70.61→85.13 peak); repeat has different direction, combined peak +3.1% remains. Not full-game FPS or device performance.

## Actual native regression
9/10 selected original suites clean, one historical P19 test 6/9 failed on both exact P31 baseline and P32 (old hard-coded x=2000, not updated world origin). P22 successor 9/9 (18 pads, 250 colliders, 72 rays), second geometry 9/9 (474 rays,18 ramps,48 props), P16 40/40 (60 props, no failed supports), cancel 23/23, cancel depth 61/61, fortresses 162/162, Mirage gate 9/9. Chapter I actual menu/normal-input story, finale/reload 14/14. First earned fortress 16/16, 1127.194m natural input, two acquired archives, 1 entrance/exit, guardian defeated, Chronometer earned, no relocation/death/fall. Chapter II route 46/46, 955.014m, 3 entries/exits with first six truths explicitly seeded, saves survive reload. No full nine-world unseeded playthrough. P31's 91/91 whole connected walk remains P31-only. ObjectDB exit warnings persist. No APK, native raster/mobile test or runtime merge.

## Private artifacts
- P32 incremental source `libfile_769eff1129088191973a3ff33a57a18e`, 118,469 bytes, SHA256 `036d420668359ad026eeac2a2be8fff6fdbf5df195b5af47cc51a2175e97ae0b`; apply over verified P31 cumulative source (base P21); full 1931-file manifest. Source archive preserved before wider regression, this report provides final verified results.
- Evidence `libfile_4e48bfd33b6481918fc6c74c726ee5a0`, SHA256 `127eb85566e28bd2b66d8836c552165031e3017f7695e31b5fc4c4f6a93bb8af`, 174,491 bytes, raw profiles, original suite logs including historical baseline failure, QA instrumentation. Arabic report `libfile_8233786792a881919518cb9cc38d2ad7`.
- P33 benchmark-ready draft (not accepted): `libfile_3b784317be30819197da274b481462b1`, SHA256 `61dab4ed2cc537fbb58d84a6e4f92dceecc87b9dc9dd4df5a581662888313622`, 205,644 bytes. Soft 8ms construction budget, bounds-only monument survey, fail-closed visual fallback; native malformed resource fixture 5/5, bounds 108/108, first three real builds exit 0 while concurrent, no comparative metrics. Run clean A-B-B-A and cancellation regression before acceptance. Source/saves and main runtime preserved.
