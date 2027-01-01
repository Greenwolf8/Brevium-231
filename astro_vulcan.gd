extends RigidBody3D

# Animationplayer nodes
@onready var animation_player_gear: AnimationPlayer = $"AVRO_VULCAN/AnimationPlayer"
@onready var animation_player_ladder: AnimationPlayer = $"AVRO_VULCAN/AnimationPlayer_ladder"

# Seperate scripts for different systems
@export var rcs: Node
@export var elec: Node
@export var flight_computer: Node
@export var fuel: Node

# Aircraft controls
var target_throttle: float = 0.0
var throttle: float = 0.0
var engines_requested: float = 0.0
var thrust_input: Vector2 = Vector2.ZERO
var roll_input: Vector2 = Vector2.ZERO
var pitch_input: Vector2 = Vector2.ZERO
var yaw_input: Vector2 = Vector2.ZERO

# Reserves
var main_tank_1_current: float = 0.0
var main_tank_2_current: float = 0.0
var main_tank_3_current: float = 0.0
var main_tank_4_current: float = 0.0
var rcs_tank_1_current: float = 0.0
var rcs_tank_2_current: float = 0.0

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
	flight_computer.target_heading = -global_transform.basis.x.normalized()

func _physics_process(_delta: float) -> void:
	# Visual elements
	calc_throttle_pos()
	
	calc_engines_output()
	
	# Apply the engines' force
	apply_force(eng_1_global_force, eng_1_pos_offset)
	apply_force(eng_2_global_force, eng_2_pos_offset)
	apply_force(eng_3_global_force, eng_3_pos_offset)

func calc_throttle_pos():
	# Clamp throttle to make sure it stays between 100% and -25%
	target_throttle = clamp(target_throttle,-20.0,100.0)
	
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

func apply_rcs_forces(location: Marker3D, thrust: float, isp: float, delta: float):
	# Check if RCS fuel tanks are empty
	if fuel.rcs_tank_1_current <= 0.0 and fuel.rcs_tank_2_current <= 0.0:
		return
	
	# Calculate mass flow rate of thruster in Kg/s
	var mass_flow_rate: float = thrust / (isp * 9.80665)
	# Calculate used fuel in Kg
	var fuel_used: float = mass_flow_rate * delta
	
	# Remove fuel from tanks, also do final return just incase
	if fuel.rcs_tank_1_current > fuel_used:
		fuel.rcs_tank_1_current -= fuel_used
	elif fuel.rcs_tank_2_current > fuel_used:
		fuel.rcs_tank_2_current -= fuel_used
	else:
		return 
	
	# Apply the force of the thruster
	apply_force(location.global_transform.basis.z * thrust, location.global_position - global_position)
	# Apply the VFX to the thruster
	rcs.apply_visuals(location)
