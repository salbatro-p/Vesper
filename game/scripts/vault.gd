extends RefCounted
## All upgrades are earned-only permanent installs; no random rolls or purchases with money.
const CATEGORIES=["POWER","TRAVERSAL","DEFENCE","DISCOVERY","SUPPORT","RELICS","FIELDWORK","FOCUS","RESCUE","CHRONICLE","ENGINEERING","ALLIANCE"]
const CATEGORY_NOTES=["FORCE SYSTEMS","MOVEMENT DEVICES","LIFESAVING ARMOUR","FIELD INSTRUMENTS","ALLIANCE SYSTEMS","ARCHIVE TECHNOLOGY","EXPEDITION EQUIPMENT","PRECISION ENGINEERING","SURVIVAL WITHOUT SHORTCUTS","HISTORIC FIELD INSTRUMENTS","MOTION AND PHYSICS","LIVING ACCORD EQUIPMENT"]
const ITEMS=[
    {"id":"lattice","name":"VORTEX LATTICE","clue":"A ring that remembers the direction of falling.","cost":10,"runs":0,"effect":"21m pull / 6s field","detail":"Expands the gravitational field from 17m to 21m and extends it by 1.5s.","category":0,"design":0},
    {"id":"prism","name":"SOLAR PRISM","clue":"The amber core hums before you touch it.","cost":16,"runs":0,"effect":"Wider & stronger Nova","detail":"The charged blast covers more terrain and deals more damage to modular structures and enemies.","category":0,"design":1},
    {"id":"arc","name":"AZURE HEART","clue":"The sealed glass contains moving blue light.","cost":28,"runs":2,"effect":"Faster Arc / wider blast","detail":"Energy orbs travel 22% faster and their impact radius rises to 5.2m.","category":0,"design":3},
    {"id":"coil","name":"SLIPSTREAM COIL","clue":"A cable that does not know which way is down.","cost":22,"runs":1,"effect":"70m Hook / 29m/s","detail":"Extends Hook reach and increases its maximum movement speed.","category":1,"design":2},
    {"id":"stride","name":"WINDSTEP GREAVES","clue":"Two sole plates refuse gravity.","cost":12,"runs":0,"effect":"+16% run & walk speed","detail":"A passive movement boost on the ground, without increasing input sensitivity.","category":1,"design":5},
    {"id":"spring","name":"GRAVITY SPURS","clue":"A double ring with a compressed core.","cost":18,"runs":1,"effect":"+35% jump velocity","detail":"Reach higher ledges with a stronger native jump. No teleport.","category":1,"design":6},
    {"id":"aegis","name":"AEGIS MANTLE","clue":"An interlocking shield of dead starlight.","cost":15,"runs":0,"effect":"-20% hostile damage","detail":"Reduces incoming Rift attacks by 20%; does not affect enemy health.","category":2,"design":7},
    {"id":"anchorplate","name":"HUSH PLATING","clue":"The metal refuses to echo.","cost":19,"runs":1,"effect":"-55% attack knockback","detail":"Keeps your footing under heavy hostile impacts.","category":2,"design":8},
    {"id":"reserve","name":"VITAL RESERVOIR","clue":"A pulse of life inside sealed glass.","cost":26,"runs":2,"effect":"+30 Rift maximum HP","detail":"Start each Rift with 150 instead of 120 vitality.","category":2,"design":9},
    {"id":"lens","name":"SPECTRAL LENS","clue":"The lens recognises buried architecture.","cost":12,"runs":0,"effect":"Target range + health","detail":"Adds range and hostile health to the actual reticle scan.","category":3,"design":10},
    {"id":"compass","name":"ORACLE COMPASS","clue":"A needle that hunts corrupted signals.","cost":20,"runs":1,"effect":"Nearest hostile direction","detail":"A dynamic bearing and distance guide points towards the nearest living Rift enemy.","category":3,"design":11},
    {"id":"reach","name":"LONGREACH CLAW","clue":"Three articulated fingers of cold ether.","cost":25,"runs":2,"effect":"Tether acquisition 52m","detail":"Extends targeting from 38m and increases safe suspended-cargo distance.","category":3,"design":12},
    {"id":"medic","name":"RENEWAL VIAL","clue":"A living green filament inside glass.","cost":14,"runs":0,"effect":"Faster Rift recovery","detail":"Regeneration starts after 2s, restoring 7 HP/s instead of 4.","category":4,"design":13},
    {"id":"guardian","name":"WARDEN BEACON","clue":"A resonance tuned to the Alliance.","cost":24,"runs":1,"effect":"+35% ally starting HP","detail":"Strengthens Lyra and Brann at the start of each encounter.","category":4,"design":14},
    {"id":"salvage","name":"RECLAIMER DRONE","clue":"A tiny relic that sorts fragments.","cost":30,"runs":2,"effect":"+5 earned victory shards","detail":"Earns 5 additional shards on completed Surge or won Rift. No reward on defeat.","category":4,"design":15},
    {"id":"cipher","name":"THE OTHER VOICE","clue":"A recording timestamped before the accident.","cost":35,"runs":2,"effect":"Secret archive decoded","detail":"Reveals a hidden story transmission in the Vault. Original archive remains intact.","category":5,"design":4},
    {"id":"chronicle","name":"RIFT CHRONICLE","clue":"A folded map of events yet to occur.","cost":24,"runs":1,"effect":"Detailed next-wave forecast","detail":"Shows the next enemy lineup and countdown between Rift waves.","category":5,"design":16},
    {"id":"ember","name":"EMBER KEY","clue":"A warm blade of impossible glass.","cost":38,"runs":3,"effect":"Shear heat capacity +40%","detail":"Sustains the continuous Shear beam longer before thermal cutout.","category":5,"design":17},
    {"id":"survey_scope","name":"SURVEY SCOPE","clue":"A brass map reads the ground, not the future.","cost":16,"runs":0,"effect":"15m discovery radius","detail":"Records real Frontier landmarks from 15m instead of 9m. Does not unlock sealed archives.","category":6,"design":18},
    {"id":"weather_mesh","name":"WEATHER MESH","clue":"Woven from the drowned city's storm ribbons.","cost":23,"runs":1,"effect":"−25% environmental harm","detail":"Reduces damage from surges, spores, fire, current, sun and wind. Does not reduce opponent strikes.","category":6,"design":19},
    {"id":"airbrake","name":"SKYBRAKE WINGS","clue":"Two folded sails remember the White Meridian.","cost":29,"runs":2,"effect":"Controlled descent ≤5m/s","detail":"Limits ordinary downward falling speed. Hook movement remains unchanged; not immunity to falling.","category":6,"design":20},
    {"id":"phase_battery","name":"PHASE BATTERY","clue":"The two clocks click in opposing directions.","cost":26,"runs":1,"effect":"20% faster power reset","detail":"Accelerates the native cooldown between casts. Heat and charge still require their own timing.","category":7,"design":21},
    {"id":"heat_sink","name":"GLASS RADIATOR","clue":"The quiet glass exiles designed a cold sun.","cost":22,"runs":1,"effect":"35% faster Shear cooling","detail":"Cooling speed increases from 0.40 to 0.54 heat per second whenever Shear is released.","category":7,"design":22},
    {"id":"mass_coil","name":"MASS DAMPER","clue":"The sound of the harbour inside a shock mount.","cost":32,"runs":2,"effect":"60% stronger cargo damping","detail":"Stabilises held objects with stronger angular damping while preserving mass and collision. No extra damage.","category":7,"design":23},
    {"id":"lifeline_spool","name":"LIFELINE SPOOL","clue":"A bronze reel spun from the drowned maps.","cost":18,"runs":1,"requires":"southline:salt_exchange","effect":"50% less fall recovery harm","detail":"Returning from a Frontier fall costs 9 rather than 18 vitality. No invulnerability or teleport shortcut.","category":8,"design":24},
    {"id":"storm_boots","name":"STORM TREADS","clue":"Weighted plates cut from a storm bridge.","cost":24,"runs":1,"requires":"truth:tide","effect":"35% less environmental drift","detail":"Reduces flood and wind movement while retaining normal input and actual physics.","category":8,"design":25},
    {"id":"field_balm","name":"CULTIVATED BALM","clue":"The healers kept an entire garden in one vial.","cost":20,"runs":1,"requires":"southline:iris_court","effect":"+20% natural expedition recovery","detail":"Speeds native natural recovery in the Frontier and all echoes, after the usual delay.","category":8,"design":26},
    {"id":"live_carrier","name":"LIVE CURRENT CARRIER","clue":"The Storm Engineers packed a second battery into the first.","cost":25,"runs":2,"requires":"southline:iron_cistern","effect":"75-second live relay charge","detail":"Extends the Thunder Citadel charge window from 55s to 75s. Every relay must still be reached.","category":9,"design":27},
    {"id":"archive_lantern","name":"RECORD LANTERN","clue":"Its glass glows only toward a forgotten story.","cost":18,"runs":1,"requires":"southline:salt_exchange","effect":"Nearest unearned cultural record","detail":"Shows bearing and distance to a remaining Southline record. Never awards it automatically.","category":9,"design":28},
    {"id":"rite_link","name":"RESONANCE SPEAKER","clue":"A bronze throat tuned to the old ceremonies.","cost":26,"runs":2,"requires":"southline:rain_archive","effect":"25% wider ritual interaction range","detail":"Reach a ritual or seam from slightly farther away. Aiming, line of sight and prerequisites remain.","category":9,"design":29},
    {"id":"hook_governor","name":"HOOK GOVERNOR","clue":"A toothed escapement regulates the pull.","cost":23,"runs":1,"requires":"truth:clockwork","effect":"+15% Hook acceleration","detail":"Increases rope acceleration while preserving the native maximum speed and collision.","category":10,"design":30},
    {"id":"cargo_harness","name":"CARGO HARNESS","clue":"Three arms make room for the weight of a city.","cost":25,"runs":2,"requires":"truth:tide","effect":"Longer stable cargo distance","detail":"Adds 2m of held-object clearance and 5m before the native emergency release.","category":10,"design":31},
    {"id":"anchor_sole","name":"ANCHOR SOLES","clue":"Mineral pads follow the rhythm of your stride.","cost":18,"runs":1,"requires":"southline:glass_furnace","effect":"Faster ground movement response","detail":"Ground acceleration and braking rise from 23 to 29 m/s². Top speed stays unchanged.","category":10,"design":32},
    {"id":"seam_compass","name":"SEAM SEEKER","clue":"A double needle moves between possible futures.","cost":25,"runs":2,"requires":"truth:stormworks","effect":"Bearing to next accessible seam","detail":"Locates the nearest eligible, unclaimed parallel world. Locked worlds are never presented as open.","category":11,"design":33},
    {"id":"warden_crest","name":"WARDEN CREST","clue":"A shared oath in miniature, not a controlling chain.","cost":26,"runs":2,"requires":"truth:silva","effect":"+15% bonded companion damage","detail":"Makes earned Scout and Warden allies stronger in expedition combat; does not grant a companion.","category":11,"design":34},
    {"id":"oath_aegis","name":"LIVING ACCORD RELIC","clue":"Nine inscriptions encircle the bronze dawn.","cost":36,"runs":3,"requires":"truth:embervault","effect":"12% less new-weather harm","detail":"Reduces Southline and Chapter II environmental damage; does not reduce hostile attacks.","category":11,"design":35}
]
const CONTRACTS=["LIFT HEAVY CARGO","OPEN A VORTEX","SHATTER GLASS","COLLAPSE A STRUCTURE","USE THE HOOK"]
const FILE="user://vesper_vault.cfg"
const BACKUP="user://vesper_vault.bak"
const Data=preload("res://scripts/chronology_data.gd")
const Profile=preload("res://scripts/frontier_profile.gd")
const Map=preload("res://scripts/frontier_map.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
const Story=preload("res://scripts/frontier_story.gd")
var credits:=0
var runs:=0
var owned:Dictionary={}
var rewarded:Dictionary={}
var blocked:=false
var last_error:=OK
var latest_award:=0
func _valid_reward_keys()->Dictionary:
    var keys={}
    for d in Data.ALL_REALMS:keys["truth:"+d.id]=12
    for id in Profile.REALM_TOOL_REALMS:keys["tool:"+id]=8
    for id in ["tide","mirage","astral"]:keys["lore:"+id]=4
    for d in Map.POIS:
        if d.kind=="anomaly":keys["archive:"+d.id]=5
    for d in Map.SOUTHLINE_POIS:keys["southline:"+d.id]=6 if d.requires=="" else 10
    for d in Story.RELAYS:keys["array:"+d.id]=8
    for d in Enc.DEFS:keys["relic:"+d.id]=4
    return keys
func load_profile()->void:
    var c:=ConfigFile.new()
    var err=c.load(FILE)
    if err!=OK:
        c.clear();err=c.load(BACKUP)
    if err!=OK:return
    if int(c.get_value("vault","version",1))!=1:blocked=true;last_error=ERR_FILE_UNRECOGNIZED;return
    credits=clampi(int(c.get_value("vault","credits",0)),0,999999)
    runs=maxi(0,int(c.get_value("vault","runs",0)))
    owned.clear();rewarded.clear()
    var o=c.get_value("vault","owned",{})
    if o is Dictionary:
        for item in ITEMS:
            if o.get(item.id,false)==true:owned[item.id]=true
    var r=c.get_value("vault","rewarded",{})
    if r is Dictionary:
        for id in _valid_reward_keys():
            if r.get(id,false)==true:rewarded[id]=true
func persist()->Error:
    if blocked:last_error=ERR_FILE_UNRECOGNIZED;return last_error
    var c:=ConfigFile.new();c.set_value("vault","version",1);c.set_value("vault","credits",credits);c.set_value("vault","runs",runs);c.set_value("vault","owned",owned);c.set_value("vault","rewarded",rewarded)
    var tmp=FILE+".tmp";var err=c.save(tmp)
    if err!=OK:last_error=err;return err
    if FileAccess.file_exists(FILE):
        var previous=ConfigFile.new()
        if previous.load(FILE)==OK and int(previous.get_value("vault","version",1))==1 and previous.get_value("vault","owned",{}) is Dictionary:
            var backup_tmp=BACKUP+".tmp"
            err=DirAccess.copy_absolute(ProjectSettings.globalize_path(FILE),ProjectSettings.globalize_path(backup_tmp))
            if err!=OK:last_error=err;return err
            err=DirAccess.rename_absolute(ProjectSettings.globalize_path(backup_tmp),ProjectSettings.globalize_path(BACKUP))
            if err!=OK:last_error=err;return err
    err=DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(FILE));last_error=err;return err
func mastery()->int:
    var truths=0;var archives=0;var tools=0
    for key in rewarded:
        if key.begins_with("truth:"):truths+=1
        elif key.begins_with("archive:"):archives+=1
        elif key.begins_with("tool:"):tools+=1
    return clampi(floori((truths*2+archives+tools)/4.0),0,3)
func unlock_level()->int:return maxi(runs,mastery())
func contract_index()->int:return runs%CONTRACTS.size()
func earn(score:int,marks:Array,save_now:bool=false)->int:
    if blocked:return 0
    var reward=clampi(int(score/450),0,80)
    if score>=500:reward+=5
    if marks.size()>contract_index() and bool(marks[contract_index()]):reward+=8
    if owned.get("salvage",false) and score>=500:reward+=5
    var before=credits;var old_runs=runs
    credits=mini(999999,credits+reward);runs+=1
    if save_now and persist()!=OK:credits=before;runs=old_runs;return 0
    return credits-before
func earn_rift(reward:int,save_now:bool=false)->int:
    if blocked:return 0
    var total=maxi(0,reward)+(5 if owned.get("salvage",false) else 0)
    var before=credits;var old_runs=runs
    credits=mini(999999,credits+total);runs+=1
    if save_now and persist()!=OK:credits=before;runs=old_runs;return 0
    return credits-before
func reconcile_frontier(profile:RefCounted,save_now:bool)->int:
    # Profile completion is saved first. The vault ledger and currency are
    # committed together. Reopening the app replays only missing milestones.
    if blocked or profile==null:return 0
    var eligible={}
    for id in profile.realm_rewards:eligible["truth:"+id]=true
    for id in profile.realm_tools:eligible["tool:"+id]=true
    for id in profile.realm_lore:eligible["lore:"+id]=true
    for id in profile.anomalies:eligible["archive:"+id]=true
    for id in profile.southline_rewards:eligible["southline:"+id]=true
    for id in profile.relays:eligible["array:"+id]=true
    for id in profile.encounters:
        if profile.owned(id):eligible["relic:"+id]=true
    var keys=_valid_reward_keys()
    var before=credits;var old=rewarded.duplicate();var gained=0
    for k in eligible:
        if not keys.has(k) or rewarded.has(k):continue
        gained+=int(keys[k]);rewarded[k]=true
    if gained==0:return 0
    credits=mini(999999,credits+gained)
    if save_now and persist()!=OK:credits=before;rewarded=old;return 0
    latest_award=credits-before
    return latest_award
func requirement_met(item:Dictionary)->bool:
    var key=String(item.get("requires",""))
    return key.is_empty() or rewarded.has(key)
func purchase(id:String,save_now:bool=false)->bool:
    if blocked:return false
    for item in ITEMS:
        if item.id!=id:continue
        if owned.get(id,false) or unlock_level()<int(item.runs) or not requirement_met(item) or credits<int(item.cost):return false
        var old=credits
        credits-=int(item.cost);owned[item.id]=true
        if save_now and persist()!=OK:owned.erase(id);credits=old;return false
        return true
    return false
