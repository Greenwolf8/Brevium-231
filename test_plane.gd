extends RigidBody3D

var speed: float = 200.0

func _ready() -> void:
	linear_velocity = Vector3(0.0, 0.0, -speed)
