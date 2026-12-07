extends Node
## AudioManager (autoload)
## Pooled 2D/3D audio playback. Streams are generated placeholder WAVs located in
## res://assets/audio/ and can be swapped for licensed recordings without code changes.

const AUDIO_DIR := "res://assets/audio"
const POOL_SIZE_2D := 6
const POOL_SIZE_3D := 10

var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _streams: Dictionary = {}
var _next_2d := 0
var _next_3d := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE_2D:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool_2d.append(p)
	for i in POOL_SIZE_3D:
		var p3 := AudioStreamPlayer3D.new()
		p3.bus = "Master"
		p3.max_distance = 180.0
		p3.unit_size = 12.0
		add_child(p3)
		_pool_3d.append(p3)
	_preload_streams()


func _preload_streams() -> void:
	for stream_name in ["shot_m24", "shot_barrett", "reload", "footstep", "impact", "ui_click", "mission_alert", "wind"]:
		var path := "%s/%s.wav" % [AUDIO_DIR, stream_name]
		if ResourceLoader.exists(path):
			_streams[stream_name] = load(path)


func set_master_volume(value: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(value, 0.0, 1.0)))


func set_sfx_volume(value: float) -> void:
	var idx := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(value, 0.0, 1.0)))


func play(name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var stream: AudioStream = _streams.get(name)
	if stream == null:
		return
	var player := _pool_2d[_next_2d]
	_next_2d = (_next_2d + 1) % POOL_SIZE_2D
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func play_at(name: String, position: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var stream: AudioStream = _streams.get(name)
	if stream == null:
		return
	var player := _pool_3d[_next_3d]
	_next_3d = (_next_3d + 1) % POOL_SIZE_3D
	player.global_position = position
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func is_loaded(name: String) -> bool:
	return _streams.has(name)
