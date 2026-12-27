# P30 — Mirage native-scene art staging

Docs-only checkpoint. Isolated P29 runtime with QA art fixture; no runtime main change, APK or release.

- Reused CC0 P25 door donor with original collision & opaque backing; original carved solar medallions and ceramic accents; warm sandstone. Original custom costumes based on existing CC0 Mint elf and human models, editable Blender sources, independent native idle for Sira and Nadir.
- Godot 4.8 final native gate 9/9: all 34 collider identities, transforms and shapes identical, both actors animate, unearned gate stays locked, earned prerequisite fixture -> guard request -> OPEN; real hinges and visual attachment, CharacterBody crosses to z=5.419128m. One ObjectDB leak warning at exit remains to diagnose.
- Actual Godot scene export: 659→573 visual objects; 123→126 unique meshes; 42→54 textures; 2→8 skinned surfaces. These are not GPU measurements. Cycles offline renders use extracted Godot native geometry/transforms/materials/skinned poses, not native screenshots. Visual staging still stylized; native raster/mobile profiling outstanding. No production merge.

## Private staging deliverables
- Archive `libfile_d109239989e48191a4e0eff0eb443310`, 127,226,803 bytes, SHA256 `10175ef1f5717e675dc7fca573b5561b1fb1995bbbcf6592567e42bc0a6910da`, 86 entries plus manifest. Contains QA scripts, GLBs/textures, editable guards, logs, actual scene export, before/after images and provenance. Validate SHA manifest before reuse. Layer over isolated P29; do not alter saves.
- Comparison `libfile_7c5cc2caf73081918cc36d8c25314e82`.
- Arabic report `libfile_b7912d53e3448191b18c8263e6bfd94e`.

Next: asynchronous runtime staging, fallback, independent visual swaps and timing, repeated road/gate/camera tests, diagnose exit warning and improve center threshold visually without collider changes. No AAA claim.
