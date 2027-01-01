extends Node

# Fuel tanks capacity in KGs
var tank_1_current: int = 25000
var tank_2_current: int = 75000
var tank_3_current: int = 75000
var tank_4_current: int = 25000

# 
var fuel_transfer_rate: float = 500
# Fuel tanks capacity

var rcs_tank_1_current: float = 20000.0 # Kg
var rcs_tank_2_current: float = 20000.0 # Kg
# Ship reference
@export var ship: Node3D
func _process(_delta: float) -> void:
	ship.rcs_tank_1_current = rcs_tank_1_current
	ship.rcs_tank_2_current = rcs_tank_2_current
