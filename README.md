# VESPER · Signal Zero

**Canonical private Godot game repository** | Accord Reach 1.1.0 QA APK (P21); P25 forecourt terrain repair source checkpoint

An original 3D action-adventure about fractured histories: a 480 × 1380 m connected frontier, distinct civilizations, nine essential realms with walkable approaches and guarded physical fortress doors, expressive powers, physical destruction, 36 earned relics across 12 categories and allies. This is a development QA candidate, not a certified/shipping AAA release.

## Play on Android

The APK below is the preserved P21 build, **not** a build of the newer P25 source. See [P24 validation](docs/P24_VALIDATION.md) and [P23 validation](docs/P23_VALIDATION.md) and [P22 validation](docs/P22_VALIDATION.md) before testing or distributing an updated export.

[Accord Reach 1.1.0 QA APK (owner-only)](https://chatgpt.com/library?file_id=libfile_f8a03370f1f48191a52f8797f13fb2c6&account_id=personal): 434,288,402 bytes, SHA-256 `9ed7edb8a7857a676b124ef25395f10f5fc62eab0acfbb106ee7d8c5e66b36e2`. Signed and export-verified; arm64-v8a, Android 7+ (API 24), package `org.vesper.signalzero.qa11`. Physical-phone compatibility, performance and artistic acceptance remain open. The separate package preserves older installations/saves. No source download is needed to install the APK.

## Start developing from main

1. Clone this private repository; install Python 3.11+ and the official Godot 4.8 editor.
2. Download the [private Accord Reach 1.1 full source archive](https://chatgpt.com/library?file_id=libfile_3faa3a2dd78c8191801be31eb2da59b6&account_id=personal) as the owner. It is 507,203,335 bytes; SHA-256 and every external input are pinned in [the Accord manifest](docs/reach_manifest.json).
3. From the clone's root, run:
   ```sh
   python tools/hydrate_assets.py path/to/VESPER-Accord-Reach-1.1.0-QA-Full-Source.zip
   python tools/verify_repo.py --require-assets
   godot --headless --path game --editor --import --quit
   ```
   Hydration copies only checked external files, refuses local divergence and does not replace the Git source. P22/P23/P24/P25 reuse the identical P21 external input contract; use the normal asset verifier on current main and --exact-baseline only for the exact P21 archive checkpoint. Input verification is not a runtime test.
4. Open `game/project.godot` in Godot. Follow [QA protocol](docs/QA.md) and [restore details](docs/RESTORE_ACCORD_REACH_1_1.md). Use isolated QA profiles, not player saves.

The older Accord 1.0 and Chronology 0.9 snapshots are historical only. Its pinned source bundle and explicit `--checkpoint chronology-0.9` selector are documented below; do not use it to restore main.

## Repository layout

- `game/` is the one official game: runtime source, scenes, import configuration, tests and provenance;
- `game/assets/` and `game/source_assets/`: privately restored models, textures, audio, fonts and editable donor assets with licences;
- `docs/`: product direction, versioned release manifests, QA evidence and [development log](docs/CHANGELOG.md);
- `tools/`: reproducible integrity, hydration and test tools;
- `main`: canonical development line; old checkpoints are historical, never force-push.

## Verification records

[P19 validation](docs/P19_VALIDATION.md) · [P20 restore verification](docs/P20_RESTORE_VALIDATION.md) · [Production rules](AGENTS.md).

[P21 validation and open defects](docs/P21_VALIDATION.md) · [Owner requirements and research](docs/P21_DESIGN_REQUIREMENTS.md). P21 is a QA checkpoint; inherited regression remains non-green. A full unseeded nine-realm campaign, handset performance and artistic acceptance remain open. The previous APK and saves are preserved by the separate package. Never put player saves, private signing keys, caches or APKs into Git.



[P24 owner HUD reference and acceptance gates](docs/P24_OWNER_REFERENCE.md) · [P24 validation](docs/P24_VALIDATION.md).


[P25 native forecourt validation and offline art review](docs/P25_FORECOURT_VALIDATION.md). All staged art remains private and unmerged.
