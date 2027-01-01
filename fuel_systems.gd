extends Node

# Fuel tanks capacity
var main_tk_1_current: float = 25000.0 # Kg
var main_tk_2_current: float = 75000.0 # Kg
var main_tk_3_current: float = 75000.0 # Kg
var main_tk_4_current: float = 25000.0 # Kg
var feed_tk_1_current: float = 0.0 # Kg
var feed_tk_2_current: float = 0.0 # Kg
var feed_tk_3_current: float = 0.0 # Kg

var rcs_tank_1_current: float = 20000.0 # Kg
var rcs_tank_2_current: float = 20000.0 # Kg

# Specs
var fuel_transfer_rate: float = 500 # Kg/s

# Ship reference
@export var ship: Node3D

func _process(_delta: float) -> void:
	ship.main_tank_1_current = main_tk_1_current
	ship.main_tank_2_current = main_tk_2_current
	ship.main_tank_3_current = main_tk_3_current
	ship.main_tank_4_current = main_tk_4_current
	ship.rcs_tank_1_current = rcs_tank_1_current
	ship.rcs_tank_2_current = rcs_tank_2_current
