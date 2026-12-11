extends RigidBody3D

var rcs: float = 10.0
var speed: float = 200.0

func _ready() -> void:
	linear_velocity = Vector3(0.0, 0.0, -speed)
	await get_tree().create_timer(15).timeout
	queue_free()
