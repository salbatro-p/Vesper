#!/usr/bin/env python3
"""Run Godot tests with never-reused per-case player profiles and separate evidence."""
import argparse, concurrent.futures, json, os, re, subprocess, tempfile, time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
LEGACY=["gate","docking_save_gate","touch_gate","playthrough","witness_gate","witness_playthrough","dock_obstruction_gate","crane_collision_gate","spire_gate","surge_gate","surge_normal_route","rift_gate","rift_behaviour_gate","rift_rig_runtime_gate","rift_normal_route","rift_loss_retry","shear_sweep_gate","echo_forge_gate","vault_effects_gate"]+["frontiers/"+s for s in ["profile_gate","relic_profile_gate","mission_profile_gate","companion_profile_gate","encounter_route","guardian_fixture","expedition_effect_gate","architecture_fixture","warden_fixture","frontier_survival_route","expedition_normal_route","warden_earned_route","unarmed_bypass","lab_earned_interior","architecture_postcombat_fixture"]]
LATER=["p07/anomaly_gate","p08/earned_route","p08/realm_gate","p08/defeat_retry","p08/concord_gate","p08/atlas_reward_gate","p10/landscape_gate","p10/cache_walk","p10b/asset_landscape_gate","p10b/cache_walk","p10b/surface_campaign_gate","p11a/extended_route","p11a/hazard_effect_gate","p11a/migration_geometry_gate","p11b/cover_gate","p11b/population_gate","p11b/ridge_combat","p11b/tool_effect_gate","p12a/device_effect_gate","p12a/earned_currency_route","p12a/economy_layout_gate","p12a/responsive_input_gate","p12b/asset_gate","p12b2/field_gate","p12b2/heritage_route","p13/gallery_gate"]
P15=["p15/southline_gate","p15/pass_routes","p15/terrain_survey"]
P19=["p16/culture_art_gate","p17/world_ledger_gate","p17/second_act_geometry","p18/economy_gate","p18/equipment_effect_gate","p19/arm_link_gate","p19/monument_gate","p19/route_story_gate","p20/legacy_catalog_gate"]
P21=["p21/menu_locale_gate","p21/fortress_gate","p21/enemy_tactics_gate","p21/rift_entry_gate","p21/rift_normal_route","p21/reach_gate","p21/story_route_gate","p21/earned_first_fortress","p21/chapter1_route"]
P22=["p22/cancel_gate","p22/cancel_depth_gate","p22/monument_geometry_gate","p22/second_geometry_gate","p22/extended_route_gate","p22/hazard_effect_gate","p22/world_ledger_gate","p22/legacy_realm_route"]
P23=["p23/civic_courts_gate","p23/civic_geometry_gate","p23/civic_save_locale_gate","p23/civic_lifecycle_gate"]
P24=["p24/fpp_controls_gate","p24/surge_input_route","p24/tool_effects_gate"]
P25=["p25/forecourt_apron_gate"]
def main():
 p=argparse.ArgumentParser();p.add_argument("--project",type=Path,default=ROOT/"game");p.add_argument("--out",type=Path,required=True);p.add_argument("--case",action="append");p.add_argument("--workers",type=int,default=3);p.add_argument("--phase",choices=["p13","p15","p19","p21","p22","p23","p24","p25"],default="p25");p.add_argument("--timeout",type=int,default=600);a=p.parse_args()
 project=a.project.resolve();out=a.out.resolve();out.mkdir(parents=True,exist_ok=False)
 known=LEGACY+LATER+(P15 if a.phase in ("p15","p19","p21","p22","p23","p24","p25") else [])+(P19 if a.phase in ("p19","p21","p22","p23","p24","p25") else [])+(P21 if a.phase in ("p21","p22","p23","p24","p25") else [])+(P22 if a.phase in ("p22","p23","p24","p25") else [])+(P23 if a.phase in ("p23","p24","p25") else [])+(P24 if a.phase in ("p24","p25") else [])+(P25 if a.phase=="p25" else [])
 cases=list(dict.fromkeys(a.case or known))
 if not set(cases).issubset(known):raise ValueError("Unknown QA case")
 long_cases=["p12a/earned_currency_route","p11a/extended_route","p08/earned_route","frontiers/expedition_normal_route","frontiers/warden_earned_route","frontiers/frontier_survival_route","frontiers/unarmed_bypass","p08/realm_gate","p12b2/heritage_route","p15/southline_gate","p19/route_story_gate"]
 cases.sort(key=lambda t:(0 if t in long_cases else 1,known.index(t)))
 def run(t):
  start=time.monotonic();name=t.replace("/","__");log=out/(name+".log")
  with tempfile.TemporaryDirectory(prefix="vesper-"+name+"-",dir=out) as d:
   env=os.environ.copy();env.update(HOME=d,XDG_DATA_HOME=d+"/data",XDG_CONFIG_HOME=d+"/config",XDG_CACHE_HOME=d+"/cache")
   for sub in ("data","config","cache"):Path(d,sub).mkdir()
   if t=="p15/terrain_survey":env["VESPER_SURVEY_OUT"]=str(out/"southline-topography.png")
   flags=["--vault-isolated-test"] if t in ("surge_normal_route","p24/surge_input_route") else [] if t in ("p21/chapter1_route","p23/civic_lifecycle_gate") else ["--qa"]
   try:
    with log.open("w") as stream:
     rc=subprocess.run(["godot","--headless","--path",str(project),"--fixed-fps","60","--script","res://qa/"+t+".gd","--"]+flags,env=env,stdout=stream,stderr=subprocess.STDOUT,timeout=a.timeout).returncode
   except subprocess.TimeoutExpired:rc=124
  text=log.read_text(errors="replace");failures=re.findall(r"^FAIL.*",text,re.M);errors=re.findall(r"^.*(?:SCRIPT ERROR|SHADER ERROR|ERROR:).*$",text,re.M)
  group="legacy" if t in LEGACY else "historical" if t in LATER else "p15" if t in P15 else "p19" if t in P19 else "p21" if t in P21 else "p22" if t in P22 else "p23" if t in P23 else "p24" if t in P24 else "p25"
  result={"task":t,"group":group,"rc":rc,"seconds":round(time.monotonic()-start,2),"failures":failures,"errors":errors,"summary":"\n".join(text.splitlines()[-3:])}
  return result
 results=[]
 with concurrent.futures.ThreadPoolExecutor(max_workers=a.workers) as pool:
  for task in concurrent.futures.as_completed([pool.submit(run,t) for t in cases]):
   result=task.result();results.append(result);print(json.dumps(result),flush=True)
   (out/"results.json").write_text(json.dumps(results,indent=2))
 good=sum(r["rc"]==0 and not r["errors"] and not r["failures"] for r in results)
 print(f"NATIVE QA {good}/{len(results)} clean; failed contracts retained",flush=True)
 return int(good!=len(results))
if __name__=="__main__":raise SystemExit(main())


