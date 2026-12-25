# VESPER: Signal Zero — 0.7.0 Frontiers QA Preview

Original Android/Godot 4.8 physics-adventure vertical slice. Story, Witness Archive, Breakwater sandbox, 90-second Surge, Rift combat and Echo Vault remain playable. One package, compatible save keys, same QA signing certificate as version 0.4, code 8. No real-money purchases and no internet permission.

## Frontiers resource + art pass (0.7)
- Same playable world, missions, physics, saves and encounters; 190 model texture imports now GPU-compressed without reducing source resolution, 22 exact duplicate image references consolidated, spatial encounter model prewarm and eviction. Original source assets preserved.
- Compact HUD, adaptive subtitles, original terrain variation parameter map, slope-aware materials, region-specific atmosphere and skyline scenery beyond the playable boundary. Do not count skyline as playable area.
- Native renderer memory tests and resource gates in qa/p06; device test still required. No AAA claim. See FRONTIERS_P06_CHECKPOINT.md.

## Frontiers (0.6)
- 480 × 160 m continuous world, Foundry / Veil / Crown, 12 discoverable landmarks, regional environmental hazards and optional exploration.
- Nine guardians and unique relic rewards, three neutral witnesses, two earned companions, 3 relay finale, optional archive records; regular player input remains the route to progression. 
- Five physical modular structures with traversable interiors and an upper laboratory deck, plus three detailed CC0 landmark backdrops. Streamed chunks and staged asset/collision creation.
- Three real input routes complete: Warden finale 23/23 (780 m), Scout finale 17/17 (747 m), and unarmed exploration (595 m). Lab guardian combat and upper-floor traversal 10/10 (292 m).
- Initial integrated regression 29/30: architecture fixture was interrupted by enemy defeat. Original failure retained; postcombat geometry 21/21 in three isolated runs and actual combat-to-upper-floor 10/10. See FRONTIERS_P05_CHECKPOINT.md. This is a private QA milestone, not AAA or Android device acceptance.

## Echo Forge
- Continuous fictional Shear beam: touch/hold and drag, ray against native objects, persistent pooled white hot core/halo, sparks, thermal cutout and cooldown. A short tap preserves prior fracture-seam interaction. 6/6 sustained sweep fixture; second seam cut while holding.
- Six modes now use distinct hand poses and wrist device silhouettes. Gold Nova orb has original procedural combustion filaments and two-hand arcs; purple Vortex uses dark core and animated spiral wisps; Tether retains physical cargo/hostile field, Hook uses traversal line, Arc uses native travelling orb. Optional low-flash reduces selected VFX (not a photosensitivity certification).
- Vault six categories × three visible items (18 total); each actual custom 3D preview, explicit effects/requirements, earned shards, permanent installed upgrades, visible upcoming preview; existing five IDs retained. 16 new acquisitions tested using two legacy items and explicit currency/run fixture. Rift victories advance completed runs; defeats do not.
- Rift arena floor, side architecture, cladding and forecast UI with retained original colliders and routes. The original arena stays available alongside the new continuous Frontier expedition.
- 120 previous + 34 previous Rift + 78 new overlapping assertions passed in release tests. Natural-input scripted Surge victory/trial and Rift victory/defeat-retry reproduced. Evidence: qa/0.5-release-* and qa/visual-0.5 native screenshots; earlier diagnostic failures retained separately.
- Build verified arm64 QA; no physical phone connection or human blind playtest. Not AAA acceptance; performance and art production remain open.

See REVIEW-AR.md and QA logs for precise findings, measured limits, source provenance and next-stage scope. Do not distribute or include signing key.
