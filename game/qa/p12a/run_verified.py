import pathlib,os,subprocess,concurrent.futures,json,time,re
root=pathlib.Path.cwd();out=root/'qa/p12a/verified';out.mkdir(exist_ok=True)
tasks=["p12a/economy_layout_gate","p12a/device_effect_gate","p12a/responsive_input_gate","p12a/earned_currency_route","touch_gate","echo_forge_gate","gate","vault_effects_gate","p11b/population_gate","p11b/cover_gate","p11a/hazard_effect_gate",'p11a/extended_route','p11a/migration_geometry_gate','p08/realm_gate','p08/concord_gate','p08/earned_route','p08/defeat_retry','p08/atlas_reward_gate','p10b/surface_campaign_gate','p10b/asset_landscape_gate','p10b/cache_walk','p07/anomaly_gate','rift_gate','surge_gate','frontiers/expedition_normal_route','frontiers/frontier_survival_route']
def run(t):
    name=t.split('/')[-1];e=os.environ.copy()
    e.update(HOME='/tmp/p12a-verified-'+name,XDG_DATA_HOME='/tmp/p12a-verified-'+name+'/data',XDG_CONFIG_HOME='/tmp/p12a-verified-'+name+'/config',XDG_CACHE_HOME='/tmp/p12a-verified-'+name+'/cache')
    start=time.monotonic();p=out/(name+'.log')
    try:
        with p.open('w') as f:r=subprocess.run(['godot','--headless','--path',str(root),'--fixed-fps','60','--script','res://qa/'+t+'.gd','--','--qa'],stdout=f,stderr=subprocess.STDOUT,env=e,timeout=270)
        rc=r.returncode
    except subprocess.TimeoutExpired:rc=124
    s=p.read_text(errors='replace')
    row={'task':t,'rc':rc,'duration_s':round(time.monotonic()-start,2),'errors':len(re.findall(r'SCRIPT ERROR|SHADER ERROR|ERROR:',s)),'warnings':len(re.findall(r'WARNING:',s)),'summary':'\n'.join(s.splitlines()[-4:])};print(json.dumps(row),flush=True);return row
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as ex:rows=list(ex.map(run,tasks))
(out/'results.json').write_text(json.dumps(rows,indent=2));print('TOTAL',sum(r['rc']==0 and r['errors']==0 for r in rows),'/',len(rows),flush=True)
