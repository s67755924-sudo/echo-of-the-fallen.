extends CharacterBody2D

signal echo_requested(kind: int, origin: Vector2)
signal status_changed(energy: float, focus: float, hearing: float)

@export var move_speed := 190.0
var energy := 100.0
var focus := 100.0
var hearing := 0.0
var _pulse_cooldown := 0.0
var _recovery_clock := 0.0

func _ready() -> void:
	queue_redraw()
	status_changed.emit(energy, focus, hearing)

func _physics_process(delta: float) -> void:
	_pulse_cooldown = maxf(0.0, _pulse_cooldown - delta)
	_recovery_clock += delta
	if _recovery_clock >= 1.0:
		_recovery_clock = 0.0
		energy = minf(100.0, energy + 1.5)
		hearing = maxf(0.0, hearing - 2.0)
		focus = minf(100.0, focus + 0.7)
		status_changed.emit(energy, focus, hearing)
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * move_speed
	move_and_slide()
	if Input.is_action_just_pressed("echo_short"):
		request_echo(0)
	elif Input.is_action_just_pressed("echo_medium"):
		request_echo(1)
	elif Input.is_action_just_pressed("echo_long"):
		request_echo(2)

func request_echo(kind: int) -> void:
	if _pulse_cooldown > 0.0:
		return
	var costs := [4.0, 10.0, 20.0]
	if energy < costs[kind]:
		return
	energy -= costs[kind]
	focus = maxf(0.0, focus - [1.0, 4.0, 9.0][kind])
	hearing = minf(100.0, hearing + [5.0, 16.0, 32.0][kind])
	_pulse_cooldown = [0.35, 0.8, 1.4][kind]
	status_changed.emit(energy, focus, hearing)
	echo_requested.emit(kind, global_position)

func _draw() -> void:
	# Temporary silhouette; production character art will replace this primitive.
	draw_circle(Vector2.ZERO, 15.0, Color("#d0c6d6"))
	draw_circle(Vector2(0, -18), 9.0, Color("#aaa0b5"))
	draw_arc(Vector2.ZERO, 22.0, 0.1, PI - 0.1, 24, Color("#766b83"), 2.0)
