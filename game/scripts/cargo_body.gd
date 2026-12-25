extends RigidBody3D
signal hard_contact(other:Node,impact:Vector3)
var prior_velocity:=Vector3.ZERO
func _integrate_forces(state:PhysicsDirectBodyState3D)->void:
    for i in range(state.get_contact_count()):
        var other=state.get_contact_collider_object(i)
        if other is Node and (other.has_meta("breakable") or other.has_meta("district_piece")) and not other.get_meta("broken",false) and not other.get_meta("detached",false):
            var impulse=state.get_contact_impulse(i)
            var equivalent=impulse.length()/maxf(mass,.01)
            var speed=maxf(equivalent,prior_velocity.length())
            if speed>4.8:
                var v=prior_velocity if prior_velocity.length()>1.0 else -state.get_contact_local_normal(i)*speed
                hard_contact.emit(other,v)
    prior_velocity=state.linear_velocity
