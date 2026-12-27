# P27 — Reach construction and streaming candidate (QA only)

Continues the verified P26 source checkpoint, on the same canonical game. Main runtime remains P25; this is an evidence-only commit. No user saves, public release, or APK changed.

## Durable source and evidence
- Cumulative P27 source Library `libfile_08d523869a9c8191ac5d383c91dbdc69`, 24,732,898 bytes, SHA-256 `cfbc53a76661c7cd66d9634d6ef045532a456d115a7000863118e080461e2894`, complete 1838-file manifest. Restore P21 base per P26 record and overlay game/.
- P27 native logs, all four ABBA trials, exact reference scripts, draft crouch art and production source: `libfile_57e474c0300081919ff1d432e44c4a6f`, 66,177,951 bytes, SHA-256 `4071cbafa4627447032942af9bad25cd0cf0a384e234c83f1992d97b86a065c6`. Report `libfile_b0d2f7cbab0881918090fe99987812a2`.
- Runtime delta: chronology_reach.gd, chronology_reach_math.gd, chronology_market.gd (shared immutable math). QA-only reference links remapped for independent baseline; Android export excludes qa/*.

## Native isolated construction A–B–B–A (Godot 4.8)
Average P26 to P27:
- build wall 2222.5 -> 508.7 ms (-77.1%); including script load 2375.5 -> 760.1ms (-68%).
- slice p95 58.71 -> 12.73ms, p99 76.71 -> 18.89ms, worst slice 292.56 -> 33.58ms. Individual maxima A 331.6/253.5ms, B 34.8/32.4ms.
- Identical composed scene hash on all four runs: `2434a45b3b36249f62573a3d0bccf63140e9861e0a7e664305ec7351d0f1347c`, exact mesh arrays, materials, transforms, collider triangle/shape data, road furnishings, resident definitions. 38,636 terrain triangles, 53 terrain patches, 107 solids/colliders, six stations, nine markers, twelve residents. No reductions in geometry or collision.
- Pre-cache invariant lattice terms, request original six road resources in parallel, staged furniture/station/marker/market creation. Separate math removes circular script dependency. Failed threaded GDScript draft leak fixed; final ABBA no leak warning. Early exit test 6/6; observed 57.8ms synchronous teardown for 6 pending requests, not a playing frame. 
- Not FPS. Setup/compile cost included separately.

## Native regression
Original harness selected 13/13 clean, not the entire historical suite. Reach gate 91/91: 2969.90m actual controlled walk, 9 entries/exits and approvals, zero falls/warps, record-prerequisite fixture. Story route 46/46: 955.02m, three new second-chapter realms, actual relays, combat, arch crossings and persistence; six prior truths seeded. Not blind human playthrough from New Game. P21 chapter 1 14/14; fortresses 162/162; civic courts 165/165; civic geometry 56/56; FPP 35/35, and five targeted P25/P26 suites exit0. Historic P19 contract remains separately documented as failing. Existing ObjectDB exit warning in full scene tests retained. Native graphics/mobile unverified.

## Remaining blockers
Actual route still shows realm entry construction slices 125.7–450.6ms and worst CPU physics-step 461ms while concurrent tests ran. Isolate internal realm construction and address real hotspots without collision/geometry changes. Terrain issue improved, game-wide smoothness not established. Crouch rig offline candidate measured within crouched height but garment/wrist/cape quality rejected; do not integrate it prematurely. Continue actual art refinement, native TPP crouch/ceiling checks, and distinctive fortress/guard art. No claim of AAA release.
