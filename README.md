# VESPER · Signal Zero

**Canonical private Godot game repository** | Accord 1.0.0 QA (P19 game / P20 repository restoration)

An original 3D action-adventure about fractured histories: a 480 × 640 m connected frontier, distinct civilizations, nine essential parallel realms, expressive powers, physical destruction, 36 earned relics across 12 categories and allies. This is a development QA candidate, not a certified/shipping AAA release.

## Play on Android

[Accord 1.0.0 QA APK (owner-only)](https://chatgpt.com/library?file_id=libfile_78c6be8231348191a3c5c73680cbd755&account_id=personal): 432,993,102 bytes, SHA-256 `02d35662fb44b11d37c40068b487cd0437042795620389ab1dbc2aae8d6e56c9`. Signed and export-verified; arm64-v8a, Android 7+ (API 24), package `org.vesper.signalzero.qa10`. Physical-phone compatibility, performance and artistic acceptance remain open. The separate package preserves older installations/saves. No source download is needed to install the APK.

## Start developing from main

1. Clone this private repository; install Python 3.11+ and the official Godot 4.8 editor.
2. Download the [private Accord 1.0 full source archive](https://chatgpt.com/library?file_id=libfile_e4b68ceda8e88191ba5457e60201890d&account_id=personal) as the owner. It is 506,778,659 bytes; SHA-256 and every external input are pinned in [the Accord manifest](docs/accord_manifest.json).
3. From the clone's root, run:
   ```sh
   python tools/hydrate_assets.py path/to/VESPER-Accord-1.0.0-QA-Full-Source.zip
   python tools/verify_repo.py --require-assets
   godot --headless --path game --editor --import --quit
   ```
   Hydration copies only checked external files, refuses local divergence and does not replace the Git source. Input verification is not a runtime test.
4. Open `game/project.godot` in Godot. Follow [QA protocol](docs/QA.md) and [restore details](docs/RESTORE_ACCORD_1_0.md). Use isolated QA profiles, not player saves.

The older Chronology 0.9 snapshot is historical only. Its pinned source bundle and explicit `--checkpoint chronology-0.9` selector are documented below; do not use it to restore main.

## Repository layout

- `game/` is the one official game: runtime source, scenes, import configuration, tests and provenance;
- `game/assets/` and `game/source_assets/`: privately restored models, textures, audio, fonts and editable donor assets with licences;
- `docs/`: product direction, versioned release manifests, QA evidence and [development log](docs/CHANGELOG.md);
- `tools/`: reproducible integrity, hydration and test tools;
- `main`: canonical development line; old checkpoints are historical, never force-push.

## Verification records

[P19 validation](docs/P19_VALIDATION.md) · [P20 restore verification](docs/P20_RESTORE_VALIDATION.md) · [Production rules](AGENTS.md).

P19 native historical regression was 58/63, with the five original failed contracts preserved. The native 49/49 story test covers three new realms with preseeded old prerequisites, not a clean New Game campaign. The signed APK is unchanged in P20. Never put player saves, private signing keys, caches or APKs into Git.
