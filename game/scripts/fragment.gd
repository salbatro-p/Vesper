extends RigidBody3D
var remaining:float=7.0
func _physics_process(delta:float)->void:
    remaining-=delta
    if remaining<=0.0:queue_free()
