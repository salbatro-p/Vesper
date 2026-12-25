extends SceneTree
const P=preload("res://scripts/frontier_profile.gd")
const E=preload("res://scripts/frontier_encounters.gd")
const M=preload("res://scripts/frontier_map.gd")
var n:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,b:bool)->void:
 n+=1
 if b:passed+=1
 print(("PASS " if b else "FAIL ")+s)
func earned(p:RefCounted,id:String)->void:
 var d=E.get_def(id);p.defeat(id,M.world_point(d.x,d.z,.6),true);p.claim(id,true)
func run()->void:
 var p=P.new()
 earned(p,"null_scout");earned(p,"arc_keeper");ck("Scout bonded",p.bond(true))
 earned(p,"veil_hunter");ck("Warden requires Living Rune",not p.bond_warden(true))
 earned(p,"root_oracle");ck("Warden bond switches roster atomically",p.bond_warden(true) and p.warden_active and not p.scout_active)
 var q=P.new();q.load_profile();ck("both bonds persist but only Warden active",q.status("veil_hunter")=="bonded" and q.status("null_scout")=="bonded" and q.warden_active and not q.scout_active)
 ck("select scout recalls Warden",q.toggle_scout(true) and q.scout_active and not q.warden_active)
 ck("select Warden recalls Scout",q.toggle_warden(true) and q.warden_active and not q.scout_active)
 q.blocked=true;ck("failed persistence cannot switch roster",not q.toggle_scout(true) and q.warden_active and not q.scout_active)
 q.blocked=false;ck("Warden recall persists no active companion",q.toggle_warden(true) and not q.warden_active and not q.scout_active)
 var r=P.new();r.load_profile();ck("reload both bonded and recalled",r.status("veil_hunter")=="bonded" and r.status("null_scout")=="bonded" and not r.warden_active and not r.scout_active)
 print("COMPANION_PROFILE_GATE ",passed,"/",n)
 quit(n-passed)
