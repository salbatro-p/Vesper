extends SceneTree
const D=preload("res://scripts/chronology_data.gd")
const R=preload("res://scripts/chronology_realms.gd")
const P=preload("res://scripts/chronology_population.gd")
func _initialize()->void:
 var rows=[]
 for d in D.REALMS:
  var c:Color=d.color;var loc=D.gate_pos(d)
  var info={"id":d.id,"name":d.name,"era":d.era,"color":[c.r,c.g,c.b],"req":d.req,"previous":d.get("previous",""),"x":loc.x,"z":loc.z,"lore":d.lore,"reward":d.reward,"truth":R.TESTIMONIES[d.id]}
  if P.CONTRACTS.has(d.id):
   var q=P.CONTRACTS[d.id]
   info["fieldwork"]={"key":q.key,"title":q.title,"story":q.story,"utility":q.utility}
  rows.append(info)
 var f=FileAccess.open("res://qa/p12a/ledger-data.json",FileAccess.WRITE);f.store_string(JSON.stringify(rows,"  "));f.close();quit()
