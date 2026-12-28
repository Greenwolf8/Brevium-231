extends RigidBody3D

# Animationplayer nodes
@onready var animation_player_gear: AnimationPlayer = $"AVRO_VULCAN/AnimationPlayer"
@onready var animation_player_ladder: AnimationPlayer = $"AVRO_VULCAN/AnimationPlayer_ladder"

# Seperate scripts for different systems
@export var elec: Node
@export var rcs: Node

# Common info
var forward_vel: float = 0.0
var right_vel: float = 0.0
var up_vel: float = 0.0
var target_heading: Vector3 = Vector3.ZERO
var current_heading: Vector3 = Vector3.ZERO

# RCS Voting system
var rcs_up_down_vote: int = 0
var rcs_right_left_vote: int = 0
var rcs_pitch_vote: int = 0
var rcs_roll_vote: int = 0
var rcs_yaw_vote: int = 0


# Aircraft controls
var target_throttle: float = 0.0
var throttle: float = 0.0
var engines_requested: float = 0.0
var thrust_input: Vector2 = Vector2.ZERO
var roll_input: Vector2 = Vector2.ZERO
var pitch_input: Vector2 = Vector2.ZERO
var yaw_input: Vector2 = Vector2.ZERO

# Main engines
var eng_1_thrust: float = 0.0
var eng_2_thrust: float = 0.0
var eng_3_thrust: float = 0.0
var eng_1_global_force: Vector3 = Vector3.ZERO
var eng_2_global_force: Vector3 = Vector3.ZERO
var eng_3_global_force: Vector3 = Vector3.ZERO
var eng_1_pos_offset: Vector3 = Vector3.ZERO
var eng_2_pos_offset: Vector3 = Vector3.ZERO
var eng_3_pos_offset: Vector3 = Vector3.ZERO


# Throttle Meshes
@onready var eng_1_throttle: MeshInstance3D = $"AVRO_VULCAN/Throttle Quadrant/ENG 1 Throttle"
@onready var eng_1_reverse_lever: MeshInstance3D = $"AVRO_VULCAN/Throttle Quadrant/ENG 1 Throttle/ENG 1 Reverse Lever"
@onready var eng_2_throttle: MeshInstance3D = $"AVRO_VULCAN/Throttle Quadrant/ENG 2 Throttle"
@onready var eng_2_reverse_lever: MeshInstance3D = $"AVRO_VULCAN/Throttle Quadrant/ENG 2 Throttle/ENG 2 Reverse Lever"
@onready var eng_3_throttle: MeshInstance3D = $"AVRO_VULCAN/Throttle Quadrant/ENG 3 Throttle"
@onready var eng_3_reverse_lever: MeshInstance3D = $"AVRO_VULCAN/Throttle Quadrant/ENG 3 Throttle/ENG 3 Reverse Lever"

func _ready() -> void:
	# Make animations start with gear open and ladder deployed
	animation_player_gear.play("Landing Gear")
	animation_player_gear.seek(14, true)
	animation_player_ladder.play("ladder/Ladder Deploy")
	animation_player_ladder.seek(7, true)
	# Set the target heading forwards
	target_heading = -global_transform.basis.z.normalized()
	angular_velocity = Vector3(-0.2, 0.0, 0.0)

func _physics_process(delta: float) -> void:
	# Find the ship's speed in different directions
	forward_vel = linear_velocity.dot(-global_basis.z)
	right_vel = linear_velocity.dot(global_basis.x)
	up_vel = linear_velocity.dot(global_basis.y)
	# Reset RCS voting
	rcs_up_down_vote = 0
	rcs_right_left_vote = 0
	rcs_pitch_vote = 0
	rcs_roll_vote = 0
	rcs_yaw_vote = 0
	# RCS Systems
	rcs_flight_assist()
	request_rcs_movement()
	
	# Visual elements
	calc_throttle_pos()
	
	calc_engines_output()
	engines_flight_assist()
	
	# Apply the engines' force
	apply_force(eng_1_global_force, eng_1_pos_offset)
	apply_force(eng_2_global_force, eng_2_pos_offset)
	apply_force(eng_3_global_force, eng_3_pos_offset)

func calc_throttle_pos():
	# Clamp throttle to make sure it stays between 100% and -25%
	target_throttle = clamp(target_throttle,-25,100.0)
	
	# Move the throttles in cockpit
	if target_throttle <= 10.0 and target_throttle >= -10.0:
		throttle = 0.0
	elif target_throttle >= 10.0 and target_throttle <= 20.0:
		throttle = remap(target_throttle, 10.0, 20.0, 0.0, 20.0)
	elif target_throttle <= -10.0 and target_throttle >= -20.0:
		throttle = remap(target_throttle, -10.0, -20.0, 0.0, -20.0)
	else:
		throttle = target_throttle
	
	if throttle >= 0.0:
		eng_1_throttle.rotation.z = deg_to_rad(clamp(remap(throttle,0.0,100.0,9.5,74.5),9.5,74.5))
		eng_2_throttle.rotation.z = deg_to_rad(clamp(remap(throttle,0.0,100.0,9.5,74.5),9.5,74.5))
		eng_3_throttle.rotation.z = deg_to_rad(clamp(remap(throttle,0.0,100.0,9.5,74.5),9.5,74.5))
		eng_1_reverse_lever.rotation.z = 0.0
		eng_2_reverse_lever.rotation.z = 0.0
		eng_3_reverse_lever.rotation.z = 0.0
	else:
		eng_1_reverse_lever.rotation.z = deg_to_rad(clamp(remap(throttle,0.0,-20.0,0.0,-100.0),-100.0,0.0))
		eng_2_reverse_lever.rotation.z = deg_to_rad(clamp(remap(throttle,0.0,-20.0,0.0,-100.0),-100.0,0.0))
		eng_3_reverse_lever.rotation.z = deg_to_rad(clamp(remap(throttle,0.0,-20.0,0.0,-100.0),-100.0,0.0))
		eng_1_throttle.rotation.z = deg_to_rad(9.5)
		eng_2_throttle.rotation.z = deg_to_rad(9.5)
		eng_3_throttle.rotation.z = deg_to_rad(9.5)

func calc_engines_output():
		# Get the local force on each engine
	eng_1_global_force = -global_transform.basis.z * eng_1_thrust
	eng_2_global_force = -global_transform.basis.z * eng_2_thrust
	eng_3_global_force = -global_transform.basis.z * eng_3_thrust
	
	# Get the position difference between engine exits and ship centre
	eng_1_pos_offset = %eng_1_exit.global_position - global_position
	eng_2_pos_offset = %eng_2_exit.global_position - global_position
	eng_3_pos_offset = %eng_3_exit.global_position - global_position

func engines_flight_assist():
	var target_speed: float = remap(throttle, -20.0, 100.0, -space_assist_top_speed / 5, space_assist_top_speed)
	
	if throttle > 0.0:
		if forward_vel < target_speed:
			if (target_speed - forward_vel) < 15.0:
				engines_requested = remap(target_speed - forward_vel, 0.0, 30.0, 0.0, 100.0 )
			else:
				engines_requested = 100.0
		else:
			if (forward_vel - target_speed) < 15.0:
				engines_requested = remap(forward_vel - target_speed, 0.0, 30.0, 0.0, -20.0)
			else:
				engines_requested = -20.0
	elif throttle <= 0.0:
		if forward_vel < target_speed:
			if (target_speed - forward_vel) < 10.0:
				engines_requested = remap(target_speed - forward_vel, 0.0, 30.0, 0.0, 100.0 )
			else:
				engines_requested = 100.0
		else:
			if (forward_vel - target_speed) < 10.0:
				engines_requested = remap(forward_vel - target_speed, 0.0, 30.0, 0.0, -20.0)
			else:
				engines_requested = -20.0

func rcs_flight_assist():
	# Set the current heading
	current_heading = -transform.basis.z.normalized()
	
	# If controls are being pressed, update the target heading
	if pitch_input != Vector2.ZERO or roll_input != Vector2.ZERO or yaw_input != Vector2.ZERO:
		target_heading = current_heading
	
	var local_right: Vector3 = global_transform.basis.x.normalized()
	var local_up: Vector3 = global_transform.basis.y.normalized()
	var local_forward: Vector3 = -global_transform.basis.z.normalized()
	
	# Find the difference inj between the target roll and the current roll
	var target_dir: Vector3 = target_heading.normalized()
	
	var target_angle: Vector3 = target_dir - local_forward * target_dir.dot(local_forward)
	var wanted_up: Vector3 = -target_angle.normalized()
	# Find pitch difference
	var pitch_target_angle: Vector3 = target_dir - local_right * target_dir.dot(local_right)
	var pitch_wanted_plane: Vector3 = pitch_target_angle.normalized()
	var pitch_difference: float = -local_forward.signed_angle_to(pitch_wanted_plane, local_right)
	
	var roll_difference: float = local_up.signed_angle_to(wanted_up, local_forward)
	
	
	# Vote on increasing or decreasing the RCS roll if z axis angular velocity is off
	if roll_difference > 0.0:
		rcs_roll_vote -= 1
	elif roll_difference < -0.0:
		rcs_roll_vote += 1
	# Vote on increasing or decreasing the RCS pitch if x axis angular velocity is off
	if pitch_difference > 0.01:
		if pitch_difference > 1.0:
			rcs_pitch_vote += 1
		elif pitch_difference < 1.0:
			rcs_pitch_vote -= 1
	elif pitch_difference < -0.01:
		rcs_pitch_vote += 1
	# Vote on increasing or decreasing the RCS up/down if upwards velocity is off
	if up_vel > 0.1:
		rcs_up_down_vote -= 1
	elif up_vel < -0.1:
		rcs_up_down_vote += 1
	# Vote on increasing or decreasing the RCS right/left if sidewards velocity is off
	if right_vel > 0.1:
		rcs_right_left_vote -= 1
	elif right_vel < -0.1:
		rcs_right_left_vote += 1

func request_rcs_movement():
	rcs_up_down_vote = clamp(rcs_up_down_vote, -1, 1)
	rcs_right_left_vote = clamp(rcs_right_left_vote, -1, 1)
	rcs_pitch_vote = clamp(rcs_pitch_vote, -1, 1)
	rcs_roll_vote = clamp(rcs_roll_vote, -1, 1)
	rcs_yaw_vote = clamp(rcs_yaw_vote, -1, 1)
	
	rcs.up_down_input = rcs_up_down_vote
	rcs.right_left_input = rcs_right_left_vote
	rcs.pitch_input = rcs_pitch_vote
	rcs.roll_input = rcs_roll_vote
	rcs.yaw_input - rcs_yaw_vote

func apply_rcs_forces(location: Marker3D, thrust: float):
	apply_force(location.transform.basis.z * thrust, location.position)
