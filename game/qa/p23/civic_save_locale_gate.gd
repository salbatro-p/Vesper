extends SceneTree
## Explicit migration fixture. Uses only an isolated QA user:// directory.
const Profile=preload("res://scripts/frontier_profile.gd")
const Data=preload("res://scripts/chronology_data.gd")
const Culture=preload("res://scripts/chronology_market_data.gd")
const Locale=preload("res://scripts/vesper_locale.gd")
var n:=0
var passed:=0
func _initialize():call_deferred("run")
func ck(s:String,v:bool)->void:
 n+=1
 if v:passed+=1
 print(("PASS " if v else "FAIL ")+s)
func run()->void:
 if FileAccess.file_exists(Profile.FILE) or FileAccess.file_exists(Locale.FILE):
  print("FAIL expected new isolated profile");quit(2);return
 var cfg=ConfigFile.new()
 cfg.set_value("frontier","version",1);cfg.set_value("frontier","discovered",{})
 cfg.set_value("frontier","anomalies",{"signal_vault":true,"echo_silo":true});cfg.set_value("frontier","realm_rewards",{"clockwork":true})
 ck("old format without market fields written",cfg.save(Profile.FILE)==OK)
 var p=Profile.new();p.load_profile()
 ck("old realm reward preserved and civic ledger empty",p.realm_rewards.has("clockwork") and p.market_lore.is_empty() and p.market_services.is_empty())
 ck("unearned hospitality cannot be consumed",not p.redeem_market_service("cairn",true))
 ck("unknown district rejects lore and service",not p.record_market_lore("fake_id",true) and not p.redeem_market_service("fake_id",true))
 ck("valid local account persists",p.record_market_lore("mirage",true) and not p.record_market_lore("mirage",true))
 ck("earned hospitality persists exactly once",p.redeem_market_service("clockwork",true) and not p.redeem_market_service("clockwork",true))
 var read=Profile.new();read.load_profile()
 ck("roundtrip preserves prior truth and new records",read.realm_rewards==p.realm_rewards and read.market_lore==p.market_lore and read.market_services==p.market_services)
 cfg.load(Profile.FILE);cfg.set_value("frontier","market_lore",{"mirage":true,"fake_id":true});cfg.set_value("frontier","market_services",{"clockwork":true,"cairn":true,"fake_id":true});cfg.save(Profile.FILE)
 read.load_profile()
 ck("malformed civic IDs and unearned service filtered",read.market_lore.size()==1 and read.market_lore.has("mirage") and read.market_services.size()==1 and read.market_services.has("clockwork"))
 var loc=Locale.new();ck("Arabic preference saves",loc.set_language("ar"))
 for id in Culture.CULTURES:
  var c=Culture.get_culture(id)
  var valid=true
  for key in ["title","merchant","citizen","guard","service","lore","hint"]:
   if loc.text(c[key])!=c["ar_"+key] or loc.text(c[key])==c[key]:valid=false
  ck(id+" all seven authored texts Arabic",valid)
 ck("dynamic earned restoration amount localized",loc.text("HOSPITALITY / +35 VITALITY")!="HOSPITALITY / +35 VITALITY" and loc.text("HOSPITALITY / +35 VITALITY").contains("35"))
 ck("saved Arabic reload",Locale.new().is_arabic())
 ck("English returns original data",loc.set_language("en") and loc.text(Culture.CULTURES.mirage.lore)==Culture.CULTURES.mirage.lore)
 print("P23_CIVIC_SAVE_LOCALE ",passed,"/",n)
 quit(n-passed)
