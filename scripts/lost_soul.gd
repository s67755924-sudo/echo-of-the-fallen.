extends Node2D
## A soul of someone who got lost. Wanders, hunts the warmth of the hero,
## burns away in the light of his soul and gathers again later.
## The node's position is at its feet.

signal dispersed

enum State { DRIFT, CHASE, RECOIL, GONE }

const Strip := preload("res://scripts/sprite_strip.gd")
const WALK := preload("res://assets/characters/lost_soul.png")
const DISPERSE := preload("res://assets/characters/soul_disperse.png")

const SCALE := 0.7
const SIGHT := 360.0
const LEASH := 520.0
const SPEED := 108.0
const REFORM_TIME := 9.0

var target: CharacterBody2D
var home := Vector2.ZERO
var active := false
var state: State = State.DRIFT

var _time := 0.0
var _timer := 0.0
var _facing := -1.0
var _body: AnimatedSprite2D

func _ready() -> void:
	home = position
	var frames := SpriteFrames.new()
	Strip.add(frames, &"walk", WALK, 8, 9.0)
	Strip.add(frames, &"disperse", DISPERSE, 8, 9.0, false)
	_body = AnimatedSprite2D.new()
	_body.sprite_frames = frames
	_body.offset = Vector2(0, -170)
	_body.scale = Vector2(SCALE, SCALE)
	add_child(_body)
	_body.animation_finished.connect(_on_animation_finished)
	_body.play(&"walk")

func _process(delta: float) -> void:
	_time += delta
	if not active or not is_instance_valid(target):
		return
	if state == State.GONE:
		_timer -= delta
		if _timer <= 0.0:
			_reform()
		return
	_body.position.y = sin(_time * 2.3) * 5.0
	var gap := target.position.x - position.x
	var in_territory := absf(target.position.x - home.x) < LEASH
	match state:
		State.DRIFT:
			_walk_towards(home.x + sin(_time * 0.5) * 160.0, SPEED * 0.5, delta)
			if absf(gap) < SIGHT and in_territory:
				state = State.CHASE
		State.CHASE:
			_walk_towards(target.position.x, SPEED, delta)
			# A jump carries the hero over it.
			if absf(gap) < 62.0 and target.position.y > position.y - 90.0:
				target.take_hit(position.x)
				state = State.RECOIL
				_timer = 1.4
			elif not in_territory:
				state = State.DRIFT
		State.RECOIL:
			_timer -= delta
			position.x -= _facing * SPEED * 0.6 * delta
			if _timer <= 0.0:
				state = State.CHASE

func _walk_towards(goal: float, speed: float, delta: float) -> void:
	var before := position.x
	position.x = move_toward(position.x, goal, speed * delta)
	if absf(position.x - before) > 0.2:
		_facing = signf(position.x - before)
	# The painting faces left.
	_body.scale.x = -SCALE * _facing

## Called when the hero's light reaches this point.
func light_from(origin: Vector2, radius: float) -> bool:
	if state == State.GONE or (position + Vector2(0, -100)).distance_to(origin) > radius:
		return false
	state = State.GONE
	_timer = REFORM_TIME
	_body.play(&"disperse")
	dispersed.emit()
	return true

func is_gone() -> bool:
	return state == State.GONE

func reset() -> void:
	position = home
	state = State.DRIFT
	_body.visible = true
	_body.modulate.a = 1.0
	_body.play(&"walk")

func _reform() -> void:
	reset()
	_body.modulate.a = 0.0
	create_tween().tween_property(_body, "modulate:a", 1.0, 1.4)

func _on_animation_finished() -> void:
	if state == State.GONE:
		_body.visible = false
