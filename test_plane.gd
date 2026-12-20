extends RigidBody3D

var rcs: float = 10.0
var speed: float = 500.0

@export var rwr: Node3D

#func _ready() -> void:
	#linear_velocity = Vector3(-speed * 0.25, 0.0, -speed)

func ping_rwr(threat_location):
	rwr.ping_rwr(threat_location)
