extends SceneTree
## The original Echo Forge assertion also required obsolete catalog totals.
## Preserve that historic assertion; verify its retention invariant separately.
## Expected IDs and category indices from canonical P14 f83f150's vault.gd.
const Vault = preload("res://scripts/vault.gd")
const ORIGINAL = {
 "lattice":0, "prism":0, "arc":0, "coil":1, "stride":1, "spring":1,
 "aegis":2, "anchorplate":2, "reserve":2, "lens":3, "compass":3, "reach":3,
 "medic":4, "guardian":4, "salvage":4, "cipher":5, "chronicle":5, "ember":5
}
const ORIGINAL_CATEGORIES = ["POWER","TRAVERSAL","DEFENCE","DISCOVERY","SUPPORT","RELICS"]
var passed := 0
var checks := 0
func _initialize() -> void:
 call_deferred("run")
func ck(label: String, ok: bool) -> void:
 checks += 1
 if ok:
  passed += 1
 print(("PASS " if ok else "FAIL ") + label)
func run() -> void:
 var counts := {}
 var mapped := {}
 for item in Vault.ITEMS:
  counts[item.id] = int(counts.get(item.id,0)) + 1
  mapped[item.id] = item.category
 for id in ORIGINAL:
  ck("original item retained once: " + id, counts.get(id,0) == 1 and mapped.get(id,-1) == ORIGINAL[id])
 ck("original categories retained in order", Vault.CATEGORIES.slice(0,6) == ORIGINAL_CATEGORIES)
 ck("original six categories have exactly eighteen entries", Vault.ITEMS.filter(func(i): return i.category < 6).size() == 18)
 ck("current catalog count (separate contract)", Vault.ITEMS.size() == 36 and counts.size() == 36)
 ck("current category count (separate contract)", Vault.CATEGORIES.size() == 12)
 print("P20_LEGACY_CATALOG ", passed, "/", checks)
 quit(checks-passed)
