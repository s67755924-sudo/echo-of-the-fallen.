extends Node
## Plays the music of both worlds and short sounds from assets/audio/.

const FOLDER := "res://assets/audio/"
const SOUNDS := ["bell", "disperse", "gate", "hurt", "jump", "key", "land", "lantern",
	"light", "pickup", "step1", "step2", "tap", "wrong"]

var _present: AudioStreamPlayer
var _memory: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _streams := {}
var _next := 0
var _step := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_present = _looping(FOLDER + "ambient_present.wav", -9.0)
	_memory = _looping(FOLDER + "ambient_memory.wav", -60.0)
	for i in range(8):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_pool.append(player)
	for sound in SOUNDS:
		_streams[sound] = load(FOLDER + sound + ".wav")
	# Optional real recording: add the file and it plays in every memory.
	for extension in [".ogg", ".mp3", ".wav"]:
		if ResourceLoader.exists(FOLDER + "children_laugh" + extension):
			_streams["children_laugh"] = load(FOLDER + "children_laugh" + extension)

func _looping(path: String, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = volume
	add_child(player)
	player.finished.connect(player.play)
	player.play()
	return player

func play(sound: String, volume := 0.0, pitch := 1.0) -> void:
	if not _streams.has(sound):
		return
	var player: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	player.stream = _streams[sound]
	player.volume_db = volume
	player.pitch_scale = pitch
	player.play()

func footstep() -> void:
	_step = 1 - _step
	play("step1" if _step == 0 else "step2", -12.0, randf_range(0.92, 1.08))

func to_memory(on: bool, seconds := 2.0) -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_memory, "volume_db", -6.0 if on else -60.0, seconds)
	tween.tween_property(_present, "volume_db", -60.0 if on else -9.0, seconds)
	if on:
		play("children_laugh", -4.0)
