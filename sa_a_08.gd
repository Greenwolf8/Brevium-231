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
				print("bum found: ", target.name)
	
func check_beam(target: Node3D) -> bool:
	var local_pos = antenna.to_local(target.global_position)
	
	var azimuth = rad_to_deg(atan2(local_pos.x, -local_pos.z))
	
	var elevation = rad_to_deg(atan2(local_pos.y, sqrt(local_pos.x * local_pos.x + local_pos.z * local_pos.z)))
	
	if abs(azimuth) > beam_width / 2:
		return(false)
	elif abs(elevation) > beam_width / 2:
		return(false)
	
	return(true)
