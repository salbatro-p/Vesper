# P26 — Perspective, Rayan art and viewmodel batching (staged; NOT runtime accepted)

Baseline official game: P25 commit `3be3cd4dd993d1cab26d09230648a32771a1d09e`, exact 1,798 verified files. This commit records evidence only. It does not replace the official runtime, publish an APK, or modify user saves.

## Preserved candidate
- Private owner Library cumulative QA source: `libfile_30a70cae2ec88191aed3b5af9948e2ce`, 24,711,960 bytes, SHA-256 `090a817ddcbcc7ef280e9334d0ffa9fdbbc151af1e0e43be22367bbd566b26f9`. Restore pinned P21 source `libfile_3faa3a2dd78c8191801be31eb2da59b6` SHA-256 `c64c0b528c428a96a32c1f51e1d5fa4422949073035a4b41beecf2573c54a28c` and overlay game/, verify complete manifest.
- Editable Blender art, native logs, scene-derived offline images and source tools: `libfile_8fc47584d48081919854b64e1c58ae66`, 63,368,398 bytes, SHA-256 `d211c9959adc5ff94932d9d90732f9c1ea80a350c2263833d44eebc99d8c2278`.
- Arabic validation report: `libfile_a9fa10e5fca88191af29feba42e7216b`.
- FPP offline view `libfile_46b13fdb8ed481918f8d6acf78a20794`, TPP `libfile_b6e5fb7b9b5c8191b50afac59b07e309`. These are actual scene-derived Blender offline review renders, not native Godot screenshots.

## Results
Godot 4.8 headless import, native perspective 30/30; viewmodel 15/15; knife geometry batching 5/5; cuff successor 8/8; original P24 FPP controls 35/35; original P25 forecourt 42/42. Final targeted cases all exit 0. Broader original P24 harness 13/15: original P19 arm gate intentionally rejects new cuff geometry/part count (1/8; unchanged; physically measured successor 8/8). Original P19 story gate 8/14 retains same six failures and three dictionary errors as P24. Chapter I normal-input 14/14, Surge 18/18 real persistence, civic courts 165/165 for 9 courts. Exit-leak warning remains. No native GPU raster or handset FPS/AAA claim.

FPP default; V / D-pad Up / mobile view toggle. TPP separate render camera and collision-safe boom; authoritative aim unchanged. Rayan rig derives from existing CC0 donor, custom cloth/leather costume, 17 bones/8 clips/6 body surfaces. Three morph targets on gloves, genuine hand-space rendered knife attachment; hook remains mobility. Cached fictional game knife: 25 surfaces to 4, identical 6,466 triangles and quantized transformed vertex multiplicities; measured CPU construction median 715–851us vs 4–5us (not FPS). Crouch temporary FPP safety fallback, artistic quality and native display review still open.

### Next acceptance gates
TPP crouch/locomotion and grip deformation, stronger guard/castle art and distinct personalities, measured terrain streaming jitter, current-story complete route, native GPU/mobile tests. Do not merge an unverified candidate into runtime main. Preserve owner files, one canonical project.
