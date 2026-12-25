extends Node2D
## The visible flash of the hero's soul.

const GLOW := preload("res://assets/props/glow.png")
const DURATION := 0.75

var radius := 270.0
var _age := 0.0
var _glow: Sprite2D

func _ready() -> void:
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive
	_glow = Sprite2D.new()
	_glow.texture = GLOW
	_glow.material = additive
	add_child(_glow)

func _process(delta: float) -> void:
	_age += delta
	var k := clampf(_age / DURATION, 0.0, 1.0)
	var size := radius * 2.0 / 256.0
	_glow.scale = Vector2.ONE * size * lerpf(0.25, 1.15, ease(k, 0.4))
	_glow.modulate = Color(1.0, 0.85, 0.55, 0.85 * (1.0 - k))
	queue_redraw()
	if _age >= DURATION:
		queue_free()

func _draw() -> void:
	var k := clampf(_age / DURATION, 0.0, 1.0)
	var r := radius * ease(k, 0.35)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 96, Color(1.0, 0.9, 0.68, 0.7 * (1.0 - k)), 4.0, true)
	draw_arc(Vector2.ZERO, r * 0.82, 0.0, TAU, 96, Color(1.0, 0.82, 0.5, 0.35 * (1.0 - k)), 2.0, true)
