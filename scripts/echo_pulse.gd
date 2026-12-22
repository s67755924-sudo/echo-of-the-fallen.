extends Node2D

var radius := 8.0
var max_radius := 420.0
var strength := 1.0
var lifetime := 0.0
var duration := 1.0
var tint := Color("#a8d9e8")

func launch(origin: Vector2, kind: int) -> void:
	global_position = origin
	var ranges := [150.0, 280.0, 460.0]
	var durations := [0.65, 0.9, 1.25]
	var strengths := [0.45, 0.72, 1.0]
	max_radius = ranges[kind]
	duration = durations[kind]
	strength = strengths[kind]
	set_process(true)

func _process(delta: float) -> void:
	lifetime += delta
	var t := clampf(lifetime / duration, 0.0, 1.0)
	radius = lerpf(8.0, max_radius, ease(t, -0.35))
	queue_redraw()
	if lifetime >= duration:
		queue_free()

func _draw() -> void:
	var alpha := (1.0 - lifetime / duration) * strength
	for ring in 3:
		var ring_radius := radius - ring * 13.0
		if ring_radius > 0.0:
			draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 96,
				Color(tint, alpha * (0.75 - ring * 0.18)), 2.0)
