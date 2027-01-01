extends Node

# Engine systems Switches
var switch_eng_start_ign: int = 1

var switch_eng_1_master: bool = false
var switch_eng_1_coolant: bool = false

var switch_eng_2_master: bool = false
var switch_eng_2_coolant: bool = false

var switch_eng_3_master: bool = false
var switch_eng_3_coolant: bool = false

var manual_absorb_reflect_shield_override: bool = false
var manual_absorb_reflect_shield_target: bool = false

# Engines currently on
var eng_1_running: bool = false
var eng_2_running: bool = false
var eng_3_running: bool = false

# Engines currently reversing
var eng_1_reversing: bool = false
var eng_2_reversing: bool = false
var eng_3_reversing: bool = false

# Variables for the ship to use
var eng_1_thrust: float = 0.0
var eng_2_thrust: float = 0.0
var eng_3_thrust: float = 0.0

# fuel flow rates
var eng_1_fuel_flow_rate: float = 0.0 # Kg/s
var eng_2_fuel_flow_rate: float = 0.0 # Kg/s
var eng_3_fuel_flow_rate: float = 0.0 # Kg/s

# Engine temps
var eng_1_temp: float = 293.0 # K (Starts at 20 C)
var eng_2_temp: float = 293.0 # K (Starts at 20 C)
var eng_3_temp: float = 293.0 # K (Starts at 20 C)

var outer_eng_mass: int = 38600 # Kg
var inner_eng_mass: int = 23890 # Kg

var eng_specific_heat: int = 700 # J/Kg/K

# Nuclear reaction variables
var eng_1_total_power_output: float = 0.0
var eng_2_total_power_output: float = 0.0
var eng_3_total_power_output: float = 0.0

var eng_1_neutron_flux: float = 0.0
var eng_2_neutron_flux: float = 0.0
var eng_3_neutron_flux: float = 0.0

var eng_1_slug_rate: float = 0.0
var eng_2_slug_rate: float = 0.0
var eng_3_slug_rate: float = 0.0

var eng_1_waste_heat: float = 0.0
var eng_2_waste_heat: float = 0.0
var eng_3_waste_heat: float = 0.0

var eng_1_fission_efficiency: float = 0.0
var eng_2_fission_efficiency: float = 0.0
var eng_3_fission_efficiency: float = 0.0

var eng_1_absorber_reflector_drums: float = 0.0
var eng_2_absorber_reflector_drums: float = 0.0
var eng_3_absorber_reflector_drums: float = 0.0

# Common vars
var fission_efficiency: float = 0.00371 # 0.371%
var energy_conversion_efficiency: float = 0.5 # 50%
var nozzle_efficiency: float = 0.9999999 # 99.99999%
var wall_absorption_multiplier: float  = 0.00002 # 0.0005% of heat is absorbed by the engine block

# Fuel Variables
var outer_eng_chambers: int = 6
var ventral_eng_chambers: int = 3

var big_fuel_slug_mass: float = 16.095 # Kg
var small_fuel_slug_mass: float = 4.02 # Kg

var fuel_energy_density: float = 100000000000000 # J/Kg

var neutrons_per_fission: float = 2.5
var neutron_lifetime: float = 0.0005
var neutron_source: float = 1.0e11 # Californium-252 starter in the core

var pa_231_molar_mass: float = 231 # g/mol
var avogadro: float = 6.02214e23 # Atoms/mol
var energy_per_fission: float = 3.2e-11 # J
var fission_cross_section: float = 6.0e-20 # Cm^2

# Coolant variables
var lithium_specific_heat: float = 4200 # J/Kg/K
var lithium_pump_max_flow_rate: float = 200 # Kg/s
var lithium_in_temp: float = 480.0 # K

var eng_1_lithium_flow_rate: float = 0.0 # Kg/s
var eng_2_lithium_flow_rate: float = 0.0 # Kg/s
var eng_3_lithium_flow_rate: float = 0.0 # Kg/s

# Reference for the fuel system script
@export var fuel: Node

# Ship reference
@export var ship: RigidBody3D

func _process(delta: float) -> void:
	update_engine(delta, 1)
	# Pass on the thrust of each engine, multiply by 1000 to convert from Kilonewtons to Newtons
	ship.eng_1_thrust = eng_1_thrust
	ship.eng_2_thrust = eng_2_thrust
	ship.eng_3_thrust = eng_3_thrust

func update_engine(delta: float, engine: int):
	match engine:
		1:
			# Calculate starting and stopping the engine
			if eng_1_running:
				# If engine 1 is running and the player turns off engine 1, it kills it
				if !switch_eng_1_master:
					kill_eng(1)
			else:
				if switch_eng_1_master and switch_eng_start_ign == 1:
					start_eng(1)
			
			# Update fuel flow
			var has_fuel: bool = false
			if eng_1_running:
				calc_fuel_flow(delta, eng_1_fuel_flow_rate, 63.47, 1)
				has_fuel = eng_1_fuel_flow_rate > 0.0
			else:
				eng_1_fuel_flow_rate = 0.0
				eng_1_reversing = false
			
			# Move absorber / reflector drum
			eng_1_absorber_reflector_drums = update_control_drum(delta, engine, has_fuel)
			
			# Calculate the neutron flux of the reactor
			eng_1_neutron_flux = update_neutron_info(delta, eng_1_neutron_flux, eng_1_temp, eng_1_absorber_reflector_drums, has_fuel)
			
			# Calc 
			var active_core_grams: float = (outer_eng_chambers * big_fuel_slug_mass) * 1000.0
			var active_atoms: float = (active_core_grams * pa_231_molar_mass) * avogadro
			var fissions_per_sec: float = active_atoms * fission_cross_section * eng_1_neutron_flux
			
			eng_1_total_power_output = fissions_per_sec * energy_per_fission
			
			if has_fuel and eng_1_total_power_output > 1000.0:
				var fissioned_mass_kg_s: float = (fissions_per_sec / avogadro) * (pa_231_molar_mass / 1000)
				eng_1_fission_efficiency = fissioned_mass_kg_s / eng_1_fuel_flow_rate
				
				# Calculate thrust
				var engine_thrust: float = eng_1_total_power_output * energy_conversion_efficiency * nozzle_efficiency
				var exhaust_velocity: float = sqrt((2.0 * engine_thrust) / fissioned_mass_kg_s)
				var thrust: float = exhaust_velocity * fissioned_mass_kg_s
			
				# Check if engine is currently reversing
				if eng_1_reversing:
					thrust = -thrust * 0.5
				# Apply thrust to engine
				eng_1_thrust = thrust 
			
			else:
				eng_1_fission_efficiency = 0.0
				eng_1_thrust = 0.0
			
			# Calculate heat from engine
			calc_heat_gain_loss(delta, 1)

func update_control_drum(delta:float, engine: int, has_fuel: bool):
	match engine:
		1:
			# If engine is not on or is out of fuel, the drum returns to fully absorbant
			if !eng_1_running or !has_fuel:
				return(move_toward(eng_1_absorber_reflector_drums, 0.0, 2.5 * delta))
			# If the manual override is on, drum moves to the selected position
			if manual_absorb_reflect_shield_override:
				return(move_toward(eng_1_absorber_reflector_drums, clamp(manual_absorb_reflect_shield_target, 0.0, 1.0), 0.25 * delta))
			
			# Set a target power, which here is roughly a lot of powers 
			var target_power: float = eng_1_fuel_flow_rate * 0.00371 * 1.0e14
			var current_power: float = eng_1_total_power_output
			
			var log_error: float = clamp(log(target_power / current_power) / log(10.0), -2.0, 2.0)
			
			# Find the drum pos needed to keep fission efficioncy at 1.0 at this temp
			var doppler_reduction: float = max(0.0, (eng_1_temp - 300.0) * 0.000015)
			var critical_drum_pos: float = (1.0 + doppler_reduction - 0.85) / 0.18
			
			# Move drum pos slightly above and below to raise or lower neutron flux
			var drum_trim: float = 0.0
			if log_error > 0.0:
				drum_trim = log_error * 0.04
			else:
				drum_trim = log_error * 0.25
			var wanted_drum_pos: float = clamp(critical_drum_pos + drum_trim, 0.0, 1.0)
			
			return(move_toward(eng_1_absorber_reflector_drums, wanted_drum_pos, 0.35 * delta))

func update_neutron_info(delta: float, current_flux: float, current_temp: float, control_drum_pos: float, has_fuel: bool):
	# Get a base multiplier from absorber/reflector drums
	var multiplier_base: float = lerp(0.85, 1.03, control_drum_pos)
	
	if !has_fuel:
		multiplier_base = multiplier_base * 0.5
	
	# Calc doppler temp feedback (hotter fuel means slightly less reactivity)
	var doppler_reduction: float = max(0.0, (current_temp - 300.0) * 0.000015)
	var multiplier_effective: float = multiplier_base - doppler_reduction
	
	# Calc the point kinetics thing (idk its physics)
	var sub_steps: int = 20
	var sub_dt: float = delta / float(sub_steps)
	var new_flux: float = current_flux
	
	for steps in range(sub_steps):
		var d_flux: float = (((multiplier_effective - 1.0) / neutron_lifetime) * new_flux) + neutron_source / neutron_lifetime
		new_flux = max(0.0, new_flux + d_flux * sub_dt)
	return(new_flux)

func calc_engine_thrust(flow_rate: float, reversing: bool):
	var thrust: float = 0.0

	# First, find the fuel flow rate, and exhaust flow rate
	var exhaust_flow_rate: float = flow_rate * fission_efficiency
	# Then find the available reactor power
	var reactor_power_output: float = flow_rate * fission_efficiency * fuel_energy_density * energy_conversion_efficiency * nozzle_efficiency
	# Get the exhaust velocity
	var exhaust_velocity: float = sqrt((2 * reactor_power_output) / exhaust_flow_rate)
	# Finally, calc thrust based on the exhaust velocity * mass flow rate
	thrust = exhaust_velocity * exhaust_flow_rate
	if reversing:
		thrust = -thrust * 0.5
func calc_heat_gain_loss(delta: float, engine: int):
	# Find vars for the current engine
	var current_temp: float = 0.0
	var engine_mass: float = 0.0
	var coolant_switch: bool = false
	var cool_flow_rate: float = 0.0
	var total_reactor_power: float = 0.0
	match engine:
		1:
			current_temp = eng_1_temp
			engine_mass = outer_eng_mass
			coolant_switch = switch_eng_1_coolant
			cool_flow_rate = eng_1_lithium_flow_rate
			total_reactor_power = eng_1_total_power_output
		2:
			current_temp = eng_2_temp
			engine_mass = outer_eng_mass
			coolant_switch = switch_eng_2_coolant
			cool_flow_rate = eng_2_lithium_flow_rate
			total_reactor_power = eng_2_total_power_output
		3:
			current_temp = eng_3_temp
			engine_mass = inner_eng_mass
			coolant_switch = switch_eng_3_coolant
			cool_flow_rate = eng_3_lithium_flow_rate
			total_reactor_power = eng_3_total_power_output
	
	# Coolant pump
	var coolant_flow_rate_change: float = 0.0
	if coolant_switch:
		if cool_flow_rate < lithium_pump_max_flow_rate:
			coolant_flow_rate_change = 50.0 * delta
		elif cool_flow_rate > lithium_pump_max_flow_rate:
			coolant_flow_rate_change = -50.0 * delta 
	elif cool_flow_rate >= 0.0:
		coolant_flow_rate_change = -50.0 * delta
	# Coolant effictiveness after lithium vapour bubbles begin to form at 1500 K
	var coolant_temp_effectiveness: float = clamp(remap(current_temp, 1500, 2400, 1.0, 0.4), 0.4, 1.0)
	# Find heat gained from the engine
	var waste_heat: float = total_reactor_power * (1.0 - energy_conversion_efficiency)
	var heat_generated: float = (waste_heat * wall_absorption_multiplier) * delta
	# Heat removed by coolant
	var cool_eng_temp_diff: float = current_temp - lithium_in_temp
	var heat_removed: float = cool_flow_rate * lithium_specific_heat * cool_eng_temp_diff * coolant_temp_effectiveness * delta
	# Total heat gain/loss
	var total_heat_energy: float = heat_generated - heat_removed
	var thermal_mass: float = eng_specific_heat * engine_mass
	var core_temp_change: float = total_heat_energy / thermal_mass
	var new_cool_flow_rate: float = clamp(cool_flow_rate + coolant_flow_rate_change, 0.0, lithium_pump_max_flow_rate)
	print(core_temp_change, "   ", eng_1_temp)
	#print(heat_generated, "   ", heat_removed)
	# Set the new variables
	match engine:
		1:
			eng_1_temp += core_temp_change
			eng_1_lithium_flow_rate = new_cool_flow_rate
		2:
			eng_2_temp += core_temp_change
			eng_2_lithium_flow_rate = new_cool_flow_rate
		3:
			eng_3_temp += core_temp_change
			eng_3_lithium_flow_rate = new_cool_flow_rate

func calc_fuel_flow(delta: float, current_flow_rate: float, max_fuel_flow: float, engine: int):
	var target_flow_rate: float = 0.0
	var reversing: bool = false
	
	if ship.engines_requested > 0.0:
		target_flow_rate = remap(ship.engines_requested, 0.0, 100.0, max_fuel_flow / 5.0, max_fuel_flow)
	elif ship.engines_requested < 0.0:
		target_flow_rate = remap(ship.engines_requested, -20.0, 0.0, max_fuel_flow / 5.0, max_fuel_flow * 0.4)
		reversing = true
	else:
		target_flow_rate = max_fuel_flow / 5.0
	
	var new_flow_rate: float = current_flow_rate
	
	if current_flow_rate >= target_flow_rate:
		new_flow_rate -= (max_fuel_flow / 4.0) * delta
	elif current_flow_rate <= target_flow_rate:
		new_flow_rate += (max_fuel_flow / 4.0) * delta
	
	# Calculate fuel used this tick
	var fuel_used: float = new_flow_rate * delta
	# If fuel used is lower than fuel left, flow rate is set to zero
	# Otherwise it is removed from the tanks
	match engine:
		1:
			eng_1_reversing = reversing
			if fuel.feed_tk_1_current < fuel_used:
				return(0.0)
			else:
				fuel.feed_tk_1_current -= fuel_used
		2:
			eng_2_reversing = reversing
			if fuel.feed_tk_2_current < fuel_used:
				return(0.0)
			else:
				fuel.feed_tk_2_current -= fuel_used
		3:
			eng_3_reversing = reversing
			if fuel.feed_tk_3_current < fuel_used:
				return(0.0)
			else:
				fuel.feed_tk_3_current -= fuel_used
	
	return(new_flow_rate)
