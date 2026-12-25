extends SceneTree
const P=preload("res://scripts/frontier_profile.gd")
const M=preload("res://scripts/frontier_map.gd")
var n:=0
var pass_count:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,b:bool)->void:
 n+=1
 if b:pass_count+=1
 print(("PASS " if b else "FAIL ")+s)
func run()->void:
 var story=ConfigFile.new();story.set_value("chapter","QA",true);story.save("user://vesper_chapter01.cfg")
 var old=FileAccess.get_sha256("user://vesper_chapter01.cfg")
 var p=P.new();var point=M.world_point(117,91,.6)
 ck("reject unknown encounter and invalid coordinate",not p.defeat("bad",point,true) and not p.defeat("null_scout",Vector3.INF,true))
 ck("first defeat persists pending",p.defeat("null_scout",point,true))
 ck("no duplicate unique defeat",not p.defeat("null_scout",point,true))
 var q=P.new();q.load_profile()
 ck("independent pending state and exact pickup coordinates",q.status("null_scout")=="pending" and q.encounters.null_scout.point==point)
 ck("claim is atomic and idempotent",q.claim("null_scout",true) and not q.claim("null_scout",true))
 ck("missing second relic denies bond",not q.bond(true))
 ck("keeper defeat and claim persist",q.defeat("arc_keeper",M.world_point(161,101,.6),true) and q.claim("arc_keeper",true))
 ck("bond requires both relics, activates once",q.bond(true) and not q.bond(true) and q.scout_active)
 var r=P.new();r.load_profile()
 ck("reload has both owned relics and active scout",r.owned("arc_keeper") and r.status("null_scout")=="bonded" and r.scout_active)
 ck("recall persists",r.toggle_scout(true) and not r.scout_active)
 var s=P.new();s.load_profile()
 ck("reload retains recall without duplicate bond",not s.scout_active and s.status("null_scout")=="bonded" and not s.bond(true))
 s.blocked=true
 ck("failed persistence rolls back claim/defeat",not s.defeat("veil_hunter",M.world_point(269,94,.6),true) and s.status("veil_hunter").is_empty())
 ck("failed persistence rolls back recall",not s.toggle_scout(true) and not s.scout_active)
 ck("original chapter save byte-identical",FileAccess.get_sha256("user://vesper_chapter01.cfg")==old)
 print("RELIC_PROFILE_GATE ",pass_count,"/",n)
 quit(n-pass_count)
