extends Node2D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const EchoPulse = preload("res://scripts/echo_pulse.gd")

var player: CharacterBody2D
var pulse_layer: Node2D
var world_time := 0.0

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#08070d"))
	pulse_layer = Node2D.new()
	pulse_layer.name = "EchoPulses"
	add_child(pulse_layer)
	_build_environment()
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(360, 850)
	add_child(player)
	player.echo_requested.connect(_on_echo_requested)

func _process(delta: float) -> void:
	world_time += delta
	queue_redraw()

func _draw() -> void:
	# A sparse, hand-drawn-feeling chamber; the echo reveals its geometry.
	for i in range(9):
		var y := 210.0 + i * 105.0
		draw_line(Vector2(70 + sin(world_time * 0.25 + i) * 5, y),
			Vector2(650, y + sin(i * 0.7) * 8), Color(0.19, 0.17, 0.23, 0.16), 2.0)
	draw_rect(Rect2(36, 140, 648, 1000), Color(0.08, 0.07, 0.11, 0.25), false, 3.0)
	draw_line(Vector2(36, 1140), Vector2(684, 1140), Color("#51465b"), 3.0)

func _build_environment() -> void:
	var label := Label.new()
	label.text = "THE QUIET BELOW"
	label.position = Vector2(44, 70)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color("#b8adbd"))
	add_child(label)

func _on_echo_requested(kind: int, origin: Vector2) -> void:
	var pulse = EchoPulse.new()
	pulse_layer.add_child(pulse)
	pulse.launch(origin, kind)
