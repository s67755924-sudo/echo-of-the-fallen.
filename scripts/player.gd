extends CharacterBody2D

signal echo_requested(kind: int, origin: Vector2)

@export var move_speed := 190.0
var energy := 100.0
var focus := 100.0
var hearing := 0.0
var _pulse_cooldown := 0.0

func _ready() -> void:
	queue_redraw()

func _physics_process(delta: float) -> void:
	_pulse_cooldown = maxf(0.0, _pulse_cooldown - delta)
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
	echo_requested.emit(kind, global_position)

func _draw() -> void:
	# Temporary silhouette; production character art will replace this primitive.
	draw_circle(Vector2.ZERO, 15.0, Color("#d0c6d6"))
	draw_circle(Vector2(0, -18), 9.0, Color("#aaa0b5"))
	draw_arc(Vector2.ZERO, 22.0, 0.1, PI - 0.1, 24, Color("#766b83"), 2.0)
