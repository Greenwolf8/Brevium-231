extends Node

# Locations of RCS thrusters
@export var fdl_thrusters: Marker3D
@export var fld_thrusters: Marker3D
@export var fdr_thrusters: Marker3D
@export var frd_thrusters: Marker3D
@export var ftl_thrusters: Marker3D
@export var flu_thrusters: Marker3D
@export var ftr_thrusters: Marker3D
@export var fru_thrusters: Marker3D
@export var bll_thrusters: Marker3D
@export var bld_thrusters: Marker3D
@export var blr_thrusters: Marker3D
@export var brd_thrusters: Marker3D
@export var brl_thrusters: Marker3D
@export var blu_thrusters: Marker3D
@export var brr_thrusters: Marker3D
@export var bru_thrusters: Marker3D

# RCS thrusters requested output, anything at or above 1.0 is on
var fdl_thrusters_req_out: float = 0.0
var fld_thrusters_req_out: float = 0.0
var fdr_thrusters_req_out: float = 0.0
var frd_thrusters_req_out: float = 0.0
var ftl_thrusters_req_out: float = 0.0
var flu_thrusters_req_out: float = 0.0
var ftr_thrusters_req_out: float = 0.0
var fru_thrusters_req_out: float = 0.0
var bll_thrusters_req_out: float = 0.0
var bld_thrusters_req_out: float = 0.0
var blr_thrusters_req_out: float = 0.0
var brd_thrusters_req_out: float = 0.0
var brl_thrusters_req_out: float = 0.0
var blu_thrusters_req_out: float = 0.0
var brr_thrusters_req_out: float = 0.0
var bru_thrusters_req_out: float = 0.0

# Inputs from the ship flight computer that are either 1.0, 0.0, or -1.0
var pitch_input: float = 0.0
var roll_input: float = 0.0
var yaw_input: float = 0.0
var up_down_input: float = 0.0
var right_left_input: float = 0.0

# Ship reference
@onready var ship: RigidBody3D = $".."

# Thruster specs
@export var thrust_per: float = 0.0 # N
@export var isp: float = 0.0 # Seconds

# Reference for the visual plume
const visuals_node = preload("uid://cal4cnmdp7411")

func _process(delta: float) -> void:
	calc_thrusters_req_out()
	calc_thruster_thrust(delta)

func calc_thrusters_req_out():
	# Reset req_out of all thrusters to 0.0
	fdl_thrusters_req_out = 0.0
	fld_thrusters_req_out = 0.0
	fdr_thrusters_req_out = 0.0
	frd_thrusters_req_out = 0.0
	ftl_thrusters_req_out = 0.0
	flu_thrusters_req_out = 0.0
	ftr_thrusters_req_out = 0.0
	fru_thrusters_req_out = 0.0
	bll_thrusters_req_out = 0.0
	bld_thrusters_req_out = 0.0
	blr_thrusters_req_out = 0.0
	brd_thrusters_req_out = 0.0
	brl_thrusters_req_out = 0.0
	blu_thrusters_req_out = 0.0
	brr_thrusters_req_out = 0.0
	bru_thrusters_req_out = 0.0
	
	# Change the requested output based on the inputs from the ship's computer
	if pitch_input >= 1.0:
		# Thrusters that will get set off
		frd_thrusters_req_out += 1.0
		fld_thrusters_req_out += 1.0
		bru_thrusters_req_out += 1.0
		blu_thrusters_req_out += 1.0
		# Opposing thrusters
		fru_thrusters_req_out -= 1.0
		flu_thrusters_req_out -= 1.0
		brd_thrusters_req_out -= 1.0
		bld_thrusters_req_out -= 1.0
	elif pitch_input <= -1.0:
		# Thrusters that will get set off
		fru_thrusters_req_out += 1.0
		flu_thrusters_req_out += 1.0
		brd_thrusters_req_out += 1.0
		bld_thrusters_req_out += 1.0
		# Opposing thrusters
		frd_thrusters_req_out -= 1.0
		fld_thrusters_req_out -= 1.0
		bru_thrusters_req_out -= 1.0
		blu_thrusters_req_out -= 1.0
	if roll_input >= 1.0:
		# Thrusters that will get set off
		fru_thrusters_req_out += 1.0
		fld_thrusters_req_out += 1.0
		bru_thrusters_req_out += 1.0
		bld_thrusters_req_out += 1.0
		# Opposing thrusters
		flu_thrusters_req_out -= 1.0
		frd_thrusters_req_out -= 1.0
		brd_thrusters_req_out -= 1.0
		blu_thrusters_req_out -= 1.0
	elif roll_input <= -1.0:
		# Thrusters that will get set off
		flu_thrusters_req_out += 1.0
		frd_thrusters_req_out += 1.0
		brd_thrusters_req_out += 1.0
		blu_thrusters_req_out += 1.0
		# Opposing thrusters
		fru_thrusters_req_out -= 1.0
		fld_thrusters_req_out -= 1.0
		bru_thrusters_req_out -= 1.0
		bld_thrusters_req_out -= 1.0
	if yaw_input >= 1.0:
		# Thrusters that will get set off
		ftl_thrusters_req_out += 1.0
		fdl_thrusters_req_out += 1.0
		brr_thrusters_req_out += 1.0
		blr_thrusters_req_out += 1.0
		# Opposing thrusters
		ftr_thrusters_req_out -= 1.0
		fdr_thrusters_req_out -= 1.0
		bll_thrusters_req_out -= 1.0
		brl_thrusters_req_out -= 1.0
	elif yaw_input <= -1.0:
		# Thrusters that will get set off
		ftr_thrusters_req_out += 1.0
		fdr_thrusters_req_out += 1.0
		brl_thrusters_req_out += 1.0
		bll_thrusters_req_out += 1.0
		# Opposing thrusters
		ftl_thrusters_req_out -= 1.0
		fdl_thrusters_req_out -= 1.0
		blr_thrusters_req_out -= 1.0
		brr_thrusters_req_out -= 1.0
	if up_down_input >= 1.0:
		# Thrusters that will get set off
		frd_thrusters_req_out += 1.0
		fld_thrusters_req_out += 1.0
		brd_thrusters_req_out += 1.0
		bld_thrusters_req_out += 1.0
		# Opposing thrusters
		fru_thrusters_req_out -= 1.0
		flu_thrusters_req_out -= 1.0
		bru_thrusters_req_out -= 1.0
		blu_thrusters_req_out -= 1.0
	elif up_down_input <= -1.0:
		# Thrusters that will get set off
		fru_thrusters_req_out += 1.0
		flu_thrusters_req_out += 1.0
		bru_thrusters_req_out += 1.0
		blu_thrusters_req_out += 1.0
		# Opposing thrusters
		frd_thrusters_req_out -= 1.0
		fld_thrusters_req_out -= 1.0
		brd_thrusters_req_out -= 1.0
		bld_thrusters_req_out -= 1.0
	if right_left_input >= 1.0:
		# Thrusters that will get set off
		ftl_thrusters_req_out += 1.0
		fdl_thrusters_req_out += 1.0
		brl_thrusters_req_out += 1.0
		bll_thrusters_req_out += 1.0
		# Opposing thrusters
		ftr_thrusters_req_out -= 1.0
		fdr_thrusters_req_out -= 1.0
		blr_thrusters_req_out -= 1.0
		brr_thrusters_req_out -= 1.0
	elif right_left_input <= -1.0:
		# Thrusters that will get set off
		ftr_thrusters_req_out += 1.0
		fdr_thrusters_req_out += 1.0
		blr_thrusters_req_out += 1.0
		brr_thrusters_req_out += 1.0
		# Opposing thrusters
		ftl_thrusters_req_out -= 1.0
		fdl_thrusters_req_out -= 1.0
		brl_thrusters_req_out -= 1.0
		bll_thrusters_req_out -= 1.0
	
	
	# Clamp all req out to 1 or 0
	fdl_thrusters_req_out = clamp(fdl_thrusters_req_out, 0.0, 1.0)
	fld_thrusters_req_out = clamp(fld_thrusters_req_out, 0.0, 1.0)
	fdr_thrusters_req_out = clamp(fdr_thrusters_req_out, 0.0, 1.0)
	frd_thrusters_req_out = clamp(frd_thrusters_req_out, 0.0, 1.0)
	ftl_thrusters_req_out = clamp(ftl_thrusters_req_out, 0.0, 1.0)
	flu_thrusters_req_out = clamp(flu_thrusters_req_out, 0.0, 1.0)
	ftr_thrusters_req_out = clamp(ftr_thrusters_req_out, 0.0, 1.0)
	fru_thrusters_req_out = clamp(fru_thrusters_req_out, 0.0, 1.0)
	bll_thrusters_req_out = clamp(bll_thrusters_req_out, 0.0, 1.0)
	bld_thrusters_req_out = clamp(bld_thrusters_req_out, 0.0, 1.0)
	blr_thrusters_req_out = clamp(blr_thrusters_req_out, 0.0, 1.0)
	brd_thrusters_req_out = clamp(brd_thrusters_req_out, 0.0, 1.0)
	brl_thrusters_req_out = clamp(brl_thrusters_req_out, 0.0, 1.0)
	blu_thrusters_req_out = clamp(blu_thrusters_req_out, 0.0, 1.0)
	brr_thrusters_req_out = clamp(brr_thrusters_req_out, 0.0, 1.0)
	bru_thrusters_req_out = clamp(bru_thrusters_req_out, 0.0, 1.0)

func calc_thruster_thrust(delta: float):
	if fdl_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(fdl_thrusters, thrust_per * 2, 220, delta)
	if fld_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(fld_thrusters, thrust_per * 2, 220, delta)
	if fdr_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(fdr_thrusters, thrust_per * 2, 220, delta)
	if frd_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(frd_thrusters, thrust_per * 2, 220, delta)
	if ftl_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(ftl_thrusters, thrust_per * 2, 220, delta)
	if flu_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(flu_thrusters, thrust_per * 2, 220, delta)
	if ftr_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(ftr_thrusters, thrust_per * 2, 220, delta)
	if fru_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(fru_thrusters, thrust_per * 2, 220, delta)
	if bll_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(bll_thrusters, thrust_per * 2, 220, delta)
	if bld_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(bld_thrusters, thrust_per * 2, 220, delta)
	if blr_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(blr_thrusters, thrust_per * 2, 220, delta)
	if brd_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(brd_thrusters, thrust_per * 2, 220, delta)
	if brl_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(brl_thrusters, thrust_per * 2, 220, delta)
	if blu_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(blu_thrusters, thrust_per * 2, 220, delta)
	if brr_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(brr_thrusters, thrust_per * 2, 220, delta)
	if bru_thrusters_req_out == 1.0:
		# Send the thrust back to the ship
		ship.apply_rcs_forces(bru_thrusters, thrust_per * 2, 220, delta)

func apply_visuals(location: Marker3D):
	var visuals_reference = visuals_node.instantiate()
	add_child(visuals_reference)
	visuals_reference.global_position = location.global_position
	visuals_reference.global_rotation = location.global_rotation
	await get_tree().create_timer(0.08).timeout
	visuals_reference.queue_free()
