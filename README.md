# VESPER · Signal Zero

**Canonical private Godot game repository** | Southline P15 functional development checkpoint | prepared from Chronology 0.9 QA

An original 3D action-adventure about fractured histories: a 480 × 640 m connected frontier, distinct civilizations, six necessary parallel realms, expressive powers, physical destruction, earned relics and allies. Current build is a QA candidate, not a certified/shipping AAA release.

## Start here
1. Clone this private repository and install the official **Godot 4.8** editor.
2. Download the [verified private baseline asset/source archive](https://chatgpt.com/library?file_id=libfile_123bf8eaf13c8191a6b1fa4a96e7db57&account_id=personal) as the owner. It is **503,768,987 bytes**. Its SHA-256 is pinned in `docs/baseline_manifest.json`.
3. Run `python tools/hydrate_assets.py path/to/VESPER-Chronology-0.9.0-QA-Source-and-Evidence.zip`. It validates the archive and every binary file without overwriting divergent files. The Git source is authoritative and is not replaced by the archive.
4. Run `python tools/verify_repo.py --require-assets`.
5. Open `game/project.godot` in Godot, or run `godot --path game`. See [QA runbook](docs/QA.md). The Godot project is not a second game; it is the one official project.

## Repository layout
- `game/` runtime source, scenes, asset import settings and licensing, executable QA cases.
- `game/assets/` private version-pinned binary runtime assets (hydrated locally), text shaders, import metadata and provenance.
- `game/source_assets/` original editable donor/source files (hydrated locally), metadata.
- `docs/` product direction, release gates, immutable archive manifest, QA record.
- `tools/` deterministic integrity/hydration and testing tooling.
- `main` is the canonical development line; no parallel games, no force push.

The current main development checkpoint is P15 (not the last delivered APK); see [P15 QA results](docs/P15_VALIDATION.md). APK 0.9 was exported and signed; [owner-only APK](https://chatgpt.com/library?file_id=libfile_6f5c4b5c745c8191a19447780af3552f&account_id=personal). Physical Android performance and acceptance remain unverified. No signing keys, caches, user saves or executables belong in Git. Large artifacts stay in private storage. See [production rules](AGENTS.md).
