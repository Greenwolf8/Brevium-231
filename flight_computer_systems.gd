extends Node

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
var throttle: float = 0.0
var engines_requested: float = 0.0
var thrust_input: Vector2 = Vector2.ZERO
var roll_input: Vector2 = Vector2.ZERO
var pitch_input: Vector2 = Vector2.ZERO
var yaw_input: Vector2 = Vector2.ZERO

# Flight assist
var space_assist_top_speed: float = 700.0
var assist_g_limiter: float = 8.0
var assist_deadzone: float = 0.05

@export var ship: RigidBody3D
@export var rcs: Node

func _physics_process(delta: float) -> void:
	# Reset RCS voting
	rcs_up_down_vote = 0
	rcs_right_left_vote = 0
	rcs_pitch_vote = 0
	rcs_roll_vote = 0
	rcs_yaw_vote = 0
	
	# Find the ship's speed in different directions
	forward_vel = ship.linear_velocity.dot(-ship.global_basis.z)
	right_vel = ship.linear_velocity.dot(ship.global_basis.x)
	up_vel = ship.linear_velocity.dot(ship.global_basis.y)
	
	# Set throttle to the ship's established throttle
	throttle = ship.throttle
	ship.engines_requested = engines_requested
	
	# RCS Systems
	rcs_flight_assist()
	request_rcs_movement()
	
	engines_flight_assist()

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
	
	# Local variables
	var local_right: Vector3 = ship.global_transform.basis.x.normalized()
	var local_up: Vector3 = ship.global_transform.basis.y.normalized()
	var local_forward: Vector3 = -ship.global_transform.basis.z.normalized()
	var target_dir: Vector3 = target_heading.normalized()
	var basis_inverse: Basis = ship.global_transform.basis.inverse()
	
	# Angular speeds
	var local_angular_velocity: Vector3 = ship.global_transform.basis.inverse() * ship.angular_velocity
	var pitch_current_speed: float = local_angular_velocity.x
	var roll_current_speed: float = -local_angular_velocity.z
	var yaw_current_speed: float = -local_angular_velocity.y
	
	# Put the trarget onto the plane of each axis
	## Roll
	var roll_target_angle: Vector3 = target_dir - local_forward * target_dir.dot(local_forward)
	var roll_difference: float = local_up.signed_angle_to(roll_target_angle.normalized(), local_forward)
	## Pitch
	var pitch_target_angle: Vector3 = target_dir - local_right * target_dir.dot(local_right)
	var pitch_difference: float = -local_forward.signed_angle_to(pitch_target_angle.normalized(), local_right)
	## Yaw
	var yaw_target_angle: Vector3 = target_dir - local_up * target_dir.dot(local_up)
	var yaw_difference: float = local_forward.signed_angle_to(yaw_target_angle.normalized(), local_up)
	
	# Find target speeds
	## Pitch
	var pitch_target_speed: float = 0.0
	if abs(pitch_difference) > assist_deadzone:
		var clamped_pitch: float = clamp(pitch_difference, -PI * 0.6, PI * 0.6)
		pitch_target_speed = clamp(remap(clamped_pitch, -PI * 0.6, PI * 0.6, 0.26, -0.26), -0.26, 0.26)
	## Roll
	var roll_target_speed: float = 0.0
	if abs(roll_difference) > assist_deadzone:
		var clamped_roll: float = clamp(roll_difference, -PI * 0.8, PI * 0.8)
		roll_target_speed = clamp(remap(clamped_roll, -PI * 0.8, PI * 0.8, -0.5, 0.5), -0.5, 0.5)
	## Yaw
	var yaw_target_speed: float = 0.0
	if abs(yaw_difference) > assist_deadzone:
		var clamped_yaw: float = clamp(yaw_difference, -PI, PI)
		yaw_target_speed = clamp(remap(clamped_yaw, -PI, PI, 0.87, -0.87), -0.87, 0.87)
	
	# Find out conditions where each system will not be used in
	## If yaw difference is not too far off, no roll will be used. Opposite for outside
	if abs(yaw_difference) > assist_deadzone * 3.0:
		yaw_target_speed = 0.0
	elif abs(yaw_difference) < assist_deadzone * 3.0:
		roll_target_speed = 0.0
	## If both pitch and yaw are within 2x the deadzone, roll does not work
	if abs(pitch_difference) < assist_deadzone * 2.0 and abs(yaw_difference) < assist_deadzone * 2.0:
		roll_target_speed = 0.0
	## Only pitch when roll is close to the target angle
	if abs(roll_difference) > assist_deadzone and abs(yaw_difference) > assist_deadzone * 3.0:
		pitch_target_speed = 0.0
	
	# Vote on increasing or decreasing the RCS roll
	if roll_current_speed < roll_target_speed:
		rcs_roll_vote += 1
	elif roll_current_speed > roll_target_speed:
		rcs_roll_vote -= 1
	# Vote on increasing or decreasing the RCS pitch, but only if the roll is close
	if pitch_current_speed < pitch_target_speed:
		rcs_pitch_vote += 1
	elif pitch_current_speed > pitch_target_speed:
		rcs_pitch_vote -= 1
	# Vote on increasing or decreasing the RCS yaw
	if yaw_current_speed < yaw_target_speed:
		rcs_yaw_vote += 1
	elif yaw_current_speed > yaw_target_speed:
		rcs_yaw_vote -= 1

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
	rcs.yaw_input = rcs_yaw_vote
