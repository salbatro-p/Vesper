# VESPER Accord Reach 1.1.0 QA

The one canonical VESPER Godot project. This archive is a point-in-time source snapshot, not a parallel project or a production AAA certification.

- Extract the ZIP and then its `models.tar.xz` into the directory containing `project.godot`. The tar contains the original pinned licensed model/texture inputs from Accord 1.0. New title art and OFL Arabic font are included in the ZIP.
- Open this folder with official Godot 4.8 stable. Import resources before running.
- `SOURCE_MANIFEST.json` verifies the complete exact source snapshot; use SHA-256 over every listed path after extracting the nested archive.
- Canonical Git repository: https://github.com/salbatro-p/Vesper, main. Use its version-aware hydrator rather than overwriting current source or player saves.
- APK package `org.vesper.signalzero.qa11` is separate from the 1.0 QA build. This preserves the old install and saves; it does not migrate Android app data.
- Native tests: `qa/p21/menu_locale_gate.gd`, `fortress_gate.gd`, `reach_gate.gd`, `earned_first_fortress.gd`, `chapter1_route.gd`, `story_route_gate.gd`, `enemy_tactics_gate.gd`. Run in a fresh HOME/XDG profile; avoid real player saves. `chapter1_route.gd` must use a fresh profile without the QA flag to exercise production save/relaunch. Screenshots in the evidence package are actual Godot raster captures; title artwork is an original illustration, not gameplay.
- Only signed debug QA APK / editor-native evidence. Physical-phone performance, complete unseeded campaign, remaining localization and AAA artistic acceptance remain open.
