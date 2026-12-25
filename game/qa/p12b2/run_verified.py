import pathlib,os,subprocess,concurrent.futures,json,time,re
root=pathlib.Path.cwd();out=root/'qa/p12b2/regression';out.mkdir(exist_ok=True)
tasks=['gate','playthrough','dock_obstruction_gate','docking_save_gate','crane_collision_gate','surge_gate','spire_gate','rift_gate','rift_normal_route','rift_loss_retry','touch_gate','p07/anomaly_gate','p08/realm_gate','p08/concord_gate','p11a/extended_route','p11b/population_gate','p11b/cover_gate','p11b/ridge_combat','p12a/earned_currency_route','p12a/economy_layout_gate','p12b/asset_gate','p10b/surface_campaign_gate','frontiers/architecture_fixture','frontiers/expedition_normal_route','frontiers/frontier_survival_route']
def run(t):
    name=t.split('/')[-1];e=os.environ.copy()
    e.update(HOME='/tmp/p12b2-reg-'+name,XDG_DATA_HOME='/tmp/p12b2-reg-'+name+'/data',XDG_CONFIG_HOME='/tmp/p12b2-reg-'+name+'/config',XDG_CACHE_HOME='/tmp/p12b2-reg-'+name+'/cache')
    start=time.monotonic();p=out/(name+'.log')
    try:
        with p.open('w') as f:r=subprocess.run(['godot','--headless','--path',str(root),'--fixed-fps','60','--script','res://qa/'+t+'.gd','--','--qa'],stdout=f,stderr=subprocess.STDOUT,env=e,timeout=270)
        rc=r.returncode
    except subprocess.TimeoutExpired:rc=124
    s=p.read_text(errors='replace')
    row={'task':t,'rc':rc,'duration_s':round(time.monotonic()-start,2),'errors':len(re.findall(r'SCRIPT ERROR|SHADER ERROR|ERROR:',s)),'warnings':len(re.findall(r'WARNING:',s)),'summary':'\n'.join(s.splitlines()[-4:])};print(json.dumps(row),flush=True);return row
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as ex:rows=list(ex.map(run,tasks))
(out/'results.json').write_text(json.dumps(rows,indent=2));print('TOTAL',sum(r['rc']==0 and r['errors']==0 for r in rows),'/',len(rows),flush=True)
