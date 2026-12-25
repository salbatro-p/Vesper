# QA protocol

Use Godot 4.8. No tests run on original player saves. Set HOME, XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to a fresh writable test directory. Import first:

```sh
godot --headless --path game --editor --import --quit
cd game
python qa/p13/run_all.py
python qa/p13/run_final_exact.py
```

The full P13 historical run had 34 legacy checks after focused Archive label retest; 25/26 later tasks directly in the run, with the historical P10 landscape expectation failing and its P10B successor passing 57/57. Retain both. Final exact rerun 8/8; gallery motor 72/72 (14 native approach fixtures); 770 surfaces sampled. Do not convert prior results into new results. The fresh baseline import ran successfully in Godot 4.8, zero SCRIPT/SHADER/ERROR lines. Full original raw outputs in game/qa/p13.
  
Production acceptance requires normal input journeys, save roundtrips, physics/interaction gates, portrait/landscape UI and varied sizes, screenshots from rendering (label offline geometry previews as such), export/signature checks and actual phone performance. Native engine testing is not physical-device QA.
