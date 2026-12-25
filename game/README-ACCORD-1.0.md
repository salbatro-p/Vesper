# VESPER — Accord 1.0.0 QA

A private Android playtest checkpoint of the single VESPER Godot project.
This is not a shipping AAA certification. Android hardware, full independent
campaign experience and final art acceptance remain unverified.

## Source
1. Extract the ZIP, then unpack models.tar.xz **into this same folder**
   (paths already begin assets/). SOURCE_MANIFEST.json lists SHA-256
   for every file, including the nested original compressed models.
2. Open project.godot in Godot 4.8 stable. Wait for import. No external
   source or asset downloads are required to run the provided project.
3. Native tests are in qa/; run individual tests with e.g.
   godot --headless --path . --fixed-fps 60 --script res://qa/p19/route_story_gate.gd
   using a new isolated XDG data/config/cache/HOME for each execution.
4. Android export uses Godot 4.8 stable official templates and official
   SDK build-tools 36.1.0, Android platform 36, command-line and platform
   tools, Java supported by Godot. See
   https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html.
   Supply your own debug or release key. Signing key and user saves are
   omitted. The QA APK package is org.vesper.signalzero.qa10,
   separate from prior QA versions; do not uninstall earlier games.
5. qa/p19/generate_forge_materials.py regenerates the nine original
   512px PBR maps. Existing licensed art source and credits retained.
6. See official repository docs/P19_VALIDATION.md and separate evidence
   ZIP for actual native tests, real software-rendered captures, and QA
   APK signature/hash. The evidence is not required to install the APK.
