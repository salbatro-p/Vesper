# P31 — Mirage runtime art and streaming (isolated QA)

Documentation-only; no runtime main merge or APK. Four runtime script changes (two existing, two new); P30 licensed assets integrated in isolated QA, 12 original-dimension textures imported in ETC2/S3TC. Resource prefetch at 180m, incremental request/collect, direct preloaded guard instantiation, original visual fallback, split gate leaf visual commits with original colliders. Guard art nodes replaced safely; far guards hidden/inactive and same actor bodies reused. Full far-art eviction not done.

## Native evidence
- Godot 4.8 isolated physical approach/revisit 395.539m, 3005 steps/run. Final A5-B5-B6-A6: A 7/7 each, B 12/12 each. Peak static heap mean A 73.53 MiB, B 108.13 MiB. Incremental allocations A 11.98, B 46.58 MiB, earlier lossless candidate 222.51 MiB (79.1% reduction vs lossless, still more than A). Max CPU step mean A 32.34ms, B 24.52ms; p99 mean A 0.671, B 0.877ms. No device FPS/VRAM conclusion.
- Full actual Mirage guard interaction 9/9; 34 collider identities/transforms preserved, closed guard refusal, earned fixture/request/open, physical crossing z=5.419128m. P28 perspective 42/42, viewmodel 15/15, cache 12/12. Final selected original regression suites 14/14 (Reach 91/91, 2969.895m, 9 entry/exit pairs, no falls/warps; story 46/46; civic 165/165; etc). Prior requirements seeded; not an unseeded full campaign. Concurrent route CPU max 571.341ms; Mirage entry still 213.981ms. One ObjectDB warning at shutdown persists; parser/shadow and missing-meta development failures corrected; final no SCRIPT/ERROR.
- Android data-only ZIP exported 319,664,419 bytes, SHA256 `40fa30ce6ca2d8767470a3784b86e7c0291233c51df8ae03877dcf58de0a8cae`, 1075 entries, CRC valid, 12 Mirage ETC2 resources and 0 S3TC for these, zero QA paths. Separate headless Godot packed-runtime 9/9 confirms resources and behavior, not a device test.

## Visual correction
The earlier P30 offline review read MultiMesh transforms from the headless dummy renderer, which misplaced details at the origin. P31 QA exporter records the CPU transforms originally submitted to the actual native MultiMesh. Baseline 555/555 distinct detail transforms and integrated 465/465 (removed old door detail). Corrected offline render supersedes earlier visual comparison; does not establish native raster. Actual decoded desktop texture colors measured ~35.9–38.9dB PSNR; RG normal positive Z reconstructed for Blender review, not altered runtime. No black block in corrected view; not a proven gameplay collision bug. Art still stylized and no AAA acceptance.

## Private artifacts
- Cumulative source `libfile_92c1c6c6876c8191846e30a69c749201` SHA256 `c12c663bfc04c66be186af5aea5ad10b00b20ad53ee1b852b5730eb7848c85a3`, 88,243,614 bytes, manifest 1928 entries, layer on pinned P21 plus models archive.
- Raw evidence `libfile_91b42567404881918e083b222216e690` SHA256 `e2b9adc27df7adea1fbe0726d9c4b315902eaff567e41b4ddfaac9e7881a314c`, 95,667,263 bytes; reproducible scene extraction, texture analysis, raw logs, corrected before/after/tpp and scripts.
- Corrected comparison `libfile_dfef33b3ba4481919772a5be3b4eaa4d`; Arabic report `libfile_cfcce495345481919134c04a6e570100`.

Next: exact native gallery/outer terrain CPU reuse and remaining large interior construction slices, quality and performance on actual renderer/mobile pending. Owner files/saves preserved.
