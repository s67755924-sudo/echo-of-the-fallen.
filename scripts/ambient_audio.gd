extends AudioStreamPlayer

const SAMPLE_RATE := 22050.0
var _phase := 0.0
var _bell_phase := 0.0
var _bell_remaining := 0.0
var _bell_duration := 0.0
var _bell_frequency := 330.0
var _bell_amplitude := 0.0

func _ready() -> void:
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = SAMPLE_RATE
	generator.buffer_length = 0.7
	stream = generator
	volume_db = -8.0
	play()

func _process(_delta: float) -> void:
	var playback := get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var frames := playback.get_frames_available()
	for i in range(frames):
		_phase += TAU * 54.0 / SAMPLE_RATE
		var breath := sin(_phase * 0.17 + sin(_phase * 0.031) * 0.8)
		var drone := sin(_phase) * 0.012 + sin(_phase * 1.493) * 0.006
		var air := breath * 0.004 + sin(_phase * 0.071) * 0.003
		var bell := 0.0
		if _bell_remaining > 0.0:
			_bell_phase += TAU * _bell_frequency / SAMPLE_RATE
			var envelope := _bell_remaining / maxf(_bell_duration, 0.001)
			bell = (sin(_bell_phase) + sin(_bell_phase * 2.71) * 0.22) * _bell_amplitude * envelope
			_bell_remaining = maxf(0.0, _bell_remaining - 1.0 / SAMPLE_RATE)
		var sample := clampf(drone + air + bell, -0.5, 0.5)
		playback.push_frame(Vector2(sample, sample))

func trigger_echo(kind: int) -> void:
	var frequencies := [440.0, 329.63, 220.0]
	var durations := [0.22, 0.42, 0.68]
	var amplitudes := [0.045, 0.065, 0.085]
	var index := clampi(kind, 0, 2)
	_bell_frequency = frequencies[index]
	_bell_duration = durations[index]
	_bell_remaining = durations[index]
	_bell_amplitude = amplitudes[index]
	_bell_phase = 0.0
