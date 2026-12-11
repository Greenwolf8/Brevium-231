extends Control

# Display movin things
@export var azimuth_scan_line: Line2D
@export var elevation_scan_line_l: Line2D
@export var elevation_scan_line_r: Line2D

# Display stationary things
@export var max_azimuth_l: Line2D
@export var max_azimuth_r: Line2D
@export var return_layer: Control

# Display labels
@export var range_label: Label
@export var azimuth_angle_label: Label
@export var elevation_bars_label: Label
@export var target_distance_label: Label
@export var target_speed_label: Label

# RADAR information
var radar_range: int = 0
var current_azimuth: float = 0.0
var current_max_azimuth: float = 0.0
var current_max_bars: int = 0
var current_bar: int = 0
var display_gain: float = 0.0
var background_noise_floor: float = 0.0

# Target information
var radar_targets: Array = []
var target_speed: float = 0.0
var target_distance: float = 0.0
var target_blip_width: float = 12.5
var target_blip_thickness: float = 5.0
@onready var target_select_marker: Control = $"Selected marker"

func _process(delta: float) -> void:
	refresh_scan_lines()
	refresh_labels()
	return_layer.queue_redraw()

func refresh_scan_lines():
	max_azimuth_l.position.x = remap(current_max_azimuth / 2, 0.0, 70.0, 285.0, 15.0)
	max_azimuth_r.position.x = remap(current_max_azimuth / 2, 0.0, 70.0, 285.0, 555.0)
	
	elevation_scan_line_l.position.y = 322.5 + (current_bar * 30)
	elevation_scan_line_r.position.y = 322.5 + (current_bar * 30)
	
	azimuth_scan_line.position.x = remap(current_azimuth, -70.0, 70.0, 15.0, 555.0)

func refresh_labels():
	# Radar range label:
	upd_label(range_label, radar_range / 1000, " km") # Turn m to Km
	# Azimuth max angle label:
	upd_label(azimuth_angle_label, int(current_max_azimuth), "°")
	# Elevation max bars label:
	upd_label(elevation_bars_label, current_max_bars)
	# Target speed label:
	upd_label(target_speed_label, target_speed, "m/s")
	# Target distance label:
	if target_distance > 999:
		target_distance_label.text = str(snapped(target_distance / 1000, 0.1)) + "Km"
	elif target_distance > 0.0:
		target_distance_label.text = str(int(target_distance)) + "m"
	else:
		target_distance_label.text = "--"

func upd_label(label: Label, value, bonus: String = ""):
	if value > 0.0:
		label.text = str(value) + bonus
	else:
		label.text = "--"

func _on_return_layer_draw() -> void:
	for target in radar_targets:
		# Locate the position of the contact
		var x: float = remap(target.azimuth_angle, -70.0, 70.0, 15.0, 555.0)
		var y: float = remap(target.distance, 0.0, radar_range, 635.0, 85.0)
		var blip_pos: Vector2 = Vector2(x, y)
		# Blip colour / opacity
		var blip_alpha: float = calc_blip_alpha(target.radar_return)
		var blip_colour: Color = Color(0.0, 1.0, 0.0, blip_alpha)
		# Draw the blip
		return_layer.draw_line(blip_pos - Vector2(target_blip_width, 0.0), blip_pos + Vector2(target_blip_width, 0.0), blip_colour, target_blip_thickness)
		# Check if target is the selected target, and paint lines on either side if it is
		if target.selected == true:
			target_select_marker.position = blip_pos

func calc_blip_alpha(return_power: float):
	if return_power <= 0.0:
		return(0.0)
	
	# Get the signal to noise ratio
	var snr_linear: float = return_power / background_noise_floor
	var snr_db: float = 10.0 * (log(snr_linear) / log(10.0))
	var effective_snr: float = snr_db + display_gain
	
	return clamp(remap(effective_snr, 3.0, 15.0, 0.0, 1.0), 0.0, 1.0)

func select_target():
	pass
