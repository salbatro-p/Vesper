extends Node
## One original chapter, optional guidance; no lock on exploration.
signal transmission(speaker:String,text:String)
signal objective_changed(text:String)
signal chapter_complete
var lines:Array[Array]=[
 ["VESPER STATION · 04:17","04:17. The gravitational tide inverted. For eleven seconds, every ship, crate and person rose. The sea never moved."],
 ["MIRA / RESCUE RELAY","Rayan? You were missing from the emergency manifest. I can hear you now. The Echo tether is still responding to your hand."],
 ["MIRA / RESCUE RELAY","Three relay cells can reconnect the harbour. The witness units are still carrying their last recordings. Talk to them if you want to know what happened."],
 ["UNKNOWN CARRIER","... Rayan. You have been here before. Return the signal to the Vesper Array. Do not trust the silence."]
]
# Three optional testimony records. The mystery becomes legible through evidence in the world.
const WITNESS_TITLES=["01  /  THE MISSING MINUTE","02  /  THE WRONG TIDE","03  /  THE SECOND VOICE"]
const WITNESS_LINES=[
    "I logged every container at 04:17. Eleven seconds are missing from the clock, but not from the manifest. Something signed for the cargo while it was floating.",
    "The tide gauges read a rise of eleven metres. The harbour camera showed flat water. I followed the pulse down to the seabed. It was returning a signal.",
    "Your identity was transmitted before the accident, Rayan. Then someone answered with your voice. I archived the packet before the Array went silent."
]
var witnesses:Array[bool]=[false,false,false]
var intro_index:int=0
var delivered:=0
var story_enabled:=true
var active:=false
func begin()->void:
    intro_index=0
    delivered=0
    witnesses=[false,false,false]
    story_enabled=true
    active=true
func next_line()->bool:
    if intro_index>=lines.size():return false
    transmission.emit(str(lines[intro_index][0]),str(lines[intro_index][1]))
    intro_index+=1
    return true
func cell_connected(index:int)->void:
    delivered+=1
    if not story_enabled:return
    if delivered==1:
        transmission.emit("MIRA / RESCUE RELAY","One relay is alive. The power surge is coming from the old beacon, not the storm.")
    elif delivered==2:
        transmission.emit("UNKNOWN CARRIER","Two channels open. You are not alone, Rayan. I was waiting below the water.")
    elif delivered==3:
        transmission.emit("MIRA / RESCUE RELAY","Vesper Array is open. What sent that message? Go to the beacon. I'll keep the relay alive.")
        objective_changed.emit("Reach the Vesper Array")
    if delivered<3:objective_changed.emit("Restore Echo relays  %s / 3"%delivered)
func finish()->void:
    if not active:return
    active=false
    transmission.emit("UNKNOWN CARRIER","I did not pull the city into the sky. I stopped it from falling into something worse.")
    chapter_complete.emit()

func learn_witness(i:int)->bool:
    if i<0 or i>=witnesses.size():return false
    var fresh:bool=not witnesses[i]
    witnesses[i]=true
    transmission.emit(WITNESS_TITLES[i],WITNESS_LINES[i])
    return fresh

func ending_text()->String:
    if witnesses.count(true)==3:
        return "WITNESS RECORD COMPLETE. Your voice was the first signal. The other Rayan is still below the harbour."
    return "The signal came from below the water. Vesper has answered, but the mystery has only begun."
