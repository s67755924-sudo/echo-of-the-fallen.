extends Node2D

const STALKER_ART = preload("res://assets/shadow_stalker.svg")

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
	var alpha := 0.9 if revealed else 0.24
	var sway := sin(_phase * 2.1) * 5.0
	draw_texture_rect(STALKER_ART, Rect2(-72.0 + sway, -75.0, 144.0, 192.0),
		false, Color(1.0, 1.0, 1.0, alpha))
	if revealed:
		draw_circle(Vector2(-9.0 + sway, -21.0), 5.0, Color(0.65, 0.08, 0.2, 0.38))
		draw_circle(Vector2(14.0 + sway, -21.0), 5.0, Color(0.65, 0.08, 0.2, 0.38))
		draw_circle(Vector2(-9.0 + sway, -21.0), 2.0, Color("#f0a0ad"))
		draw_circle(Vector2(14.0 + sway, -21.0), 2.0, Color("#f0a0ad"))
	if _stun_timer > 0.0:
		draw_arc(Vector2(sway, -78), 22.0, 0.1, PI - 0.1, 24, Color("#a8d9e8", 0.8), 2.0)
