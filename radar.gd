extends Node3D

# Beam Parameters
@export var beam_width: float # Cone Degrees
@export var wavelength: float # m
@export var transmitting_power: float # W
@export var antenna_gain: float # dBi
@export var system_loss: float # dB
@export var background_noise_floor: String # W     Needs to be string because godot resets it to 0 if not. 

# Azimuth/Elevation Sizes
@export var azimuth_scan_speed: float # Degs/s
@export var bar_spacing: float # Degrees

# Physical Components
@export var antenna: Node3D
@export var elevation_mechanism: Node3D
@export var azimuth_mechanism: Node3D
@export var display: Control
@export var connection_joint: Node3D

# Switches variables
var elevation_slew_switch: float = 0.0
var azimuth_slew_switch: float = 0.0
var bars_switch: int = 4
var azimuth_switch: float = 100.0
var range_set: float = 20000
var track_aging_time: float = 3.0
var display_gain: float = 0.0

# Elevation Variables
var bars_set: int = 0
var current_bar: int = 2 # The bar that the elevation is currently on, top is 1, bottom is the bars_set variable
var el_moving_dir: bool = true # False is moving down, true is moving up
var elevation_movement: float = 0.0
var target_elevation: float = 0.0
var elevation_slew: float = 0.0
var auto_el_slew: float = 0.0

# Azimuth Variables
var azimuth_set: float = 0.0
var az_moving_dir: bool = true # True is moving towards right, false is moving towards left
var azimuth_movement: float = 0.0
var target_azimuth:float = 0.0
var azimuth_slew: float = 0.0
var auto_az_slew: float = 0.0

# Target Variables
var targets: Array = []
var target_selected_id: int = -1

# RADAR Modes
enum radar_mode {pulse_search, pulse_stt, acquire_lock, pulse_doppler_search}
var current_mode: radar_mode = radar_mode.pulse_search

var selector_az_range: Vector2 = Vector2.ZERO
var selector_move_speed: float = 0.5
var selector_input: Vector2 = Vector2.ZERO
var selector_range: float = 0.0

func _physics_process(delta: float) -> void:
	# If not trying to acquire lock, set auto slew to 0.0
	if current_mode == radar_mode.pulse_search:
		auto_az_slew = 0.0
		auto_el_slew = 0.0
	
	selector_input = selector_input.normalized()
	# Set the movement parameters depending on current mode
	match current_mode:
		radar_mode.pulse_search: # Pulse search mode
			azimuth_set = azimuth_switch
			elevation_slew = elevation_slew_switch
			bars_set = bars_switch
			azimuth_slew = azimuth_slew_switch
			pulse_search_target()
			
			if selector_input.x != 0.0:
				selector_az_range.x += selector_input.x
			if selector_input.y != 0.0:
				selector_az_range.y += selector_input.y * selector_move_speed * range_set * delta
		
		radar_mode.acquire_lock: # Acquiring lock
			azimuth_set = 7
			azimuth_slew = auto_az_slew
			bars_set = 4
			elevation_slew = auto_el_slew
			acq_lck_search_target()
		
		radar_mode.pulse_stt: # Pulse single target track
			azimuth_set = 4
			azimuth_slew = auto_az_slew
			bars_set = 1
			elevation_slew = auto_el_slew
			pulse_stt_search_target()
			if display.radar_targets.is_empty():
				acq_lck(target_azimuth)
	
	# Antenna movement
	move_azimuth(delta)
	
	# Add slew
	target_azimuth = clamp(azimuth_movement + azimuth_slew, -70.0, 70.0)
	target_elevation = clamp(elevation_movement + elevation_slew, -30.0, 30.0)
	
	elevation_mechanism.rotation_degrees.x = move_toward(elevation_mechanism.rotation_degrees.x, target_elevation, delta * 1000)
	azimuth_mechanism.rotation_degrees.y = move_toward(azimuth_mechanism.rotation_degrees.y, target_azimuth, delta * 1000)
	
	selector_az_range.x = clamp(selector_az_range.x, -68.0, 68.0)
	selector_az_range.y = clamp(selector_az_range.y, 0.0, range_set)
	
	# Find the range of the selector
	selector_range = selector_az_range.y
	
	if Input.is_action_just_pressed("jump"):
		if current_mode == radar_mode.pulse_search:
			acq_lck(selector_az_range.x)
		elif current_mode == radar_mode.pulse_stt:
			break_stt_lock()
	
	update_display()

func _process(delta: float) -> void:
	if Input.is_action_pressed("ui_left"):
		selector_input.x = 1.0
	elif Input.is_action_pressed("ui_right"):
		selector_input.x = -1.0
	else:
		selector_input.x = 0.0
	if Input.is_action_pressed("ui_up"):
		selector_input.y = 1.0
	elif Input.is_action_pressed("ui_down"):
		selector_input.y = -1.0
	else:
		selector_input.y = 0.0

func move_azimuth(delta: float):
	# If the azimuth is currently outside the maximum azimuth, make sure it comes back and move elevation
	if azimuth_movement >= azimuth_set / 2 and az_moving_dir:
		az_moving_dir = false
		move_elevation()
	elif azimuth_movement <= -azimuth_set / 2 and !az_moving_dir:
		az_moving_dir = true
		move_elevation()
	# If the movement direction is right, add to the angle, vice versa for left
	if az_moving_dir == true:
		azimuth_movement += azimuth_scan_speed * delta
	else:
		azimuth_movement -= azimuth_scan_speed * delta

func move_elevation():
	# If the set number of bars is 1, no matter what the target elevation will be 0.0
	if bars_set == 1:
		current_bar = 0
		elevation_movement = current_bar * bar_spacing
		return
	# Find out if number of total bars is odd or even
	var even: bool = false
	if bars_set % 2 == 0:
		even = true
	# If the current bar is at the top/bottom bar, change movement direction
	if current_bar >= abs(bars_set / 2):
		el_moving_dir = false
	elif current_bar <= -abs(bars_set / 2):
		el_moving_dir = true
	# Move the current bar up/down depending on what the movement direction is
	if el_moving_dir == true:
		current_bar += 1
	else:
		current_bar -= 1
	# If the total bars is even then 0 is not a bar setting it should be on, move it up/down
	if current_bar == 0 and even:
		if el_moving_dir == true:
			current_bar = 1
		else:
			current_bar = -1
	# Set the target elevation degrees to the amount of bars * bar spacing
	elevation_movement = current_bar * bar_spacing
	# If the total bars is even, subtract half of the bar spacing so there is not gap in the middle
	if even:
		if elevation_movement > 0.0:
			elevation_movement -= bar_spacing / 2
		elif elevation_movement < 0.0:
			elevation_movement += bar_spacing / 2

func calc_return(target: Node3D) -> float:
	# Get the distance to the target from the antenna
	var distance: float = antenna.global_position.distance_to(target.global_position)
	# Get the RCS from the target
	var rcs: float = target.rcs
	# Convert the antenna gain from dBi to linear
	var antenna_linear_gain: float = pow(10.0, antenna_gain / 10.0)
	# Convert the system loss from dB to linear
	var system_loss_linear: float = pow(10.0, system_loss / 10.0)
	# Do the extremely simple RADAR return calculation
	var radar_return: float = (transmitting_power * (antenna_linear_gain * antenna_linear_gain) * (wavelength * wavelength) * rcs) / ((64 * (PI * PI * PI)) * (distance * distance * distance * distance) * system_loss_linear)
	return(radar_return)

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
	var distance_to_target: float = antenna.global_position.distance_to(target.global_position)
	
	# Check if target is in range
	if distance_to_target > range_set:
		return(false)
	# Check if target is in the cone
	if abs(azimuth) > beam_width / 2:
		return(false)
	elif abs(elevation) > beam_width / 2:
		return(false)
	# If target is within range, and in the cone then return true
	return(true)

func update_display():
	display.radar_range = range_set
	display.current_azimuth = azimuth_mechanism.rotation_degrees.y
	display.current_max_azimuth = azimuth_set
	display.current_max_bars = bars_set
	display.current_elevation = elevation_mechanism.rotation_degrees.x
	display.display_gain = display_gain
	display.background_noise_floor = background_noise_floor.to_float()
	display.target_selector_pos = selector_az_range
	display.current_radar_mode = current_mode

func pulse_search_target():
	for target in get_tree().get_nodes_in_group("radar_targets"):
		# Check if target is still valid
		if !is_instance_valid(target):
			continue
		# Check if target is in the beam
		if check_beam(target) == true:
			# Check if there is a clear path to the target
			if check_clear_path(target) == true:
				# Calculate the radar return and the distance of the target
				var return_strength: float = calc_return(target)
				var distance: float = antenna.global_position.distance_to(target.global_position)
				# Find the signal to noise ratio
				var effective_snr: float = calc_snr(return_strength)
				# Add the new blip to the display
				var blip: Dictionary = {"id": target.get_instance_id(), "distance": distance,"azimuth_angle": target_azimuth, "effective_snr": effective_snr, "selected": false}
				display.radar_targets.append(blip)
				# Ping the RWR of the target, unless it does not have one
				ping_rwr(target)
				# After 3 seconds blip gets removed from screen
				remove_blip(target.get_instance_id())

func acq_lck_search_target():
	for target in get_tree().get_nodes_in_group("radar_targets"):
		# Check if target is still valid
		if !is_instance_valid(target):
			continue
		if check_beam(target) == true:
			if check_clear_path(target) == true:
				# Calculate the radar return and the distance of the target
				var return_strength: float = calc_return(target)
				var distance: float = antenna.global_position.distance_to(target.global_position)
				if distance >= selector_range * 1.2 or distance <= selector_range * 0.8:
					return
				# Find the signal to noise ratio
				var effective_snr: float = calc_snr(return_strength)
				# Add the new blip to the display
				var blip: Dictionary = {"id": target.get_instance_id(), "distance": distance,"azimuth_angle": target_azimuth, "effective_snr": effective_snr, "selected": true}
				display.radar_targets.append(blip)
				target_selected_id = target.get_instance_id()
				current_mode = radar_mode.pulse_stt
				# Ping the RWR of the target, unless it does not have one
				ping_rwr(target)
				# After 3 seconds blip gets removed from screen
				remove_blip(target.get_instance_id(), 0.5)

func pulse_stt_search_target():
	for target in get_tree().get_nodes_in_group("radar_targets"):
		# Check if target is still valid
		if !is_instance_valid(target):
			acq_lck(target_azimuth)
			return
		if check_beam(target) == true:
			if check_clear_path(target) == true:
				# Check if this is the selected target
				var selected: bool = false
				if target_selected_id == target.get_instance_id():
					selected = true
				else:
					return
				# Calculate the radar return and the distance of the target
				var return_strength: float = calc_return(target)
				var distance: float = antenna.global_position.distance_to(target.global_position)
				# Find the signal to noise ratio
				var effective_snr: float = calc_snr(return_strength)
				# If the signal to noise ratio falls to 0.0, the lock is lost
				if effective_snr <= 0.0:
					acq_lck(target_azimuth)
				# Deselect all previous target blips if this target is selected
				if selected:
					for existing_blip in display.radar_targets:
						existing_blip["selected"] = false
				# Move the selector over the target
				selector_az_range = Vector2(target_azimuth, distance)
				# Move the antenna to the target to keep track
				stt_auto_slew(target)
				# Add the new blip to the display
				var blip: Dictionary = {"id": target.get_instance_id(), "distance": distance,"azimuth_angle": target_azimuth, "effective_snr": effective_snr, "selected": true}
				display.radar_targets.append(blip)
				# Ping the RWR of the target, unless it does not have one
				ping_rwr(target)
				# After 3 seconds blip gets removed from screen
				remove_blip(target.get_instance_id(), 0.5)
			else:
				# If the target becomes obstructed, try to obtain the lock again
				acq_lck(target_azimuth)

func calc_snr(return_power: float):
	if return_power <= 0.0:
		return 0.0
	
	# Get the signal to noise ratio
	var snr_linear: float = return_power / background_noise_floor.to_float()
	var snr_db: float = 10.0 * (log(snr_linear) / log(10.0))
	var effective_snr: float = snr_db + display_gain
	
	return effective_snr

func remove_blip(target_id, time: float = track_aging_time):
	await get_tree().create_timer(time).timeout
	if display.radar_targets != []:
		var index = display.radar_targets.find_custom(func(blib): return blib.get("id") == target_id)
		display.radar_targets.remove_at(index)

func acq_lck(azimuth: float):
	auto_az_slew = azimuth
	auto_el_slew = elevation_slew_switch
	
	display.radar_targets.clear()
	current_mode = radar_mode.acquire_lock
	
	await get_tree().create_timer(1.5).timeout
	if current_mode == radar_mode.acquire_lock:
		current_mode = radar_mode.pulse_search

func stt_auto_slew(target):
	var local_pos = connection_joint.to_local(target.global_position)
	var azimuth = -rad_to_deg(atan2(local_pos.x, -local_pos.z))
	var elevation = rad_to_deg(atan2(local_pos.y, sqrt(local_pos.x * local_pos.x + local_pos.z * local_pos.z)))
	
	auto_az_slew = clamp(azimuth, -70.0, 70.0)
	auto_el_slew = clamp(elevation, -30.0, 30.0)

func break_stt_lock():
	if current_mode != radar_mode.pulse_stt:
		return
	for existing_blip in display.radar_targets:
		existing_blip["selected"] = false
	current_mode = radar_mode.pulse_search

func ping_rwr(target):
	if target.has_method("ping_rwr"):
		target.ping_rwr(global_position)
