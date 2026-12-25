# Restore Accord Reach 1.1 QA
The canonical Git project is game/project.godot on main. Use Godot 4.8. Obtain the owner-only [full source ZIP](https://chatgpt.com/library?file_id=libfile_3faa3a2dd78c8191801be31eb2da59b6&account_id=personal), 507203335 bytes, SHA256 c64c0b528c428a96a32c1f51e1d5fa4422949073035a4b41beecf2573c54a28c. It includes the unchanged nested models.tar.xz.
Run from the repository root:
```sh
python tools/hydrate_assets.py /path/to/VESPER-Accord-Reach-1.1.0-QA-Full-Source.zip
python tools/verify_repo.py --require-assets --exact-baseline
godot --headless --path game --editor --import --quit
python tools/run_native_qa.py --phase p21 --out qa-output/reach-01
```
Hydration verified 680 external inputs installed, 1760 pinned files checked, zero missing or hash mismatches in a reconstructed checkout. No Git source overwritten. See reach_manifest.json. For standalone archive use, extract ZIP then extract models.tar.xz into the game project directory beside project.godot, following its README. Do not copy old saves into QA profiles. Older checkpoint selectors are retained: accord-1.0 and chronology-0.9. No signing keys are included. 
