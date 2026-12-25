extends Node3D
## Fictional energy orb with physics ray-sweep collision and actual hit reaction.
var world:Node3D
var effects:Node3D
var direction:=Vector3.FORWARD
var exclude_rid:RID
var life:=1.4
var upgraded:=false
var orb:MeshInstance3D
var trail:MeshInstance3D
func _ready()->void:
    orb=effects.ball(self,.21,effects.shell(Color(.30,.69,1),2.5))
    effects.ball(self,.115,effects.material(Color(.64,.93,1)))
    trail=effects.ring(self,.36,.032,effects.material(Color(.28,.73,1),.84))
func _physics_process(dt:float)->void:
    life-=dt
    if life<=0 or not is_instance_valid(effects):
        if is_instance_valid(effects):effects.burst(global_position,Color(.24,.66,1),3.0,15)
        queue_free();return
    var start=global_position
    var stop=start+direction.normalized()*(56.0 if upgraded else 46.0)*dt
    var q:=PhysicsRayQueryParameters3D.create(start,stop,1,[exclude_rid])
    var hit=get_world_3d().direct_space_state.intersect_ray(q)
    if not hit.is_empty():
        world.damage_at(hit.collider,2.3,direction*26.0+Vector3.UP*2.0)
        world.damage_wave(hit.position,5.2 if upgraded else 4.0,1.45)
        effects.burst(hit.position,Color(.28,.68,1),6.2,32)
        effects.arc_impact(hit.position,direction)
        queue_free();return
    global_position=stop
    trail.rotate_z(dt*8.0)
    if direction.length()>.5:orb.scale=Vector3(1.0,1.0,1.35+.20*sin(life*12.0))
