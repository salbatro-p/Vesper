# P20 — Correct canonical restoration and QA entry point

**Scope:** developer restore tooling, documentation, independent legacy catalogue test. The P19 game, signed APK and existing save schema are unchanged. No new APK or claim of AAA acceptance.

## What was wrong

The root README linked the 0.9 APK and asset bundle, called main P15 and described six worlds. The old verifier could return success with all nine Accord forge maps missing. The old runner stopped at P15. The combined historical Echo Forge assertion mixed original-item retention with obsolete totals. No old failure has been deleted or reclassified.

## Reproducible evidence

- Source commit: `7bf9502ce9774a912f8943246fd49a425c820dcc`, tree `ec7a1c997628e8ee38e6e4051140c0f4b41d86db`. Direct authenticated CLI clone was not available in the test environment. Instead, reconstructed a disposable checkout from the exact private archive and Git object connector: all 1,071 tracked blob SHA-1 IDs matched, zero mismatches, before applying the P20 patch. No player profiles used.
- Archive: Accord 1.0 full source, 506,778,659 bytes, SHA-256 `43f62a457f93bbcc79ec4862be860659ec2e4e6bce30226e07d19d504915fa1c`; the nested archive digest is pinned in accord_manifest.json.
- Before hydration, all 678 external files were missing and mandatory verification exited 1. From the new default hydration command: 678 installed, 678 verified. Re-run: 0 installed, 678 verified. Exact point-in-time comparison: all 1,721 manifest entries matched, zero missing/mismatches. (1,043 shared release/Git files and 678 external entries; the one additional P19 Git-only game script is not a release-manifest entry.)
- Negative actual-file check: remove the pinned bronze albedo texture in the disposable checkout, verify exits 1 with exact path. Corrupt the same texture, verify exits 1. The hydrator refuses the divergent file, leaves the altered bytes unchanged, and exits 1. Restore original and verify succeeds. This directly closes the old false-pass issue.
- Godot 4.8 stable.official.6b1d9928d, Linux headless fresh import, isolated HOME/XDG profile, exit 0, zero SCRIPT ERROR/SHADER ERROR/ERROR lines. Full native import output retained with terminal colour codes removed.
- Current documented runner, four isolated profiles, 4/4 clean: native economy 104/104; sleeve/power arm 8/8; monuments 9/9 (18 foundations, 250 native colliders, 72 support rays); new independent legacy catalogue 22/22. The 18 exact IDs and original category indices were derived from canonical P14 `f83f150bc5f23b5065885ae030fb4e20c95bc59c`; original-item retention and current 36/12 totals are tested separately, not by changing the original failed assertion.
- Raw logs and machine-readable job results: [qa/p20](qa/p20/). All original historical 58/63 results remain as recorded in P19.

## Gates still open

P20 restores and smoke-tests current source; it is not another full regression or a continuous New Game-to-finale campaign. The P19 49/49 route uses preseeded original realm prerequisites and is not a clean campaign. Physical Android install, input, performance/thermal measurements, complete unseeded campaign, art polish and portal entry latency remain separate gates. The historical 0.9 selector is retained; the old archive was not re-downloaded for this run. No production assets, game runtime, saves, APK, signing keys or access permissions were changed.
