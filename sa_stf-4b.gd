extends Node

enum threat_state {none, search, track, launch}
#var threat_types: Array = []
var launched: bool = false

#var tracked_emitters: Dictionary = {}
var tracked_threats: Array = []
# Amounts of max tiem allowed between pulses for it to be considered each
@export var search_max_time: float
@export var track_max_time: float
@export var launch_max_time: float

# Receivers
@export var reciever_1: Node3D
@export var reciever_2: Node3D
@export var reciever_3: Node3D
@export var reciever_4: Node3D
@export var reciever_detection_cone: float

# Audios
@onready var tone_1: AudioStreamPlayer3D = $tone_1
@onready var tone_2: AudioStreamPlayer3D = $tone_2
@onready var tone_3: AudioStreamPlayer3D = $tone_3

# Timers
@onready var track_timer: Timer = $track_timer
@onready var launch_timer: Timer = $launch_timer

func _process(delta: float) -> void:
	var launching: bool = false
	for threat in tracked_threats:
		if threat.threat_type == threat_state.launch:
			launching = true
		match threat.threat_type:
			threat_state.launch:
				if launch_timer.is_stopped():
					make_noise(threat.threat_type)
					return
			threat_state.track:
				if launching:
					continue
				if track_timer.is_stopped():
					make_noise(threat.threat_type)

func ping_rwr(threat_pos: Vector3):
	var threat_angle: Vector2 = Vector2.ZERO
	if check_antenna(reciever_1, threat_pos) != Vector2.ZERO:
		threat_angle = check_antenna(reciever_1, threat_pos)
	elif check_antenna(reciever_2, threat_pos) != Vector2.ZERO:
		threat_angle = check_antenna(reciever_2, threat_pos)
	elif check_antenna(reciever_3, threat_pos) != Vector2.ZERO:
		threat_angle = check_antenna(reciever_3, threat_pos)
	elif check_antenna(reciever_4, threat_pos) != Vector2.ZERO:
		threat_angle = check_antenna(reciever_4, threat_pos)
	
	calc_threat(threat_angle)

func check_antenna(reciever: Node3D, threat_pos: Vector3) -> Vector2:
	var local_pos = reciever.to_local(threat_pos)
	var horizontal_angle = rad_to_deg(atan2(local_pos.x, -local_pos.z))
	var vertical_angle = rad_to_deg(atan2(local_pos.y, sqrt(local_pos.x * local_pos.x + local_pos.z * local_pos.z)))
	
	# Check if threat is in the cone
	if abs(horizontal_angle) > reciever_detection_cone / 2:
		return(Vector2.ZERO)
	elif abs(vertical_angle) > reciever_detection_cone / 2:
		return(Vector2.ZERO)
	
	return(Vector2(horizontal_angle, vertical_angle))

func make_noise(state):
	match state:
		threat_state.search:
			tone_2.play(4.5)
			tone_1.play(4.5)
		
		threat_state.track:
			track_timer.start()
			tone_2.play(4.4)
			await get_tree().create_timer(0.3).timeout
			tone_1.play(4.4)
		
		threat_state.launch:
			launch_timer.start()
			tone_2.play(4.85)
			await get_tree().create_timer(0.13).timeout
			tone_1.play(4.85)
			await get_tree().create_timer(0.13).timeout
			tone_2.play(4.8)
			tone_1.play(4.8)

func calc_threat(angle: Vector2):
	var new_threat: bool = true
	var time_now: int = Time.get_ticks_msec()
	
	for threat in tracked_threats:
		if threat.angle >= angle - Vector2(10.0, 10.0) and threat.angle <= angle + Vector2(10.0, 10.0):
			var new_threat_type: int = threat_state.none
			var time_diff: float = time_now - threat.last_ping
			if time_diff <= launch_max_time:
				new_threat_type = threat_state.launch
			elif time_diff <= track_max_time:
				new_threat_type = threat_state.track
			elif time_diff <= search_max_time:
				new_threat_type = threat_state.search
			
			threat.angle = angle
			threat.threat_type = new_threat_type
			threat.last_ping = time_now
			new_threat = false
	
	if new_threat == true:
		make_noise(threat_state.search)
		var threat_dict: Dictionary = {"angle": angle, "threat_type": threat_state.none, "last_ping": time_now}
		tracked_threats.append(threat_dict)
