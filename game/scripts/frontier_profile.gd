extends RefCounted
## Separate versioned expedition save. Story, Vault and user saves are never rewritten.
## Known discovery IDs only; atomic temporary write and backup retained.
const Map=preload("res://scripts/frontier_map.gd")
const Story=preload("res://scripts/frontier_story.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
const FILE="user://vesper_frontier.cfg"
const BACKUP="user://vesper_frontier.bak"
var discovered:Dictionary={}
var visits:Dictionary={}
var last_error:=OK
var blocked:=false
var encounters:Dictionary={}
var scout_active:=false
var warden_active:=false
var relays:Dictionary={}
var records:Dictionary={}
var expedition_complete:=false
var anomalies:Dictionary={}
const Chronology=preload("res://scripts/chronology_data.gd")
var realm_rewards:Dictionary={}
const REALM_TOOL_REALMS={"sounding_coil":"tide","beam_collimator":"mirage","ridge_harness":"astral"}
var realm_tools:Dictionary={}
var realm_lore:Dictionary={}
# Civic knowledge and finite earned hospitality. No realm or power unlock.
var market_lore:Dictionary={}
var market_services:Dictionary={}
func record_market_lore(id:String,save:bool)->bool:
    if Chronology.get_realm(id).is_empty() or market_lore.has(id):return false
    market_lore[id]=true
    if save and persist()!=OK:market_lore.erase(id);return false
    return true
func redeem_market_service(id:String,save:bool)->bool:
    if Chronology.get_realm(id).is_empty() or not realm_rewards.has(id) or market_services.has(id):return false
    market_services[id]=true
    if save and persist()!=OK:market_services.erase(id);return false
    return true
func record_realm_lore(id:String,save:bool)->bool:
    if not id in ["tide","mirage","astral"] or realm_lore.has(id) or not Chronology.eligible(Chronology.get_realm(id),anomalies,realm_rewards):return false
    realm_lore[id]=true
    if save and persist()!=OK:realm_lore.erase(id);return false
    return true
func has_realm_tool(id:String)->bool:return realm_tools.get(id,false)==true
func grant_realm_tool(id:String,save:bool)->bool:
    if not REALM_TOOL_REALMS.has(id) or has_realm_tool(id) or not Chronology.eligible(Chronology.get_realm(REALM_TOOL_REALMS[id]),anomalies,realm_rewards):return false
    realm_tools[id]=true
    if save and persist()!=OK:realm_tools.erase(id);return false
    return true
var southline_rewards:Dictionary={}
func complete_southline(id:String,save:bool)->bool:
    if southline_rewards.has(id):return false
    for d in Map.SOUTHLINE_POIS:
        if d.id!=id:continue
        if d.requires!="" and not southline_rewards.has(d.requires):return false
        southline_rewards[id]=true
        if save and persist()!=OK:southline_rewards.erase(id);return false
        return true
    return false
func southline_complete()->bool:return southline_rewards.size()==Map.SOUTHLINE_POIS.size()
var concord:=""
func all_realm_truths()->bool:
    for d in Chronology.REALMS:
        if not realm_rewards.has(d.id):return false
    return not Chronology.REALMS.is_empty()
func world_story_complete()->bool:
    return all_realm_truths() and concord in ["shelter","reunite","free"]
func select_concord(id:String,save:bool)->bool:
    if id not in ["shelter","reunite","free"] or not all_realm_truths():return false
    var old=concord;concord=id
    if save and persist()!=OK:concord=old;return false
    return true
func chapter_two_complete()->bool:
    if not world_story_complete() or not southline_complete():return false
    for d in Chronology.SECOND_REALMS:
        if not realm_rewards.has(d.id):return false
    return true
func complete_realm(id:String,save:bool)->bool:
    var d=Chronology.get_realm(id)
    if d.is_empty() or realm_rewards.has(id) or not Chronology.eligible(d,anomalies,realm_rewards,southline_rewards,concord):return false
    realm_rewards[id]=true
    if save and persist()!=OK:realm_rewards.erase(id);return false
    return true
func complete_anomaly(id:String,save:bool)->bool:
    var valid=false
    for poi in Map.POIS:
        if poi.id==id and poi.kind=="anomaly":valid=true;break
    if not valid or anomalies.has(id):return false
    anomalies[id]=true
    if save and persist()!=OK:anomalies.erase(id);return false
    return true
func relay_ready(id:String)->bool:
    var d=Story.relay(id)
    if d.is_empty() or relays.has(id) or not owned(d.require):return false
    return id!="cinder_relay" or (relays.has("ion_relay") and relays.has("grove_relay"))
func sync_relay(id:String,save:bool)->bool:
    if not relay_ready(id):return false
    var before=relays.duplicate()
    var old_complete=expedition_complete
    relays[id]=true
    expedition_complete=relays.size()==3
    if save and persist()!=OK:relays=before;expedition_complete=old_complete;return false
    return true
func read_record(id:String,save:bool)->bool:
    if Story.record(id).is_empty() or records.has(id):return false
    records[id]=true
    if save and persist()!=OK:records.erase(id);return false
    return true
func status(id:String)->String:return str(encounters.get(id,{}).get("status",""))
func owned(id:String)->bool:return status(id)=="claimed" or status(id)=="bonded"
func defeat(id:String,pos:Vector3,save:bool)->bool:
    if Enc.get_def(id).is_empty() or encounters.has(id) or not pos.is_finite() or not Map.contains(pos.x,pos.z):return false
    var before=encounters.duplicate(true)
    encounters[id]={"status":"pending","point":pos}
    if save and persist()!=OK:encounters=before;return false
    return true
func claim(id:String,save:bool)->bool:
    if status(id)!="pending":return false
    var before=encounters.duplicate(true)
    encounters[id].status="claimed"
    if save and persist()!=OK:encounters=before;return false
    return true
func bond(save:bool)->bool:
    if status("null_scout")!="claimed" or not owned("arc_keeper"):return false
    var previous_warden=warden_active
    encounters.null_scout.status="bonded";scout_active=true;warden_active=false
    if save and persist()!=OK:encounters.null_scout.status="claimed";scout_active=false;warden_active=previous_warden;return false
    return true
func toggle_scout(save:bool)->bool:
    if status("null_scout")!="bonded":return false
    var previous_warden=warden_active
    scout_active=not scout_active
    if scout_active:warden_active=false
    if save and persist()!=OK:scout_active=not scout_active;warden_active=previous_warden;return false
    return true
func bond_warden(save:bool)->bool:
    if status("veil_hunter")!="claimed" or not owned("root_oracle"):return false
    var old_scout=scout_active
    encounters.veil_hunter.status="bonded";warden_active=true;scout_active=false
    if save and persist()!=OK:encounters.veil_hunter.status="claimed";warden_active=false;scout_active=old_scout;return false
    return true
func toggle_warden(save:bool)->bool:
    if status("veil_hunter")!="bonded":return false
    var old_scout=scout_active
    warden_active=not warden_active
    if warden_active:scout_active=false
    if save and persist()!=OK:warden_active=not warden_active;scout_active=old_scout;return false
    return true
func _valid_id(id:String)->bool:
    for poi in Map.POIS:
        if poi.id==id:return true
    return false
func load_profile()->void:
    var cfg=ConfigFile.new()
    var err=cfg.load(FILE)
    if err==OK and cfg.has_section_key("frontier","version") and int(cfg.get_value("frontier","version"))!=1:
        blocked=true;last_error=ERR_FILE_UNRECOGNIZED;return
    if err!=OK or not cfg.has_section_key("frontier","version") or not cfg.has_section_key("frontier","discovered") or not cfg.get_value("frontier","discovered") is Dictionary:
        cfg.clear();err=cfg.load(BACKUP)
    if err!=OK or int(cfg.get_value("frontier","version",0))!=1:return
    var source=cfg.get_value("frontier","discovered",{})
    discovered.clear();visits.clear()
    if source is Dictionary:
        for key in source:
            if _valid_id(str(key)) and bool(source[key]):
                discovered[str(key)]=true
                for poi in Map.POIS:
                    if poi.id==str(key):visits[int(poi.region)]=true
    encounters.clear()
    var ledger=cfg.get_value("frontier","encounters",{})
    if ledger is Dictionary:
        for id in ledger:
            if Enc.get_def(str(id)).is_empty() or not ledger[id] is Dictionary:continue
            var e=ledger[id];var pos=e.get("point")
            if not pos is Vector3 or not pos.is_finite() or not Map.contains(pos.x,pos.z):continue
            var state=str(e.get("status",""))
            if state not in ["pending","claimed","bonded"] or (state=="bonded" and str(id) not in ["null_scout","veil_hunter"]):continue
            encounters[str(id)]={"status":state,"point":pos}
    scout_active=bool(cfg.get_value("frontier","scout_active",false)) and status("null_scout")=="bonded"
    warden_active=bool(cfg.get_value("frontier","warden_active",false)) and status("veil_hunter")=="bonded" and not scout_active
    relays.clear();records.clear();anomalies.clear()
    var saved_anomalies=cfg.get_value("frontier","anomalies",{})
    if saved_anomalies is Dictionary:
        for poi in Map.POIS:
            if poi.kind=="anomaly" and saved_anomalies.get(poi.id,false)==true:anomalies[poi.id]=true
    realm_rewards.clear()
    var saved_realms=cfg.get_value("frontier","realm_rewards",{})
    if saved_realms is Dictionary:
        for d in Chronology.REALMS:
            if saved_realms.get(d.id,false)==true and Chronology.eligible(d,anomalies,realm_rewards):realm_rewards[d.id]=true
    realm_tools.clear()
    var saved_tools=cfg.get_value("frontier","realm_tools",{})
    if saved_tools is Dictionary:
        for id in REALM_TOOL_REALMS:
            if saved_tools.get(id,false)==true and Chronology.eligible(Chronology.get_realm(REALM_TOOL_REALMS[id]),anomalies,realm_rewards):realm_tools[id]=true
    realm_lore.clear()
    var saved_lore=cfg.get_value("frontier","realm_lore",{})
    if saved_lore is Dictionary:
        for id in ["tide","mirage","astral"]:
            if saved_lore.get(id,false)==true and Chronology.eligible(Chronology.get_realm(id),anomalies,realm_rewards):realm_lore[id]=true
    southline_rewards.clear()
    var saved_southline=cfg.get_value("frontier","southline_rewards",{})
    if saved_southline is Dictionary:
        for d in Map.SOUTHLINE_POIS:
            if saved_southline.get(d.id,false)==true and (d.requires=="" or southline_rewards.has(d.requires)):southline_rewards[d.id]=true
    concord=""
    var saved_concord=str(cfg.get_value("frontier","concord",""))
    if saved_concord in ["shelter","reunite","free"] and realm_rewards.has("clockwork") and realm_rewards.has("verdant") and realm_rewards.has("cairn"):concord=saved_concord
    # Second-act records are validated only after the core truths, Southline
    # prerequisites and original Concord have been independently recovered.
    if saved_realms is Dictionary:
        for d in Chronology.SECOND_REALMS:
            if saved_realms.get(d.id,false)==true and Chronology.eligible(d,anomalies,realm_rewards,southline_rewards,concord):realm_rewards[d.id]=true
    market_lore.clear();market_services.clear()
    var saved_civic=cfg.get_value("frontier","market_lore",{})
    var saved_service=cfg.get_value("frontier","market_services",{})
    for d in Chronology.ALL_REALMS:
        if saved_civic is Dictionary and saved_civic.get(d.id,false)==true:market_lore[d.id]=true
        if saved_service is Dictionary and saved_service.get(d.id,false)==true and realm_rewards.has(d.id):market_services[d.id]=true
    var saved_relays=cfg.get_value("frontier","relays",{})
    if saved_relays is Dictionary:
        for d in Story.RELAYS:
            if bool(saved_relays.get(d.id,false)) and relay_ready(d.id):relays[d.id]=true
    expedition_complete=relays.size()==3
    var saved_records=cfg.get_value("frontier","records",{})
    if saved_records is Dictionary:
        for d in Story.LOGS:
            if bool(saved_records.get(d.id,false)):records[d.id]=true
func discover(id:String,region:int)->bool:
    if not _valid_id(id) or discovered.get(id,false):return false
    discovered[id]=true;visits[clampi(region,0,2)]=true;return true
func persist()->Error:
    if blocked:return ERR_FILE_UNRECOGNIZED
    var cfg=ConfigFile.new();cfg.set_value("frontier","version",1);cfg.set_value("frontier","discovered",discovered)
    cfg.set_value("frontier","encounters",encounters);cfg.set_value("frontier","scout_active",scout_active);cfg.set_value("frontier","warden_active",warden_active)
    cfg.set_value("frontier","concord",concord);cfg.set_value("frontier","realm_rewards",realm_rewards);cfg.set_value("frontier","realm_tools",realm_tools);cfg.set_value("frontier","realm_lore",realm_lore);cfg.set_value("frontier","anomalies",anomalies);cfg.set_value("frontier","relays",relays);cfg.set_value("frontier","records",records)
    cfg.set_value("frontier","southline_rewards",southline_rewards)
    cfg.set_value("frontier","market_lore",market_lore);cfg.set_value("frontier","market_services",market_services)
    var tmp=FILE+".tmp";var err=cfg.save(tmp)
    if err!=OK:last_error=err;return err
    if FileAccess.file_exists(FILE):
        var current=ConfigFile.new()
        if current.load(FILE)==OK and int(current.get_value("frontier","version",0))==1 and current.get_value("frontier","discovered",null) is Dictionary:
            var backup_tmp=BACKUP+".tmp"
            err=DirAccess.copy_absolute(ProjectSettings.globalize_path(FILE),ProjectSettings.globalize_path(backup_tmp))
            if err!=OK:last_error=err;return err
            err=DirAccess.rename_absolute(ProjectSettings.globalize_path(backup_tmp),ProjectSettings.globalize_path(BACKUP))
            if err!=OK:last_error=err;return err
    err=DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(FILE))
    last_error=err;return err
