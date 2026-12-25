extends SceneTree
const P=preload("res://scripts/frontier_profile.gd")
const Enc=preload("res://scripts/frontier_encounters.gd")
const M=preload("res://scripts/frontier_map.gd")
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,b:bool)->void:
 n+=1
 if b:passed+=1
 print(("PASS " if b else "FAIL ")+s)
func earned(p:RefCounted,id:String)->void:
 var d=Enc.get_def(id);p.defeat(id,M.world_point(d.x,d.z,.6),true);p.claim(id,true)
func run()->void:
 var c=ConfigFile.new();c.set_value("chapter","QA",true);c.save("user://vesper_chapter01.cfg")
 var sha=FileAccess.get_sha256("user://vesper_chapter01.cfg")
 var p=P.new()
 ck("no array without earned relic",not p.sync_relay("ion_relay",true))
 ck("known log persists once and unknown rejected",p.read_record("lab_record",true) and not p.read_record("lab_record",true) and not p.read_record("bad",true))
 earned(p,"root_oracle");earned(p,"crown_titan")
 ck("Veil can sync first, Crown cannot skip two arrays",p.sync_relay("grove_relay",true) and not p.sync_relay("cinder_relay",true))
 earned(p,"arc_keeper");ck("Ion sync once",p.sync_relay("ion_relay",true) and not p.sync_relay("ion_relay",true))
 var q=P.new();q.load_profile()
 ck("independent reload preserves both arrays and record",q.relays.size()==2 and q.records.has("lab_record") and not q.expedition_complete)
 q.blocked=true;ck("failed persist rolls back final completion",not q.sync_relay("cinder_relay",true) and q.relays.size()==2 and not q.expedition_complete)
 q.blocked=false;ck("Crown unlocks finale exactly once",q.sync_relay("cinder_relay",true) and q.expedition_complete and not q.sync_relay("cinder_relay",true))
 var r=P.new();r.load_profile();ck("reload derives completed state from valid relics/arrays",r.expedition_complete and r.relays.size()==3)
 ck("original Chapter save unchanged",FileAccess.get_sha256("user://vesper_chapter01.cfg")==sha)
 print("MISSION_PROFILE_GATE ",passed,"/",n)
 quit(n-passed)
