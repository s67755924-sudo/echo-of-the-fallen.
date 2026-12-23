extends Node2D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const HUD_SCRIPT := preload("res://scripts/mobile_hud.gd")
const EchoPulse = preload("res://scripts/echo_pulse.gd")
const STALKER_SCRIPT = preload("res://scripts/shadow_stalker.gd")

var player: CharacterBody2D
var pulse_layer: Node2D
var hud: CanvasLayer
var stalker
var world_time := 0.0
var flower_found := false
var gate_open := false
var echo_reveal := 0.0

const FLOWER_POSITION := Vector2(525, 735)
const GATE_POSITION := Vector2(360, 250)

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#08070d"))
	_configure_input()
	pulse_layer = Node2D.new()
	pulse_layer.name = "EchoPulses"
	add_child(pulse_layer)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(360, 850)
	add_child(player)
	player.echo_requested.connect(_on_echo_requested)
	hud = HUD_SCRIPT.new()
	add_child(hud)
	hud.echo_pressed.connect(_on_hud_echo)
	hud.interact_pressed.connect(_interact)
	player.status_changed.connect(hud.update_status)
	hud.show_message("Я всё ещё слышу тебя. Или это место научилось говорить твоим голосом?", 7.0)
	_build_environment()

func _configure_input() -> void:
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_left", KEY_LEFT)
	_add_key_action("move_right", KEY_D)
	_add_key_action("move_right", KEY_RIGHT)
	_add_key_action("move_up", KEY_W)
	_add_key_action("move_up", KEY_UP)
	_add_key_action("move_down", KEY_S)
	_add_key_action("move_down", KEY_DOWN)
	_add_key_action("echo_short", KEY_1)
	_add_key_action("echo_medium", KEY_2)
	_add_key_action("echo_long", KEY_3)
	_add_key_action("interact", KEY_E)

func _add_key_action(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _process(delta: float) -> void:
	world_time += delta
	echo_reveal = maxf(0.0, echo_reveal - delta * 0.38)
	if Input.is_action_just_pressed("interact"):
		_interact()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(24, 150, 672, 1000), Color("#100d17"), true)
	draw_rect(Rect2(43, 168, 634, 965), Color("#17121d"), false, 4.0)
	for i in range(7):
		var y := 260.0 + i * 128.0
		var sway := sin(world_time * 0.22 + i * 1.7) * 5.0
		draw_line(Vector2(62 + sway, y), Vector2(658 - sway, y + sin(i) * 9.0),
			Color(0.42, 0.34, 0.47, 0.12), 2.0)
	for x in [92.0, 620.0]:
		draw_rect(Rect2(x - 15, 195, 30, 790), Color("#211a29"), true)
		draw_line(Vector2(x - 8, 205), Vector2(x - 8, 970), Color("#51415a"), 2.0)
		for y in range(280, 950, 150):
			draw_line(Vector2(x - 15, y), Vector2(x + 13, y - 8), Color("#08070d"), 4.0)
	for i in range(11):
		var x := 58.0 + i * 59.0
		draw_line(Vector2(x, 1095), Vector2(x + 24 + sin(i) * 9, 1128),
			Color("#55475b"), 2.0)
	var gate_color := Color("#b49b69", 0.75) if gate_open else Color("#5d4b68", 0.8)
	draw_rect(Rect2(268, 176, 184, 145), Color("#08070d"), true)
	draw_arc(Vector2(360, 245), 92, PI, TAU, 48, gate_color, 5.0)
	draw_line(Vector2(270, 245), Vector2(450, 245), gate_color, 3.0)
	if not gate_open:
		draw_line(Vector2(360, 175), Vector2(360, 318), Color("#34283d"), 8.0)
		for i in range(5):
			draw_line(Vector2(285 + i * 37, 260), Vector2(285 + i * 37, 314),
				Color("#403347"), 3.0)
	else:
		draw_circle(Vector2(360, 245), 44 + sin(world_time * 2.0) * 4.0,
			Color(0.77, 0.63, 0.38, 0.12))
	if not flower_found:
		var glow := 0.12 + echo_reveal * 0.48
		draw_circle(FLOWER_POSITION, 27, Color(0.84, 0.72, 0.48, glow))
		for i in range(6):
			var angle := TAU * float(i) / 6.0
			var petal := FLOWER_POSITION + Vector2(cos(angle), sin(angle)) * 12.0
			draw_circle(petal, 7.0, Color("#c9b8d5", 0.35 + glow))
		draw_circle(FLOWER_POSITION, 4.0, Color("#e8d5a0"))
	if echo_reveal > 0.0:
		for i in range(4):
			var px := 170.0 + i * 120.0
			draw_arc(Vector2(px, 500), 18 + i * 3, 0.2, 2.8,
				20, Color(0.62, 0.82, 0.9, echo_reveal * 0.8), 2.0)
	draw_line(Vector2(43, 1133), Vector2(677, 1133), Color("#68566d"), 3.0)

func _build_environment() -> void:
	var title := Label.new()
	title.text = "THE QUIET BELOW"
	title.position = Vector2(42, 82)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#b8adbd"))
	add_child(title)
	var subtitle := Label.new()
	subtitle.text = "ГЛАВА I · ПАДЕНИЕ"
	subtitle.position = Vector2(44, 112)
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color("#766a80"))
	add_child(subtitle)

func _on_echo_requested(kind: int, origin: Vector2) -> void:
	var pulse = EchoPulse.new()
	pulse_layer.add_child(pulse)
	pulse.launch(origin, kind)
	echo_reveal = [0.65, 1.5, 2.8][kind]
	if is_instance_valid(stalker) and stalker.active:
		stalker.react_to_echo(kind, origin)
	var lines := [
		"Короткий импульс. Камень отвечает шёпотом.",
		"Эхо уходит дальше. На стенах проступают знаки.",
		"Крик разрезает тишину. Где-то в темноте что-то услышало тебя."
	]
	hud.show_message(lines[kind], 3.0)

func _on_hud_echo(kind: int) -> void:
	player.request_echo(kind)

func _wake_stalker() -> void:
	if is_instance_valid(stalker):
		return
	stalker = Node2D.new()
	stalker.set_script(STALKER_SCRIPT)
	stalker.position = Vector2(360, 360)
	stalker.target = player
	add_child(stalker)
	stalker.player_caught.connect(_on_player_caught)
	hud.show_message("За спиной скребёт камень. Ты здесь не один.", 5.0)

func _on_player_caught() -> void:
	hud.show_message("Оно коснулось тебя. Тьма отступает, но ненадолго.", 3.0)

func _interact() -> void:
	if not is_instance_valid(player):
		return
	if not flower_found and player.global_position.distance_to(FLOWER_POSITION) < 100.0:
		flower_found = true
		_wake_stalker()
		hud.show_message("Засушенный цветок. Её любимый. «Не дай мне исчезнуть». За спиной что-то шевельнулось.", 6.0)
		queue_redraw()
		return
	if player.global_position.distance_to(GATE_POSITION) < 125.0:
		if flower_found and float(player.get("health")) > 0.0:
			gate_open = true
			hud.show_message("Камень размыкается. За ним город дышит, словно спящий зверь. Глава I завершена.", 7.0)
		else:
			hud.show_message("Ворота запечатаны. Здесь чего-то не хватает. Прислушайся к комнате.", 4.0)
		queue_redraw()
		return
	hud.show_message("Пальцы находят только холодный камень.", 2.0)
