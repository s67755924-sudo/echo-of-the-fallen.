extends CharacterBody2D
## The fallen angel: walk, run, jump and the light of his soul.
## The node's position is at his feet.

signal light_released(origin: Vector2)
signal hurt(health: int)
signal fell
signal stepped
signal jumped
signal landed

const Strip := preload("res://scripts/sprite_strip.gd")
const IDLE := preload("res://assets/hero/idle.png")
const WALK := preload("res://assets/hero/walk.png")
const RUN := preload("res://assets/hero/run.png")
const JUMP := preload("res://assets/hero/jump.png")
const GLOW := preload("res://assets/props/glow.png")

const WALK_SPEED := 150.0
const RUN_SPEED := 310.0
const ACCELERATION := 1500.0
const GRAVITY := 1700.0
const JUMP_VELOCITY := -690.0
const MAX_HEALTH := 3
const LIGHT_COOLDOWN := 3.0
const SPRITE_SCALE := 0.56
## Where the feet are inside one 440x460 frame.
const FEET := Vector2(283.0, 439.0)

var health := MAX_HEALTH
var controls_enabled := false
## Set by the on-screen joystick.
var touch_axis := 0.0
var touch_run := false
var light_cooldown := 0.0
var left_limit := 60.0
var right_limit := 4740.0

var _invulnerable := 0.0
var _jump_buffer := 0.0
var _coyote := 0.0
var _land_timer := 0.0
var _was_on_floor := true
var _visual: Node2D
var _sprite: AnimatedSprite2D
var _glow: Sprite2D
var _time := 0.0

func _ready() -> void:
	_glow = Sprite2D.new()
	_glow.texture = GLOW
	_glow.position = Vector2(0, -95)
	_glow.scale = Vector2(1.5, 1.5)
	_glow.modulate = Color(1.0, 0.86, 0.62, 0.12)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = additive
	add_child(_glow)

	var frames := SpriteFrames.new()
	Strip.add(frames, &"idle", IDLE, 8, 6.0)
	Strip.add(frames, &"walk", WALK, 8, 8.5)
	Strip.add(frames, &"run", RUN, 8, 12.0)
	Strip.add(frames, &"jump", JUMP, 8, 8.0, false)
	_visual = Node2D.new()
	_visual.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	add_child(_visual)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	_sprite.centered = false
	_sprite.offset = -FEET
	_visual.add_child(_sprite)
	_sprite.frame_changed.connect(_on_frame_changed)
	_sprite.play(&"idle")

func _physics_process(delta: float) -> void:
	_time += delta
	light_cooldown = maxf(0.0, light_cooldown - delta)
	_invulnerable = maxf(0.0, _invulnerable - delta)

	var axis := 0.0
	var running := false
	if controls_enabled:
		axis = Input.get_axis("move_left", "move_right")
		running = Input.is_action_pressed("run")
		if is_zero_approx(axis):
			axis = touch_axis
			running = touch_run

	var target := 0.0
	if not is_zero_approx(axis):
		target = signf(axis) * (RUN_SPEED if running else WALK_SPEED)
	velocity.x = move_toward(velocity.x, target, ACCELERATION * delta)
	velocity.y += GRAVITY * delta

	_coyote = 0.1 if is_on_floor() else maxf(0.0, _coyote - delta)
	if _jump_buffer > 0.0 and _coyote > 0.0 and controls_enabled:
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0
		jumped.emit()
	_jump_buffer = maxf(0.0, _jump_buffer - delta)

	move_and_slide()
	position.x = clampf(position.x, left_limit, right_limit)

	if not is_zero_approx(axis):
		_visual.scale.x = SPRITE_SCALE * signf(axis)
	_update_animation(delta)

	_visual.modulate.a = 0.45 if _invulnerable > 0.0 and fmod(_invulnerable, 0.2) > 0.1 else 1.0
	_glow.modulate.a = 0.12 + 0.03 * sin(_time * 2.0) + (0.0 if light_cooldown > 0.0 else 0.05)

func jump() -> void:
	if controls_enabled:
		_jump_buffer = 0.14

func release_light() -> bool:
	if not controls_enabled or light_cooldown > 0.0:
		return false
	light_cooldown = LIGHT_COOLDOWN
	light_released.emit(global_position + Vector2(0, -95))
	return true

func facing() -> float:
	return signf(_visual.scale.x)

func face(direction: float) -> void:
	if not is_zero_approx(direction):
		_visual.scale.x = SPRITE_SCALE * signf(direction)

func take_hit(from_x: float) -> void:
	if _invulnerable > 0.0 or not controls_enabled:
		return
	health -= 1
	_invulnerable = 1.8
	var away := signf(global_position.x - from_x)
	if is_zero_approx(away):
		away = -facing()
	velocity = Vector2(away * 330.0, -270.0)
	hurt.emit(health)
	if health <= 0:
		fell.emit()

func restore() -> void:
	health = MAX_HEALTH
	velocity = Vector2.ZERO
	_invulnerable = 1.0

func animation_name() -> StringName:
	return _sprite.animation

func _update_animation(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		_land_timer = 0.18
		landed.emit()
	_was_on_floor = on_floor
	_land_timer = maxf(0.0, _land_timer - delta)

	var speed := absf(velocity.x)
	if not on_floor:
		var frame := 5
		if velocity.y < -420.0:
			frame = 2
		elif velocity.y < -150.0:
			frame = 3
		elif velocity.y < 130.0:
			frame = 4
		_show_jump_frame(frame)
	elif _land_timer > 0.0 and speed < 20.0:
		_show_jump_frame(6 if _land_timer > 0.08 else 7)
	elif speed > 200.0:
		_play(&"run")
	elif speed > 12.0:
		_play(&"walk")
	else:
		_play(&"idle")

func _play(anim: StringName) -> void:
	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)

func _show_jump_frame(frame: int) -> void:
	if _sprite.animation != &"jump":
		_sprite.animation = &"jump"
	_sprite.pause()
	_sprite.frame = frame

func _on_frame_changed() -> void:
	var moving := _sprite.animation == &"walk" or _sprite.animation == &"run"
	if moving and is_on_floor() and (_sprite.frame == 0 or _sprite.frame == 4):
		stepped.emit()
