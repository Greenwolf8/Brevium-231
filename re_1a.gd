extends RigidBody3D

# Target details
var target_speed: Vector3 = Vector3.ZERO
@export var detonate_distance: float

# Remove
@export var target: RigidBody3D 
@export var exhaust_visuals: MeshInstance3D
@export var back_top2: MeshInstance3D
@export var back_bottom2: MeshInstance3D
@export var back_left2: MeshInstance3D
@export var back_right2: MeshInstance3D
@export var front_top2: MeshInstance3D
@export var front_bottom2: MeshInstance3D
@export var front_left2: MeshInstance3D
@export var front_right2: MeshInstance3D

# Main engine
@export var engine_thrust: float
@export var engine_nozzle: Marker3D
@export var engine_burn_timer: Timer

# Reaction Control System
@export var rcs_thrust: float
@export var back_top: Marker3D
@export var back_bottom: Marker3D
@export var back_left: Marker3D
@export var back_right: Marker3D
@export var front_top: Marker3D
@export var front_bottom: Marker3D
@export var front_left: Marker3D
@export var front_right: Marker3D

# Radar Cross Section
var rcs: float = 0.5

func _ready() -> void:
	engine_burn_timer.start()

func _physics_process(delta: float) -> void:
	if !is_instance_valid(target):
		return
	var distance: float = global_position.distance_to(target.global_position)
	
	if abs(distance) < detonate_distance:
		detonate()
	
	var global_dir: Vector3 = (target.global_position - global_position).normalized()
	var local_dir: Vector3 = global_transform.basis.inverse() * global_dir
	
	var pitch: float = atan2(local_dir.y, -local_dir.z)
	var yaw: float = atan2(-local_dir.x, -local_dir.z)
	
	var rot_speed: Vector3 = abs(global_transform.basis.inverse() * angular_velocity)
	
	var pitch_rot_multiplier: float = clamp(remap(rot_speed.x, 0.0, 0.8, 1.0, 0.0), 0.0, 1.0)
	var pitch_dist_multiplyer: float = clamp(remap(abs(pitch), 0.0, 0.44, 0.1, 1.0), 0.1, 1.0)
	var yaw_rot_multiplier: float = clamp(remap(rot_speed.y, 0.0, 0.8, 1.0, 0.0), 0.0, 1.0)
	var yaw_dist_multiplyer: float = clamp(remap(abs(yaw), 0.0, 0.44, 0.1, 1.0), 0.1, 1.0)
	
	var pitch_multiplier: float = pitch_rot_multiplier * pitch_dist_multiplyer
	var yaw_multiplier: float = yaw_rot_multiplier * yaw_dist_multiplyer
	
	if pitch > 0.01:
		calc_rcs_output(front_bottom, pitch_multiplier)
		front_bottom2.visible = true
		back_bottom2.visible = false
		calc_rcs_output(back_top, pitch_multiplier)
		back_top2.visible = true
		front_top2.visible = false
	elif pitch < -0.01:
		calc_rcs_output(front_top, pitch_multiplier)
		back_top2.visible = false
		front_top2.visible = true
		calc_rcs_output(back_bottom, pitch_multiplier)
		front_bottom2.visible = false
		back_bottom2.visible = true
	else:
		front_bottom2.visible = false
		back_bottom2.visible = false
		back_top2.visible = false
		front_top2.visible = false
	
	if yaw > 0.01:
		calc_rcs_output(front_right, yaw_multiplier)
		front_right2.visible = true
		back_right2.visible = false
		calc_rcs_output(back_left, yaw_multiplier)
		front_left2.visible = false
		back_left2.visible = true
	elif yaw < -0.01:
		calc_rcs_output(front_left, yaw_multiplier)
		front_left2.visible = true
		back_left2.visible = false
		calc_rcs_output(back_right, yaw_multiplier)
		front_right2.visible = false
		back_right2.visible = true
	else:
		front_right2.visible = false
		back_right2.visible = false
		front_left2.visible = false
		back_left2.visible = false
	
	var motor_location: Vector3 = engine_nozzle.global_position - global_position 
	var motor_force: Vector3 = -engine_nozzle.global_transform.basis.z * engine_thrust
	
	if !engine_burn_timer.is_stopped():
		apply_force(motor_force, motor_location)
		exhaust_visuals.visible = true
	else:
		exhaust_visuals.visible = false

func calc_rcs_output(rcs_location: Marker3D, thrust_multiplier: float):
	var location: Vector3 = rcs_location.global_position - global_position 
	
	var rcs_rotation: Vector3 = -rcs_location.global_transform.basis.z
	var rcs_output: Vector3 = rcs_rotation * rcs_thrust * thrust_multiplier
	
	apply_force(rcs_output, location)

func detonate():
	queue_free()
