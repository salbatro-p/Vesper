# P15 — Southline functional checkpoint (not release acceptance)

**Native Godot 4.8:** fresh import exit 0, no SCRIPT/SHADER/ERROR lines. Exact final fresh-profile QA: **60/63 clean** = 34/34 legacy, 23/26 historical, 3/3 P15. No current script or shader errors. Historical failures remain visible:
- P08 route old 150-proxy exact-size condition; all other checks passed (16/17). The map now has 300 sectors.
- P10 old four-family / strict-descending trim LOD expectation (same four failures as baseline; P10B successor 57/57).
- P10B old exactly 18 unique material identities; the successor native survey verifies 24.

## Implemented
- Expanded native contiguous map from 153,600 to 307,200 square metres (480×320→480×640), 150→300 sectors, with 3 graded passages and distinct surface families; all 2,318 pre-seam baseline sample heights retained.
- Six cultural stations: Salt Exchange, Iron Cistern, Iris Court, Rain Archive, Glass Furnace, Sun Vault. Pulse timing, ordered symbols, continuous stabilization, dependencies, six persistent rewards, exactly 48 earned shards; three distinct weather hazards; map ledger.
- Southline full functional gate 34/34: 324.47m ordinary motor from labelled approach fixture and other explicit site fixtures, zero falls; max 20 of 25 active chunks in final case, 190 builds. Not a complete blind campaign run.
- Native terrain 7/7: 9,605 seam vertex comparisons, zero discontinuities, 81 ray contacts with max difference 0.00005m, 24 floor identities. Three passage grades repaired from 39.7/51.7/64.9% to 14.3/20.6/16.5%.
- All three actual motor passages 3/3: 249.56m, zero falls. A ray probe identified a real StaticBody3D blocking the third approach; fixed the authored scatter reservation along the new path, not collider disabling or teleport.
- Clean hydrate of the original source from repository and pinned bundle validated all 1,628 hashes (661 external).
- A/B headless performance comparison, art/animation and physical-device QA remain open; reported headless stream time is not phone FPS.
- No new APK or release. The 0.9 APK remains the last distributed QA build.

## Art review — not accepted
Three actual runtime scene geometry GLBs exported; Blender offline illustrations (shader/material/lighting approximation, NOT Godot or Android screenshots). The scenes are too sparse; one prefab plus generic plinth does not meet the artistic bar. P16 must rebuild these locations into credible, inhabited spaces with different industrial, garden, and titan architectural language and precise supporting furniture. The available X display could not start on this cloud environment, so native raster evidence is unavailable. Do not claim that screenshots show native render.

## Evidence and reconstruction
- [Private source delta + raw logs and geometry review](https://chatgpt.com/library?file_id=libfile_8b5c4c676cd88191b1b4c5953d5d4d4f&account_id=personal) — SHA-256 `d2698557e428da4cb3061ea17a793679e60c60e9e4cddc863686c3e1fab3ff57`; 30 source entries, 81 raw evidence entries.
- Exact baseline assets are unchanged; use the P14 pinned manifest and hydration CLI. Evidence records failed attempts as well as repaired cases. Full test result JSON is tracked alongside this document.
