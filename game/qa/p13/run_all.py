import os,subprocess,pathlib,concurrent.futures,json,re,time
root=pathlib.Path.cwd();out=root/'qa/p13/regression';out.mkdir(exist_ok=True)
old=['gate','docking_save_gate','touch_gate','playthrough','witness_gate','witness_playthrough','dock_obstruction_gate','crane_collision_gate','spire_gate','surge_gate','surge_normal_route','rift_gate','rift_behaviour_gate','rift_rig_runtime_gate','rift_normal_route','rift_loss_retry','shear_sweep_gate','echo_forge_gate','vault_effects_gate']
legacy2=['profile_gate','relic_profile_gate','mission_profile_gate','companion_profile_gate','encounter_route','guardian_fixture','expedition_effect_gate','architecture_fixture','warden_fixture','frontier_survival_route','expedition_normal_route','warden_earned_route','unarmed_bypass','lab_earned_interior','architecture_postcombat_fixture']
legacy=old+['frontiers/'+x for x in legacy2]
extras=['p07/anomaly_gate','p08/earned_route','p08/realm_gate','p08/defeat_retry','p08/concord_gate','p08/atlas_reward_gate','p10/landscape_gate','p10/cache_walk','p10b/asset_landscape_gate','p10b/cache_walk','p10b/surface_campaign_gate','p11a/extended_route','p11a/hazard_effect_gate','p11a/migration_geometry_gate','p11b/cover_gate','p11b/population_gate','p11b/ridge_combat','p11b/tool_effect_gate','p12a/device_effect_gate','p12a/earned_currency_route','p12a/economy_layout_gate','p12a/responsive_input_gate','p12b/asset_gate','p12b2/field_gate','p12b2/heritage_route','p13/gallery_gate']
tests=legacy+extras
longs=['p12a/earned_currency_route','p11a/extended_route','p08/earned_route','frontiers/expedition_normal_route','frontiers/warden_earned_route','frontiers/frontier_survival_route','frontiers/unarmed_bypass','p08/realm_gate','p12b2/heritage_route']
tests=longs+[t for t in tests if t not in longs]
def run(t):
 name=t.replace('/','__')
 env=os.environ.copy();home='/tmp/p13-'+name
 env.update(HOME=home,XDG_DATA_HOME=home+'/data',XDG_CONFIG_HOME=home+'/config',XDG_CACHE_HOME=home+'/cache')
 before=time.monotonic();log=out/(name+'.log')
 flags=['--vault-isolated-test'] if t=='surge_normal_route' else ['--qa']
 try:
  with log.open('w') as f:r=subprocess.run(['godot','--headless','--path',str(root),'--fixed-fps','60','--script','res://qa/'+t+'.gd','--']+flags,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=480)
  rc=r.returncode
 except subprocess.TimeoutExpired:rc=124
 x=log.read_text(errors='replace');row={'task':t,'group':'legacy' if t in legacy else 'later','rc':rc,'seconds':round(time.monotonic()-before,2),'errors':len(re.findall(r'SCRIPT ERROR|SHADER ERROR|ERROR:',x)),'fail_lines':len(re.findall(r'^FAIL',x,re.M)),'summary':'\n'.join(x.splitlines()[-3:])}
 print(json.dumps(row),flush=True);return row
with concurrent.futures.ThreadPoolExecutor(max_workers=5) as ex:
 rows=[]
 for f in concurrent.futures.as_completed([ex.submit(run,t) for t in tests]):
  rows.append(f.result());(out/'results.json').write_text(json.dumps(rows,indent=2))
print('LEGACY',sum(r['rc']==0 and r['errors']==0 and r['fail_lines']==0 for r in rows if r['group']=='legacy'),'/',len(legacy))
print('LATER',sum(r['rc']==0 and r['errors']==0 and r['fail_lines']==0 for r in rows if r['group']=='later'),'/',len(extras))
