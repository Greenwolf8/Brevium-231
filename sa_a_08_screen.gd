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

# RADAR information
var radar_range: int = 0
var current_azimuth: float = 0.0
var current_max_azimuth: float = 0.0
var current_max_bars: int = 0
var current_elevation: float = 0
var display_gain: float = 0.0
var background_noise_floor: float = 0.0
var current_radar_mode: int = 0
enum radar_modes {pulse_search, pulse_stt, acquire_lock, pulse_doppler_search}

# Target information
var radar_targets: Array = []
var target_speed: float = 0.0
var target_distance: float = 0.0
var target_blip_width: float = 12.5
var target_blip_thickness: float = 5.0

# Target selection
@onready var target_select_marker: Control = $"Selector marker"
var target_selector_pos: Vector2 = Vector2.ZERO

func _process(delta: float) -> void:
	refresh_scan_lines()
	refresh_labels()
	return_layer.queue_redraw()
	
	# Match the selector position to the input
	target_select_marker.position.x = remap(target_selector_pos.x, 68.0, -68.0, 24.0, 546.0)
	target_select_marker.position.y = remap(target_selector_pos.y, radar_range, 0.0, 87.5, 633.5)

func refresh_scan_lines():
	match current_radar_mode:
		radar_modes.pulse_stt:
			azimuth_scan_line.position.x = 0.0
			max_azimuth_l.position.x = 0.0
			max_azimuth_r.position.x = 570
			elevation_scan_line_l.position.y = remap(current_elevation, -30.0, 30.0, 570.0, 75.0)
			elevation_scan_line_r.position.y = remap(current_elevation, -30.0, 30.0, 570.0, 75.0)
			return
		
		radar_modes.pulse_search:
			azimuth_scan_line.position.x = remap(current_azimuth, 70.0, -70.0, 15.0, 555.0)
			max_azimuth_l.position.x = remap(current_max_azimuth / 2, 0.0, 70.0, 285.0, 15.0)
			max_azimuth_r.position.x = remap(current_max_azimuth / 2, 0.0, 70.0, 285.0, 555.0)
			elevation_scan_line_l.position.y = remap(current_elevation, -30.0, 30.0, 570.0, 75.0)
			elevation_scan_line_r.position.y = remap(current_elevation, -30.0, 30.0, 570.0, 75.0)
			return
		
		radar_modes.acquire_lock:
			azimuth_scan_line.position.x = remap(current_azimuth, 70.0, -70.0, 15.0, 555.0)
			max_azimuth_l.position.x = 0.0
			max_azimuth_r.position.x = 570
			elevation_scan_line_l.position.y = remap(current_elevation, -30.0, 30.0, 570.0, 75.0)
			elevation_scan_line_r.position.y = remap(current_elevation, -30.0, 30.0, 570.0, 75.0)
			return

func refresh_labels():
	# Radar range label:
	upd_label(range_label, radar_range / 1000, " km") # Turn m to Km
	# Azimuth max angle label:
	upd_label(azimuth_angle_label, int(current_max_azimuth), "°")
	# Elevation max bars label:
	upd_label(elevation_bars_label, current_max_bars)
	# Target speed label:

func upd_label(label: Label, value, bonus: String = ""):
	if value > 0.0:
		label.text = str(value) + bonus
	else:
		label.text = "--"

func _on_return_layer_draw() -> void:
	for target in radar_targets:
		# Locate the position of the contact
		var x: float = remap(target.azimuth_angle, 70.0, -70.0, 15.0, 555.0)
		var y: float = remap(target.distance, 0.0, radar_range, 635.0, 85.0)
		var blip_pos: Vector2 = Vector2(x, y)
		# Blip colour / opacity
		var blip_alpha: float = clamp(remap(target.effective_snr, 3.0, 15.0, 0.0, 1.0), 0.0, 1.0)
		var blip_colour: Color = Color(0.0, 1.0, 0.0, blip_alpha)
		# Draw the blip
		return_layer.draw_line(blip_pos - Vector2(target_blip_width, 0.0), blip_pos + Vector2(target_blip_width, 0.0), blip_colour, target_blip_thickness)
