extends RefCounted
const Map=preload("res://scripts/frontier_map.gd")
const LEGACY_REALMS=[
 {"id":"clockwork","name":"THE UNWOUND CITY","era":"AGE IV / FRACTURED INDUSTRIAL TIME","x":156.0,"req":["signal_vault","echo_silo"],"order":[1,0,2],"color":Color(.28,.87,1),"sky":Color(.03,.10,.20),"fog":Color(.17,.32,.43),"reward":"CHRONOMETER / 15% MORE FRONTIER DAMAGE","lore":"The last machinists cut their city into seconds to survive the fall. Now the city's clocks collect the people who remain.","sites":[Vector2(-14,20),Vector2(15,32)],"symbols":["FIRST CHIME","SECOND CHIME"],"guardian":"THE ESCAPEMENT","slug":"frontier-detail-black-humanoid-robot","role":"sentinel","hp":150.0,"size":2.8,"damage":18.0,"speed":2.7,"reach":10.0,"windup":1.35,"witness":"rift-detail-factory-worker-character","witness_name":"THE LAST CLOCKKEEPER","witness_line":"Walk between the cyan lanes when they dim. Recover both clock chimes before reclaiming their guardian."},
 {"id":"verdant","name":"THE INVERTED ORCHARD","era":"AGE II / THE MEMORY CITIES","x":316.0,"req":["glass_grove","moon_archive"],"order":[2,0,1],"color":Color(.55,1,.64),"sky":Color(.025,.13,.14),"fog":Color(.19,.36,.24),"reward":"MEMORY SEED / +20 EXPEDITION VITALITY","lore":"A forest without seasons, where memories ripen into glass. The orchard cities hid from time beneath the roots of their own history.","sites":[Vector2(-16,14),Vector2(16,25),Vector2(-5,42)],"symbols":["SEED","ROOT","BLOOM"],"guardian":"THE ROOT WITHOUT A NAME","slug":"frontier-detail-minotaur-creature","role":"beast","hp":165.0,"size":3.1,"damage":21.0,"speed":4.3,"reach":3.0,"windup":.83,"witness":"rift-detail-female-elf-warrior","witness_name":"THE MEMORY GARDENER","witness_line":"Collect seed, root and bloom. The green tide follows the ground; use the open curves and keep away from the roaming spores."},
 {"id":"cairn","name":"THE SUNLESS CAIRN","era":"AGE ZERO / BEFORE RECORDED TIME","x":476.0,"req":["ash_observatory","hollow_cairn"],"order":[0,2,1],"color":Color(1,.53,.26),"sky":Color(.16,.035,.06),"fog":Color(.45,.20,.13),"reward":"CINDER HEART / 15% FASTER POWER RECOVERY","lore":"Before written names, stone giants carried the light between mountains. Their brightest sun shattered and the stones still remember its last heartbeat.","sites":[Vector2(-14,16),Vector2(14,36)],"symbols":["STONE OATH","FIRE OATH"],"guardian":"THE LAST SUNBEARER","slug":"frontier-detail-fantasy-giant-with-club","role":"giant","hp":280.0,"size":5.2,"damage":26.0,"speed":2.5,"reach":5.4,"windup":1.6,"witness":"rift-detail-fantasy-dwarf-king","witness_name":"THE OATH CARVER","witness_line":"The earth lights before it breaks. Take the two oaths and break the giant's guard; do not stand in the red fault."}
]
const EXTENDED_REALMS=[
 {"id":"tide","name":"THE DROWNED ATLAS","era":"AGE III / THE AMPHIBIOUS ARCHIVISTS","x":202.0,"req":["signal_vault","echo_silo"],"previous":"clockwork","order":[2,1,0],"gate_names":["EBB","STILL","FLOOD"],"color":Color(.22,.89,.85),"sky":Color(.025,.13,.19),"fog":Color(.12,.34,.36),"reward":"TIDE COMPASS / 25% FASTER NATURAL RECOVERY","lore":"In the drowned century, the cartographers preserved the voices of refugees in hydraulic vaults. The water has erased their land but not their routes. Open the old hydraulic crossings and carry their unbroken record.","sites":[Vector2(-11,23),Vector2(12,51)],"symbols":["LOWER LOCK","UPPER LOCK"],"witness":"rift-detail-factory-worker-character","witness_name":"THE LAST SOUNDING KEEPER","witness_line":"Two canal bridges are sealed. Turn the lock wheel on each near bank. The flood current carries anything below the walkway. Follow the brass survey marks to the final archive.","extent":Vector2(40,94),"terminal":Vector2(0,85),"style":"tide"},
 {"id":"mirage","name":"THE LIBRARY OF SECOND SUNS","era":"AGE V / THE GLASS EXILES","x":362.0,"req":["glass_grove","moon_archive"],"previous":"verdant","order":[1,2,0],"gate_names":["SHADOW","REFLECTION","LIGHT"],"color":Color(1,.76,.32),"sky":Color(.29,.14,.09),"fog":Color(.58,.36,.20),"reward":"PRISM CIPHER / 20% LESS SHEAR HEAT","lore":"The glass exiles refused to choose which remembered future was real. Their library holds three lenses that focus different versions of the same event. Restore the convergence without destroying the archive.","sites":[Vector2(-19,24),Vector2(18,44),Vector2(-16,65)],"symbols":["WESTERN LENS","EASTERN LENS","MERIDIAN LENS"],"witness":"rift-detail-female-elf-warrior","witness_name":"THE EXILED OPTICIAN","witness_line":"Each mirror has a receiver across from it. Turn the lens until its beam meets the receiver and the ring shines green. Three aligned lights unlock the chamber. The exposed sand is dangerous at noon.","extent":Vector2(43,103),"terminal":Vector2(0,94),"style":"mirage"},
 {"id":"astral","name":"THE WHITE MERIDIAN","era":"AGE VI / THE STELLAR CARTOGRAPHERS","x":522.0,"req":["ash_observatory","hollow_cairn"],"previous":"cairn","order":[0,1,2],"gate_names":["NADIR","HORIZON","ZENITH"],"color":Color(.69,.79,1),"sky":Color(.065,.075,.20),"fog":Color(.28,.36,.52),"reward":"MERIDIAN ANCHOR / 15% LESS ENVIRONMENTAL HARM","lore":"On the last mountain, the astronomers did not see stars. They saw the spaces between worlds become empty. Their records reveal the way the seam can make isolation itself into a prison.","sites":[Vector2(-6,26),Vector2(6,52),Vector2(-5,79)],"symbols":["LOW STAR","POLAR STAR","LAST STAR"],"witness":"rift-detail-fantasy-dwarf-king","witness_name":"THE SILENT ASTRONOMER","witness_line":"Calibrate each station in ascending order, then remain beside its pillar until the star fixes. If you leave during the reading, it resets. Wait behind stone windbreaks when the ridge begins to glow.","extent":Vector2(36,114),"terminal":Vector2(0,104),"style":"astral"}
]
# Keep core six explicit: existing Concord and legacy QA must remain valid.
const REALMS=LEGACY_REALMS+EXTENDED_REALMS
const SECOND_REALMS=[
 {"id":"stormworks","name":"THE THUNDER CITADEL","era":"AGE VII / THE STORM ENGINEERS","x":156.0,"gate_z":596.0,"req":["signal_vault","echo_silo"],"previous":"tide","southline_req":"iron_cistern","order":[1,2,0],"gate_names":["SPARK","CURRENT","GROUND"],"color":Color(.30,.84,1),"sky":Color(.06,.14,.24),"fog":Color(.22,.38,.52),"reward":"TEMPEST CORE / 15% FASTER FRONTIER RECOVERY","lore":"The storm engineers built a moving circuit between their floating cities. The fracture drained their grid. Carry a live charge from the generator to each relay before it fades; defend the final transmission.","sites":[Vector2(-8,24),Vector2(12,66),Vector2(-5,110)],"symbols":["CHARGE","RELAY A","RELAY B"],"witness":"rift-detail-factory-worker-character","witness_name":"ENGINEER NEREV","witness_line":"Take a charge at the first console. Deliver it to the next relay before the 55-second charge expires. Each relay renews the charge. The archive guardian watches the final court.","extent":Vector2(50,150),"terminal":Vector2(0,139),"style":"stormworks","chapter":2,"mechanic":"relay"},
 {"id":"silva","name":"THE FOREST OF TURNED SKIES","era":"AGE VIII / THE LIVING NOMADS","x":316.0,"gate_z":596.0,"req":["glass_grove","moon_archive"],"previous":"mirage","southline_req":"rain_archive","order":[2,0,1],"gate_names":["BLOOM","WIND","SEED"],"color":Color(.53,1,.68),"sky":Color(.045,.19,.17),"fog":Color(.24,.44,.34),"reward":"CANOPY HEART / +15 EXPEDITION VITALITY","lore":"The nomads used living arches to navigate eras. The forest remembers a route only when a traveler actually passes through its gates. The sentry was once its protector, now bound to a broken memory.","sites":[Vector2(-9,27),Vector2(10,74),Vector2(-6,119)],"symbols":["SEED ARCH","RAIN ARCH","CANOPY ARCH"],"witness":"rift-detail-female-elf-warrior","witness_name":"ROVAN THE WAYFINDER","witness_line":"Walk through the three living arches in order, from their marked entrance to their far side. Approaching a marker is not enough. Secure the canopy guardian at the end.","extent":Vector2(52,162),"terminal":Vector2(0,150),"style":"silva","chapter":2,"mechanic":"cross"},
 {"id":"embervault","name":"THE VAULT OF LAST OATHS","era":"AGE IX / THE BRONZE TITANS","x":476.0,"gate_z":596.0,"req":["ash_observatory","hollow_cairn"],"previous":"astral","southline_req":"sun_vault","order":[0,2,1],"gate_names":["BRONZE","OATH","DAWN"],"color":Color(1,.52,.23),"sky":Color(.21,.06,.075),"fog":Color(.47,.24,.14),"reward":"DAWN SIGIL / 10% MORE EXPEDITION POWER DAMAGE","lore":"The titans' last sanctuary is guarded by three war machines. They hold the seals of the old oath. Defeat each keeper, claim each seal, and return the records to the living world.","sites":[Vector2(-10,30),Vector2(10,79),Vector2(-7,128)],"symbols":["BRONZE SEAL","EMBER SEAL","DAWN SEAL"],"witness":"rift-detail-fantasy-dwarf-king","witness_name":"MASTER OF THE LAST OATH","witness_line":"The three seals are protected by real keepers. Face each one, collect its seal only after victory, then approach the archive. Listen for the vent warnings.","extent":Vector2(55,175),"terminal":Vector2(0,162),"style":"embervault","chapter":2,"mechanic":"guard"}
]
const ALL_REALMS=REALMS+SECOND_REALMS
static func gate_names(d:Dictionary)->Array:return d.get("gate_names",["PAST","PRESENT","FUTURE"])
static func eligible(d:Dictionary,anomalies:Dictionary,rewards:Dictionary,southline:Dictionary={},concord:String="")->bool:
 if d.is_empty():return false
 for id in d.req:
  if not anomalies.has(id):return false
 if d.has("southline_req"):
  if not southline.has(d.southline_req) or concord not in ["shelter","reunite","free"]:return false
  for core in REALMS:
   if not rewards.has(core.id):return false
 return not d.has("previous") or rewards.has(d.previous)
static func extent(id:String)->Vector2:return get_realm(id).get("extent",Vector2(29,59))
static func terminal(id:String)->Vector2:return get_realm(id).get("terminal",Vector2(0,50))
static func extended(id:String)->bool:return get_realm(id).has("style")
static func second(id:String)->bool:return get_realm(id).get("chapter",1)==2
# Original gates are recorded for historical comparisons only.
static func legacy_gate_pos(d:Dictionary)->Vector3:
 var x=float(d.x);var z=float(d.get("gate_z",Map.south_route_z(x)+8.0))
 return Map.world_point(x,z)
# Three physical districts side by side, connected by shared terrain, not
# teleports. All entrances face +Z and retain their own earned requirements.
static func gate_pos(d:Dictionary)->Vector3:
 var i=ALL_REALMS.find(d)
 if i<0:return Vector3.ZERO
 return Vector3([156.0,316.0,476.0][i%3],0.,[700.0,940.0,1180.0][i/3])
static func missing_requirements(d:Dictionary,anomalies:Dictionary,rewards:Dictionary,southline:Dictionary={},concord:String="")->Array[String]:
 var missing:Array[String]=[]
 for id in d.req:
  if not anomalies.has(id):missing.append(String(id).replace("_"," ").capitalize())
 if d.has("previous") and not rewards.has(d.previous):missing.append(get_realm(d.previous).name)
 if d.has("southline_req"):
  if not southline.has(d.southline_req):missing.append(String(d.southline_req).replace("_"," ").capitalize())
  if concord not in ["shelter","reunite","free"]:missing.append("Concord covenant")
  for core in REALMS:
   if not rewards.has(core.id) and not missing.has(core.name):missing.append(core.name)
 return missing
static func get_realm(id:String)->Dictionary:
 for d in ALL_REALMS:
  if d.id==id:return d
 return {}
