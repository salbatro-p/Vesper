# P21 — Opponent tactics, readable attacks and grounded motion

## Design rationale

The release candidate should require anticipation, movement and positioning rather than indiscriminately raising enemy health or damage. Each opponent has a tactical identity: raiders use curved approaches, sentinels stand off and telegraph a committed beam, mages reposition before casting, beasts crouch and charge along a locked axis, titans turn deliberately and commit to a frontal attack sector. The extended ranged pressure attack has a longer visible warning and recovery, a cooldown and solid line-of-sight requirements. Hits are resolved at commitment, not guaranteed by playing an animation. Strike, miss and interruption are independently recorded.

Ground motion follows occupied floor and real collision velocity. Short local probes detect walls, shoulder clearance and ledges; they are not a replacement for a full navigation graph. Existing detailed frontier rigs provide the native Rift sentinel, minotaur and titan with more meaningful attack animation clips without changing the logical enemy identifiers or reward records. Animation duration follows the attack timeline; locomotion cadence follows measured body velocity. Enemy HP, base damage, and loot were not inflated. Ally shield/target behavior and support were retained.

Primary reference material: [Godot CharacterBody3D](https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html) (ground movement, snap and actual velocity); [GDC 2023: Crafting an Epic Boss](https://media.gdcvault.com/gdc2023/Slides/CraftingEpicBoss_Vessal_Beca.pdf#page=26) (telegraph, action and recovery).

## Changes

- `scripts/rift_actor.gd`: role-based tactics, state timing, bounded acceleration/turning, local steering and floor probes, native telegraph geometry matching hit sectors, line-of-sight and committed-aim hit tests, anti-stunlock reaction and animation timing.
- `scripts/frontier_combat.gd`: discrete patrol watch locations replacing constant circular target movement.
- `qa/p21/enemy_tactics_gate.gd`: controlled physics/actor test with native imported models.
- `qa/p21/rift_entry_gate.gd`, `qa/p21/rift_normal_route.gd`: successor tests with actual touch navigation via the P21 title submenu, not the obsolete direct title button. Prior test files are unchanged.
- `qa/p21/enemy_visual_gate.gd`: native raster evidence for deliberate actor/wave placements. This is a fixture, not an independent game run.

## Native evidence

Godot 4.8, Linux, isolated QA profiles, fixed 60-fps time step. Native raster uses Mesa llvmpipe OpenGL Compatibility, four 960×540 PNGs; not Android GPU FPS.

| Gate | Observed result |
|---|---|
| Enemy tactics | 29/29, includes cover and strafe misses, real 13 damage from sentinel at 14 m (extended warning), real raider wall bypass, mage stand-off, minotaur charge 4.91 m, titan frontal sector and recovery, repeat hit reaction |
| Original Rift behavior fixture | 5/5 |
| Original frontier guardian fixture | 9/9 |
| P21 successor Rift entry | 11/11; player and hostile hit events |
| Original frontier encounter input route | 17/17; 360.72 m walked, 6 casts, 2 hostile hits, 7 player hits, final player HP 88; bonded scout damaged hostile |
| P21 successor Rift input route | Victory; 3 waves, 7 kills, 34.46 m walked, 21 casts, 33 player hits, 1 ally hit, reward 26; 0 hostile hits, final player HP 120 |
| Native raster fixtures | 4/4: locked sentinel beam, minotaur Charge_Prepare, titan frontal wind-up, titan recovery |

The original Rift title tests failed to find their legacy direct title action after the deliberate P21 title redesign. They were not edited to hide that failure; the successor scripts exercise the new actual menu route. Native screenshot review confirms different geometries and poses. The scene remains stylized and relatively sparse; warning HUD placement and giant animation still need further full artistic/UX review. Raster exits reported inability to create a shader cache and two GL texture leaks (21,844 bytes per texture) from the software-renderer runtime. Gates exited successfully; those runtime warnings remain open for profiling.

## Acceptance limits

The new tactics are not a final AAA acceptance. The automated Rift route can still win at full health by effective power use, as the prior baseline also could. Real human difficulty balance, boss phase variety, encounter art density, Android device performance and full authored animation/IK need additional evidence. Controlled fixtures and native raster images cannot establish subjective enjoyment or campaign difficulty. No new binary asset, save schema, HP/damage inflation or external service was introduced.
