extends RefCounted
## Required historical relay arc. Freedom of travel remains; progression has a tangible
## final reward, and logs tell why the three regions lost contact.
const RELAYS=[
 {"id":"ion_relay","name":"NULL ARRAY","x":220.0,"z":84.5,"region":0,"require":"arc_keeper","require_name":"Arc Insulator","line":"The insulator quiets the broken frequency. The Foundry was never supposed to awaken without a keeper."},
 {"id":"grove_relay","name":"VEIL ARRAY","x":379.0,"z":84.0,"region":1,"require":"root_oracle","require_name":"Living Rune","line":"The rune translates the forest's signal. It is not a warning. It is a record of the people who built the Crown."},
 {"id":"cinder_relay","name":"CROWN ARRAY","x":540.0,"z":83.2,"region":2,"require":"crown_titan","require_name":"Crown Sigil","line":"The Titan was guarding a promise, not a throne. Signal Zero is restored. The frontier is yours to explore."}
]
const LOGS=[
 {"id":"lab_record","name":"01 / THE NULL PROTOCOL","site":"sundered_lab","x":188.2,"z":30.45,"line":"We built the Nulls to protect workers during the storm. The order to silence all witnesses was not ours."},
 {"id":"root_record","name":"02 / THE VEIL CHOIR","site":"root_shrine","x":334.0,"z":31.6,"line":"The Veil learned to listen to the machines. When the network failed, the forest kept their memories alive."},
 {"id":"crown_record","name":"03 / THE LAST GUARDIAN","site":"giant_court","x":503.0,"z":36.5,"line":"The Titan was left with the only key to the Crown. It kept its oath long after the builders disappeared."}
]
static func relay(id:String)->Dictionary:
 for d in RELAYS:
  if d.id==id:return d
 return {}
static func record(id:String)->Dictionary:
 for d in LOGS:
  if d.id==id:return d
 return {}
