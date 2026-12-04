extends Node3D

# RADAR Parameters
@export var beam_width: float # Cone Degrees
@export var azimuth_max_angle: float # +- Degrees
@export var elevation_max_angle: float # +- Degrees
@export var azimuth_scan_speed: float # Degs/s
@export var elevation_max_speed: float # Bars/s

# RADAR Components
@export var antenna: Node3D

func _physics_process(delta: float) -> void:
	for target in get_tree().get_nodes_in_group("radar_targets"):
		if check_beam(target) == true:
			if check_clear_path(target) == true:
				print("bum found: ", target.name)
	
	


func check_clear_path(target: Node3D) -> bool:
	var space_state = get_world_3d().direct_space_state
	
	var cast = PhysicsRayQueryParameters3D.create(antenna.global_position, target.global_position)
	
	var result = space_state.intersect_ray(cast)
	
	if result.is_empty() or result.collider == target:
		return(true)
	else:
		return(false)

func check_beam(target: Node3D) -> bool:
	var local_pos = antenna.to_local(target.global_position)
	
	var azimuth = rad_to_deg(atan2(local_pos.x, -local_pos.z))
	
	var elevation = rad_to_deg(atan2(local_pos.y, sqrt(local_pos.x * local_pos.x + local_pos.z * local_pos.z)))
	
	if abs(azimuth) > beam_width / 2:
		return(false)
	elif abs(elevation) > beam_width / 2:
		return(false)
	
	return(true)
