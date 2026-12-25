# Restore Accord 1.0.0 QA (one canonical project)

## Canonical checkout (recommended)

Use Python 3.11+ and Godot 4.8 stable. Clone the private repository's `main` branch. Download the owner-only [full source archive](https://chatgpt.com/library?file_id=libfile_e4b68ceda8e88191ba5457e60201890d&account_id=personal), SHA-256 `43f62a457f93bbcc79ec4862be860659ec2e4e6bce30226e07d19d504915fa1c` (506,778,659 bytes).

From the root of the clone:

```sh
python tools/hydrate_assets.py path/to/VESPER-Accord-1.0.0-QA-Full-Source.zip
python tools/verify_repo.py --require-assets
godot --headless --path game --editor --import --quit
```

The default contract is Accord 1.0. The [manifest](accord_manifest.json) pins all 678 external files from the release archive, including 457 runtime assets, 116 donor/source assets and 105 historical QA artifacts/UIDs. All nine P19 forge maps are required. Git source remains authoritative. Existing local divergence is rejected rather than overwritten; use a new checkout, not a reset. The exact archive hash and nested tar hash are validated. No user saves are involved.

`--exact-baseline` additionally verifies 1,043 release source files byte-for-byte; it is a point-in-time comparison, not a requirement for later source edits on main. The release also contains a complete 1,721-file SOURCE_MANIFEST.json. Checkpoint-independent Git-only files are not counted in that release manifest.

## Full offline point-in-time archive

Alternatively extract the full ZIP, then unpack `models.tar.xz` into the same folder as `project.godot`. This is an immutable snapshot of the same game, not a parallel development project. The inner tar paths begin assets/. The P19 independent restore checked all 1,721 files and freshly imported successfully. The owner can also regenerate the original forge maps with `game/qa/p19/generate_forge_materials.py`; only byte-identical results match the pinned manifest.

## Historical release (not current main)

Chronology 0.9 original [source archive](https://chatgpt.com/library?file_id=libfile_123bf8eaf13c8191a6b1fa4a96e7db57&account_id=personal) remains pinned by [baseline_manifest.json](baseline_manifest.json). When restoring that historical source, explicitly select `--checkpoint chronology-0.9` for both tools. Its 661 external files are insufficient for current main. Earlier [0.9 APK](https://chatgpt.com/library?file_id=libfile_6f5c4b5c745c8191a19447780af3552f&account_id=personal) remains preserved.

## Android and QA

Use isolated HOME/XDG profiles and the [QA protocol](QA.md). Android QA export requires official 4.8 templates, Android SDK 36 with build-tools 36.1.0, command-line/platform tools and supported Java. [Official Android export documentation](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). Credentials are deliberately absent from repo and archives. Use your own debug or release keystore. The already signed Accord package is separate from older packages. Do not claim real-device compatibility or FPS without handset evidence.
