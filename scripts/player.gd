extends CharacterBody2D

signal echo_requested(kind: int, origin: Vector2)
signal status_changed(energy: float, focus: float, hearing: float, health: float)

@export var move_speed := 190.0
var energy := 100.0
var focus := 100.0
var hearing := 0.0
var health := 100.0
var _pulse_cooldown := 0.0
var _recovery_clock := 0.0
var _breath := 0.0
var _damage_cooldown := 0.0
var controls_enabled := true

func _ready() -> void:
	status_changed.emit(energy, focus, hearing, health)

func _physics_process(delta: float) -> void:
	_breath += delta
	_pulse_cooldown = maxf(0.0, _pulse_cooldown - delta)
	_damage_cooldown = maxf(0.0, _damage_cooldown - delta)
	_recovery_clock += delta
	if _recovery_clock >= 1.0:
		_recovery_clock = 0.0
		energy = minf(100.0, energy + 1.5)
		hearing = maxf(0.0, hearing - 2.0)
		focus = minf(100.0, focus + 0.7)
		status_changed.emit(energy, focus, hearing, health)
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down") if controls_enabled else Vector2.ZERO
	velocity = direction * move_speed
	move_and_slide()
	position.x = clampf(position.x, 70.0, 650.0)
	position.y = clampf(position.y, 350.0, 1080.0)
	queue_redraw()
	if not controls_enabled:
		return
	if Input.is_action_just_pressed("echo_short"):
		request_echo(0)
	elif Input.is_action_just_pressed("echo_medium"):
		request_echo(1)
	elif Input.is_action_just_pressed("echo_long"):
		request_echo(2)

func request_echo(kind: int) -> void:
	if kind < 0 or kind > 2 or _pulse_cooldown > 0.0:
		return
	var costs := [4.0, 10.0, 20.0]
	if energy < costs[kind]:
		return
	energy -= costs[kind]
	focus = maxf(0.0, focus - [1.0, 4.0, 9.0][kind])
	hearing = minf(100.0, hearing + [5.0, 16.0, 32.0][kind])
	_pulse_cooldown = [0.35, 0.8, 1.4][kind]
	status_changed.emit(energy, focus, hearing, health)
	echo_requested.emit(kind, global_position)

func apply_damage(amount: float) -> void:
	if _damage_cooldown > 0.0:
		return
	health = maxf(0.0, health - amount)
	_damage_cooldown = 1.1
	if health <= 0.0:
		health = 100.0
		energy = 65.0
		focus = 55.0
		hearing = 35.0
		global_position = Vector2(360, 850)
	status_changed.emit(energy, focus, hearing, health)

func _draw() -> void:
	var breath := sin(_breath * 1.8) * 1.5
	draw_colored_polygon(PackedVector2Array([
		Vector2(-5, -12), Vector2(-30, -23), Vector2(-47, -13),
		Vector2(-35, -7), Vector2(-49, 1), Vector2(-25, 4), Vector2(-8, 7)
	]), Color("#39313f"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(5, -12), Vector2(30, -23), Vector2(47, -13),
		Vector2(35, -7), Vector2(49, 1), Vector2(25, 4), Vector2(8, 7)
	]), Color("#39313f"))
	draw_line(Vector2(-28, -15), Vector2(-11, 1), Color("#74677a"), 1.5)
	draw_line(Vector2(28, -15), Vector2(11, 1), Color("#74677a"), 1.5)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9, -9 + breath), Vector2(9, -9 + breath),
		Vector2(16, 29), Vector2(4, 23), Vector2(-3, 32), Vector2(-16, 24)
	]), Color("#17131d"))
	draw_circle(Vector2(0, -20 + breath), 10, Color("#c9c0cc"))
	draw_arc(Vector2(0, -20 + breath), 10, 0.15, PI - 0.15, 24, Color("#70677a"), 2.0)
	draw_line(Vector2(-9, -21 + breath), Vector2(9, -21 + breath), Color("#29232f"), 4.0)
	draw_arc(Vector2(0, -38 + breath), 13, PI + 0.2, TAU - 0.25, 32,
		Color("#aa916b", 0.75), 2.0)
	draw_line(Vector2(-12, -38 + breath), Vector2(-15, -42 + breath), Color("#aa916b"), 2.0)
