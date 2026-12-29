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
var target_throttle: float = 0.0
var throttle: float = 0.0
var engines_requested: float = 0.0
var thrust_input: Vector2 = Vector2.ZERO
var roll_input: Vector2 = Vector2.ZERO
var pitch_input: Vector2 = Vector2.ZERO
var yaw_input: Vector2 = Vector2.ZERO

# Flight assist
var space_assist_top_speed: float = 700.0
var assist_g_limiter: float = 8.0

@export var ship: RigidBody3D
@export var rcs: Node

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
