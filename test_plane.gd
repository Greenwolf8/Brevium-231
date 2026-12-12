extends RigidBody3D

var rcs: float = 10.0
var speed: float = 500.0

func _ready() -> void:
	linear_velocity = Vector3(0.0, 0.0, -speed)
	#await get_tree().create_timer(10).timeout
	#linear_velocity = Vector3(0.0, 25, -speed * 0.25)
