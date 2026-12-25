extends SceneTree
## Test on isolated XDG data only. Never use the owner's profile.
const Profile=preload("res://scripts/frontier_profile.gd")
var n:=0;var passed:=0
func _initialize()->void:call_deferred("run")
func ck(s:String,v:bool)->void:
    n+=1
    if v:passed+=1
    print(("PASS " if v else "FAIL ")+s)
func run()->void:
    var story=ConfigFile.new();story.set_value("chapter","relays",[true,false,true]);story.save("user://vesper_chapter01.cfg")
    var old=FileAccess.get_sha256("user://vesper_chapter01.cfg")
    var p=Profile.new()
    ck("empty new profile",p.discovered.is_empty())
    ck("known discovery registers once",p.discover("storm_heart",0) and not p.discover("storm_heart",0))
    ck("invalid ID refused",not p.discover("arbitrary_cheat_id",1))
    ck("atomic first persist",p.persist()==OK)
    var fresh=Profile.new();fresh.load_profile()
    ck("fresh object reloads discovery",fresh.discovered.has("storm_heart") and fresh.visits.has(0))
    fresh.discover("root_shrine",1);ck("second atomic persist and retained backup",fresh.persist()==OK and FileAccess.file_exists(Profile.BACKUP))
    var q=Profile.new();q.load_profile();ck("both discovered POIs retained",q.discovered.size()==2 and q.visits.size()==2)
    ck("original story save unchanged",FileAccess.get_sha256("user://vesper_chapter01.cfg")==old)
    var file=FileAccess.open(Profile.FILE,FileAccess.WRITE);file.store_string("intentionally malformed QA save");file.close()
    var fallback=Profile.new();fallback.load_profile();ck("backup recovers last known valid state",fallback.discovered.has("storm_heart") and not fallback.discovered.has("root_shrine"))
    print("FRONTIER_PROFILE_GATE ",passed,"/",n)
    quit(n-passed)
