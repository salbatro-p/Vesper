import os,subprocess,pathlib,concurrent.futures,json,re,time
root=pathlib.Path.cwd();out=root/'qa/p10b/final/regression';out.mkdir(exist_ok=True)
old=['gate','docking_save_gate','touch_gate','playthrough','witness_gate','witness_playthrough','dock_obstruction_gate','crane_collision_gate','spire_gate','surge_gate','surge_normal_route','rift_gate','rift_behaviour_gate','rift_rig_runtime_gate','rift_normal_route','rift_loss_retry','shear_sweep_gate','echo_forge_gate','vault_effects_gate']
new=['profile_gate','relic_profile_gate','mission_profile_gate','companion_profile_gate','encounter_route','guardian_fixture','expedition_effect_gate','architecture_fixture','warden_fixture','frontier_survival_route','expedition_normal_route','warden_earned_route','unarmed_bypass','lab_earned_interior','architecture_postcombat_fixture']
def run(pair):
 name,local=pair
 env=os.environ.copy();env['XDG_DATA_HOME']='/tmp/vesper-p10b-final-gate-'+name
 before=time.monotonic();log=out/(name+'.log')
 flags=['--vault-isolated-test'] if name=='surge_normal_route' else ['--qa']
 try:
  with log.open('w') as f:
   r=subprocess.run(['godot','--headless','--path',str(root),'--fixed-fps','60','--script','res://qa/'+('frontiers/' if local else '')+name+'.gd','--']+flags,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=270)
  rc=r.returncode
 except subprocess.TimeoutExpired:rc=124
 t=log.read_text(errors='replace');last='\n'.join(t.splitlines()[-4:])
 row={'test':name,'return_code':rc,'seconds':round(time.monotonic()-before,2),'errors':len(re.findall(r'SCRIPT ERROR|ERROR:',t)),'last':last}
 print(json.dumps(row),flush=True);return row
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
 rows=list(pool.map(run,[(x,False) for x in old]+[(x,True) for x in new]))
(out/'results.json').write_text(json.dumps(rows,indent=2));print('TOTAL',sum(r['return_code']==0 and r['errors']==0 for r in rows),'/',len(rows),flush=True)
