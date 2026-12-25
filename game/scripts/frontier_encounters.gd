extends RefCounted
## Authored encounter definitions. Each unique core has its own gameplay utility.
const DEFS=[
 {"id":"null_scout","name":"NULL SCOUT","region":0,"x":117.0,"z":91.0,"role":"sentinel","slug":"frontier-detail-black-humanoid-robot","height":2.05,"width":1.08,"hp":105.0,"speed":3.5,"reach":9.0,"damage":13.0,"windup":1.0,"radius":4.0,"loot":"Scout Core","effect":"Bond an autonomous scout"},
 {"id":"arc_keeper","name":"ARC KEEPER","region":0,"x":161.0,"z":101.0,"role":"sentinel","slug":"frontier-detail-black-humanoid-robot","height":2.38,"width":1.25,"hp":150.0,"speed":2.6,"reach":10.0,"damage":19.0,"windup":1.25,"radius":3.0,"loot":"Arc Insulator","effect":"25% less environmental hazard damage"},
 {"id":"lab_remnant","name":"LAB REMNANT","region":0,"x":189.0,"z":62.0,"role":"raider","slug":"rift-Skeleton_Rogue","height":1.9,"width":1.0,"hp":95.0,"speed":4.4,"reach":2.0,"damage":16.0,"windup":.55,"radius":6.0,"loot":"Relay Cell","effect":"Faster recovery after combat"},
 {"id":"veil_hunter","name":"VEIL HUNTER","region":1,"x":269.0,"z":94.0,"role":"beast","slug":"frontier-detail-minotaur-creature","height":2.60,"width":1.70,"hp":150.0,"speed":4.15,"reach":2.8,"damage":22.0,"windup":.72,"radius":6.5,"loot":"Verdant Heart","effect":"+20 HP / Veil Warden bond"},
 {"id":"root_oracle","name":"ROOT ORACLE","region":1,"x":321.0,"z":60.0,"role":"mage","slug":"rift-Skeleton_Mage","height":2.05,"width":1.15,"hp":130.0,"speed":2.5,"reach":9.5,"damage":18.0,"windup":1.14,"radius":4.0,"loot":"Living Rune","effect":"Boost Scout / Warden bond"},
 {"id":"veil_watcher","name":"VEIL WATCHER","region":1,"x":358.0,"z":98.0,"role":"beast","slug":"frontier-detail-minotaur-creature","height":2.80,"width":1.8,"hp":175.0,"speed":4.5,"reach":3.2,"damage":24.0,"windup":.73,"radius":5.0,"loot":"Spore Lens","effect":"Extend safe recovery rate"},
 {"id":"crown_shade","name":"CROWN SHADE","region":2,"x":427.0,"z":99.0,"role":"raider","slug":"rift-Skeleton_Warrior","height":2.3,"width":1.35,"hp":160.0,"speed":3.8,"reach":2.75,"damage":23.0,"windup":.75,"radius":5.0,"loot":"Ash Plate","effect":"10% less expedition combat damage"},
 {"id":"crown_oracle","name":"ASH HERALD","region":2,"x":473.0,"z":65.0,"role":"mage","slug":"rift-Skeleton_Mage","height":2.4,"width":1.4,"hp":170.0,"speed":3.0,"reach":11.0,"damage":23.0,"windup":1.25,"radius":4.0,"loot":"Ember Fragment","effect":"10% additional expedition power damage"},
 {"id":"crown_titan","name":"THE HOLLOW TITAN","region":2,"x":505.0,"z":68.0,"role":"giant","slug":"frontier-detail-fantasy-giant-with-club","height":5.0,"width":2.55,"hp":390.0,"speed":2.25,"reach":5.3,"damage":34.0,"windup":1.45,"radius":3.5,"loot":"Crown Sigil","effect":"+35 maximum expedition health"}
]
static func get_def(id:String)->Dictionary:
 for d in DEFS:
  if d.id==id:return d
 return {}

# Surviving expedition witnesses: independent people, not loot or collectible property.
const WITNESSES=[
 {"id":"keeper_lyra","name":"LYRA / VEIL WARDEN","region":0,"x":100.0,"z":75.0,"role":"elf","slug":"rift-detail-female-elf-warrior","height":1.95,"width":1.06,"hp":105.0,"speed":3.8,"reach":1.5,"damage":0.0,"windup":.6,"radius":1.8,"dialogue":"The Null Scout is a machine, not an enemy by nature. Recover its core and an insulator to restore it at the switchyard."},
 {"id":"keeper_brann","name":"BRANN / STONEKEEPER","region":1,"x":245.0,"z":74.0,"role":"dwarf","slug":"rift-detail-fantasy-dwarf-king","height":1.4,"width":1.1,"hp":145.0,"speed":2.9,"reach":1.5,"damage":0.0,"windup":.6,"radius":1.6,"dialogue":"The forest charges before it strikes. Break sight with stone, don't sprint straight into the horned guardian."},
 {"id":"keeper_idris","name":"IDRIS / LAST SURVEYOR","region":2,"x":410.0,"z":74.0,"role":"civilian","slug":"rift-detail-factory-worker-character","height":1.78,"width":1.0,"hp":80.0,"speed":3.4,"reach":1.5,"damage":0.0,"windup":.6,"radius":1.7,"dialogue":"The Crown Titan guards the last relay. Its shield breaks, but a Tether cannot lift it. Keep moving when the earth glows."},
 {"id":"saltwright_nara","name":"NARA / SALTWRIGHT","region":0,"x":149.0,"z":378.0,"role":"civilian","slug":"rift-detail-factory-worker-character","height":1.78,"width":1.0,"hp":80.0,"speed":3.1,"reach":1.5,"damage":0.0,"windup":.6,"radius":1.5,"dialogue":"The old Exchange kept a ledger of every storm. Watch the brass ring, then sync twice on different clear beats. That opens the cistern record."},
 {"id":"iris_healer","name":"SEREN / IRIS HEALER","region":1,"x":309.0,"z":391.0,"role":"elf","slug":"rift-detail-female-elf-warrior","height":1.95,"width":1.06,"hp":105.0,"speed":3.3,"reach":1.5,"damage":0.0,"windup":.6,"radius":1.5,"dialogue":"Rain remembers the root and the sun. The Court remembers root, rain, sun. Only their order recovers our history."},
 {"id":"forge_keeper","name":"ORUN / GLASS FORGE KEEPER","region":2,"x":469.0,"z":381.0,"role":"dwarf","slug":"rift-detail-fantasy-dwarf-king","height":1.4,"width":1.1,"hp":145.0,"speed":2.7,"reach":1.5,"damage":0.0,"windup":.6,"radius":1.5,"dialogue":"No one rushes the glass. Stand near the stabilizer until the calibration seals, and the Sun Vault will accept the record."}
]
