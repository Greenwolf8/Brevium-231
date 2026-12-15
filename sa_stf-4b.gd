extends Node

enum threat_state {none, search, track, launch}
var threats: Array = []
var launched: bool = false

var tracked_emitters: Dictionary = {}
# Amounts of max tiem allowed between pulses for it to be considered each
@export var search_max_time: float
@export var track_max_time: float
@export var launch_max_time: float

# Audios
@onready var tone_1: AudioStreamPlayer3D = $tone_1
@onready var tone_2: AudioStreamPlayer3D = $tone_2
@onready var tone_3: AudioStreamPlayer3D = $tone_3

# Timers
@onready var track_timer: Timer = $track_timer
@onready var launch_timer: Timer = $launch_timer

func _ready() -> void:
	ping_rwr("123456")
	await get_tree().create_timer(2).timeout
	threats = [threat_state.track]
	await get_tree().create_timer(3).timeout
	threats = [threat_state.track, threat_state.launch]

func _process(delta: float) -> void:
	var launching: bool = false
	if threats.has(threat_state.launch):
		launching = true
	
	for threat in threats:
		match threat:
			threat_state.launch:
				if launch_timer.is_stopped():
					make_noise(threat)
					return
			threat_state.track:
				if launching:
					continue
				if track_timer.is_stopped():
					make_noise(threat)

func ping_rwr(ping_id):
	var now: float = Time.get_ticks_msec()
	var state: int = threat_state.search
	if not tracked_emitters.has(ping_id):
		tracked_emitters[ping_id] = {"last_ping": now, "state": state}
		make_noise(state)

func make_noise(state):
	match state:
		threat_state.search:
			tone_2.play(4.5)
			tone_1.play(4.5)
			await get_tree().create_timer(0.28).timeout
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
