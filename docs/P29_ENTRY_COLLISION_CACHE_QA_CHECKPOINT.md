# P29 – native realm entry collision reuse (isolated QA)

Runtime candidate remains isolated; main changes documentation only. Baseline P28. Two runtime scripts changed: chronology_dressing.gd, field_art.gd. Immutable collision shapes are cached by source mesh identity/LOD, retaining original faces, shape placement and independent collision nodes. No collider simplification.

## Native Godot 4.8 sequential A-B-B-A
| Realm | Mean build A → B (ms) | Max slice A → B (ms) | Shape reuse/new |
|---|---:|---:|---:|
| Clockwork | 1657.6 → 662.8 | 290.3 → 108.7 | 168/8 |
| Embervault | 2465.1 → 1162.3 | 592.8 → 128.5 | 30/2 |
| Mirage | 1252.7 → 998.9 | 294.7 → 209.1 | 25/4 |
| Verdant | 823.3 → 614.5 | 104.4 → 86.9 | 10/2 |
All 16 clean final runs exited zero; same native placement/geometry/collider signatures per realm. Earlier overlapping measurements excluded. Cache lifecycle/contact 12/12; 11/11 regression suites, including Reach 91/91 (2969.9 m and nine entry/exit crossings with prerequisites fixture), story 46/46 (prior truths seeded), FPP 35/35, fortress 162/162. Concurrent route physics max worsened 461.1→595.2ms, so not a whole-game smoothness or device FPS claim. Entry art hotspots remain.

## Private evidence
- Source `libfile_5b3e592710d48191bd60c1b1cc260d27`, 33,426,654 bytes, SHA256 `1f6a258160f54c341e06896dd952805b71dfdd1cf511153c24e20df009e30791` (1862 entries).
- Native logs `libfile_a09001c9cf8c8191bd3ae7d632379ba4`, SHA256 `7d4756019e5228e12fb6827bf07643ef1a5a93deb9896dbbdc4514730ace8cda`.
- Arabic report `libfile_15bea6970e1081919fdc9482d61dfb5e`.

No APK, release, AAA, native graphical or phone verification claim. Original project, saves and runtime main preserved.
