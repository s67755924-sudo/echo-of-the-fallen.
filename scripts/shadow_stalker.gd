extends Node2D

signal player_caught

var target: Node2D
var active := false
var revealed := false
var _reveal_timer := 0.0
var _stun_timer := 0.0
var _attack_cooldown := 0.0
var _alert_timer := 0.0
var _phase := 0.0
var _speed := 62.0

func _ready() -> void:
	active = true
	queue_redraw()

func _process(delta: float) -> void:
	_phase += delta
	_reveal_timer = maxf(0.0, _reveal_timer - delta)
	_stun_timer = maxf(0.0, _stun_timer - delta)
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_alert_timer = maxf(0.0, _alert_timer - delta)
	if _reveal_timer <= 0.0:
		revealed = false
	if not is_instance_valid(target) or _stun_timer > 0.0:
		queue_redraw()
		return
	var distance := global_position.distance_to(target.global_position)
	var direction := (target.global_position - global_position).normalized()
	var current_speed := _speed if _alert_timer <= 0.0 else 112.0
	if distance > 42.0:
		global_position += direction * current_speed * delta
	elif _attack_cooldown <= 0.0 and target.has_method("apply_damage"):
		target.apply_damage(18.0)
		_attack_cooldown = 1.25
		player_caught.emit()
	queue_redraw()

func react_to_echo(kind: int, origin: Vector2) -> void:
	match kind:
		0:
			_reveal_timer = 2.5
			revealed = true
		1:
			if global_position.distance_to(origin) < 340.0:
				_stun_timer = 1.8
				_reveal_timer = 2.5
				revealed = true
		2:
			_alert_timer = 4.0
			revealed = true
			_reveal_timer = 4.0

func _draw() -> void:
	var alpha := 0.88 if revealed else 0.24
	var sway := sin(_phase * 2.1) * 5.0
	var ink := Color(0.015, 0.008, 0.025, alpha)
	var edge := Color(0.35, 0.12, 0.24, alpha * 0.85)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-12 + sway, -42), Vector2(12 + sway, -42),
		Vector2(20, -8), Vector2(13, 15), Vector2(25, 55),
		Vector2(7, 42), Vector2(0, 67), Vector2(-8, 42),
		Vector2(-26, 58), Vector2(-15, 12), Vector2(-22, -8)
	]), ink)
	draw_arc(Vector2(sway, -39), 13, PI, TAU, 24, edge, 2.0)
	draw_line(Vector2(-16, -5), Vector2(-29, 34), edge, 3.0)
	draw_line(Vector2(16, -5), Vector2(29, 34), edge, 3.0)
	if revealed:
		draw_circle(Vector2(-5 + sway, -40), 2.0, Color("#c66a83"))
		draw_circle(Vector2(5 + sway, -40), 2.0, Color("#c66a83"))
