extends Node2D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const HUD_SCRIPT := preload("res://scripts/mobile_hud.gd")
const DIALOGUE_SCRIPT := preload("res://scripts/dialogue_box.gd")
const SAVE_SCRIPT = preload("res://scripts/save_manager.gd")
const EchoPulse = preload("res://scripts/echo_pulse.gd")
const STALKER_SCRIPT = preload("res://scripts/shadow_stalker.gd")
const BACKGROUND_TEXTURE = preload("res://assets/chapter_01_sanctuary.svg")
const TITLE_SCRIPT = preload("res://scripts/title_screen.gd")
const AMBIENT_SCRIPT = preload("res://scripts/ambient_audio.gd")

const FLOWER_POSITION := Vector2(525, 735)
const GATE_POSITION := Vector2(360, 250)
const RESONATORS := [Vector2(180, 600), Vector2(360, 500), Vector2(540, 600)]

var player: CharacterBody2D
var pulse_layer: Node2D
var hud: CanvasLayer
var dialogue: CanvasLayer
var title_screen: CanvasLayer
var ambient_audio: AudioStreamPlayer
var stalker
var world_time := 0.0
var flower_found := false
var gate_open := false
var echo_reveal := 0.0
var puzzle_step := 0
var chapter_complete := false
var _dialogue_action := ""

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

	ambient_audio = AudioStreamPlayer.new()
	ambient_audio.set_script(AMBIENT_SCRIPT)
	add_child(ambient_audio)

	hud = HUD_SCRIPT.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.echo_pressed.connect(_on_hud_echo)
	hud.interact_pressed.connect(_interact)
	hud.pause_requested.connect(_toggle_pause)
	hud.resume_requested.connect(_resume_from_pause)
	hud.restart_requested.connect(_restart_chapter)
	player.status_changed.connect(hud.update_status)

	dialogue = DIALOGUE_SCRIPT.new()
	add_child(dialogue)
	dialogue.finished.connect(_on_dialogue_finished)
	_build_environment()
	_load_progress()
	_update_objective()
	player.controls_enabled = false
	title_screen = TITLE_SCRIPT.new()
	title_screen.has_save = not SAVE_SCRIPT.read_progress().is_empty()
	add_child(title_screen)
	title_screen.start_requested.connect(_on_start_requested)

func _on_start_requested(new_game: bool) -> void:
	if is_instance_valid(title_screen):
		title_screen.queue_free()
	if new_game:
		if is_instance_valid(stalker):
			stalker.queue_free()
		stalker = null
		flower_found = false
		puzzle_step = 0
		gate_open = false
		chapter_complete = false
		player.global_position = Vector2(360, 850)
		SAVE_SCRIPT.erase()
	_update_objective()
	if chapter_complete:
		_show_dialogue("end")
	elif flower_found:
		_wake_stalker()
		player.controls_enabled = true
		hud.show_message("Ты вернулся в зал. Цветок всё ещё хранит её голос.", 5.0)
	else:
		_show_dialogue("opening")

func _toggle_pause() -> void:
	if dialogue.is_active() or is_instance_valid(title_screen):
		return
	if get_tree().paused:
		_resume_from_pause()
	else:
		get_tree().paused = true
		hud.show_pause()

func _resume_from_pause() -> void:
	get_tree().paused = false
	hud.hide_pause()

func _restart_chapter() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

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
	if not dialogue.is_active() and Input.is_action_just_pressed("interact"):
		_interact()
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(BACKGROUND_TEXTURE, Rect2(0, 0, 720, 1280), false)

	# The sealed threshold is painted over the rose window.
	var gate_color := Color("#c6a978", 0.9) if gate_open else Color("#67566e", 0.95)
	_draw_arch(Vector2(360, 330), 112, 165, gate_color)
	draw_rect(Rect2(268, 244, 184, 90), Color("#0a0810"), true)
	if not gate_open:
		draw_line(Vector2(278, 245), Vector2(278, 328), Color("#4b3b52"), 5.0)
		draw_line(Vector2(442, 245), Vector2(442, 328), Color("#4b3b52"), 5.0)
		for i in range(5):
			var gx := 292.0 + i * 34.0
			draw_line(Vector2(gx, 250), Vector2(gx, 326), Color("#382b40"), 4.0)
		draw_line(Vector2(272, 293), Vector2(448, 293), Color("#382b40"), 4.0)
	else:
		for ring in range(5):
			draw_arc(Vector2(360, 292), 30.0 + ring * 13.0, PI, TAU, 48,
				Color(0.88, 0.73, 0.48, 0.22 - ring * 0.035), 3.0)

	for i in range(RESONATORS.size()):
		_draw_resonator(RESONATORS[i], i, i < puzzle_step)

	if not flower_found:
		var glow := 0.12 + echo_reveal * 0.42
		for ring in range(4):
			draw_circle(FLOWER_POSITION, 25.0 + ring * 11.0,
				Color(0.85, 0.69, 0.45, glow * (0.18 - ring * 0.03)))
		draw_line(FLOWER_POSITION + Vector2(0, 8), FLOWER_POSITION + Vector2(0, 34),
			Color("#7e916e"), 3.0)
		for i in range(6):
			var angle := TAU * float(i) / 6.0
			var petal := FLOWER_POSITION + Vector2(cos(angle), sin(angle)) * 12.0
			draw_circle(petal, 7.0, Color(0.79, 0.72, 0.84, 0.75 + glow * 0.2))
		draw_circle(FLOWER_POSITION, 4.0, Color("#ead5a0"))

	for i in range(24):
		var dx := fposmod(float(i) * 97.0 + world_time * (3.0 + float(i % 3)), 660.0) + 30.0
		var dy := 300.0 + fposmod(float(i) * 61.0 + sin(world_time + i) * 14.0, 720.0)
		draw_circle(Vector2(dx, dy), 1.0 + float(i % 2), Color("#d5c6db", 0.14))
	if echo_reveal > 0.0:
		for i in range(5):
			var px := 140.0 + i * 110.0
			draw_arc(Vector2(px, 510), 20 + i * 4, 0.1, 2.9, 28,
				Color(0.62, 0.82, 0.9, echo_reveal * 0.45), 2.0)

func _draw_resonator(pos: Vector2, index: int, activated: bool) -> void:
	var colors := [Color("#a8d9e8"), Color("#c7b1d5"), Color("#d5b77f")]
	var tint: Color = colors[index]
	var pulse := sin(world_time * 1.7 + index) * 2.0
	var glow := 0.14 if not activated else 0.42
	draw_circle(pos, 24.0 + pulse, Color(tint.r, tint.g, tint.b, glow * 0.16))
	draw_arc(pos, 16.0 + pulse, 0, TAU, 32, Color(tint.r, tint.g, tint.b, 0.8), 2.0)
	draw_circle(pos, 5.0, Color(tint.r, tint.g, tint.b, 0.85 if activated else 0.4))
	draw_line(pos + Vector2(0, -17), pos + Vector2(0, 17), Color("#b7a8be", 0.5), 1.5)
	draw_line(pos + Vector2(-14, 0), pos + Vector2(14, 0), Color("#b7a8be", 0.5), 1.5)
	if activated:
		draw_arc(pos, 31.0, PI, TAU, 32, Color(tint.r, tint.g, tint.b, 0.7), 2.0)

func _draw_arch(center: Vector2, width: float, height: float, color: Color) -> void:
	var base := center.y + height * 0.5
	var top := center.y - height * 0.5
	draw_line(Vector2(center.x - width * 0.5, base), Vector2(center.x - width * 0.5, top + width * 0.5), color, 5.0)
	draw_line(Vector2(center.x + width * 0.5, base), Vector2(center.x + width * 0.5, top + width * 0.5), color, 5.0)
	draw_arc(Vector2(center.x, top + width * 0.5), width * 0.5, PI, TAU, 48, color, 5.0)
	draw_line(Vector2(center.x - width * 0.5 - 8, base), Vector2(center.x + width * 0.5 + 8, base), color, 5.0)

func _build_environment() -> void:
	var title := Label.new()
	title.text = "THE QUIET BELOW"
	title.position = Vector2(42, 82)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#c5b6ca"))
	add_child(title)
	var subtitle := Label.new()
	subtitle.text = "ГЛАВА I · ПАДЕНИЕ"
	subtitle.position = Vector2(44, 112)
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color("#8d7a93"))
	add_child(subtitle)

func _show_dialogue(action: String) -> void:
	_dialogue_action = action
	player.controls_enabled = false
	var lines: Array = []
	match action:
		"opening":
			lines = [
				{"speaker": "ОН", "text": "Я всё ещё слышу тебя."},
				{"speaker": "ОН", "text": "Или это место научилось говорить твоим голосом?"},
				{"speaker": "ВОСПОМИНАНИЕ", "text": "Ты всегда путал эхо с ответом."},
				{"speaker": "ОН", "text": "Тогда дай мне ошибиться ещё раз."},
				{"speaker": "ОН", "text": "Три колокола хранят ритм этого места. Слушай, как долго умирает каждый звук."}
			]
		"flower":
			lines = [
				{"speaker": "ОН", "text": "Засушенный цветок. Ты прятала такие между страницами книг."},
				{"speaker": "ВОСПОМИНАНИЕ", "text": "Если однажды забуду дорогу домой, напомни мне, чем пахнет весна."},
				{"speaker": "ОН", "text": "Я помню. Я помню всё."},
				{"speaker": "НЕЧТО ВО ТЬМЕ", "text": "Тогда почему ты не помнишь, как умер?"}
			]
		"gate":
			lines = [
				{"speaker": "ОН", "text": "Цветок. Три звука. И всё равно ворота не хотят отпускать меня."},
				{"speaker": "ВОСПОМИНАНИЕ", "text": "Не ищи меня там, где кончается свет."},
				{"speaker": "ОН", "text": "Я уже перешёл черту. Осталось узнать, что ждёт по ту сторону."}
			]
		"end":
			lines = [
				{"speaker": "ЭХО ПАДШЕГО", "text": "ГЛАВА I · ПАДЕНИЕ"},
				{"speaker": "ЭХО ПАДШЕГО", "text": "Ты услышал первый зов, сохранил первую память и открыл дорогу в Город Теней."},
				{"speaker": "ОН", "text": "Это только начало."}
			]
	dialogue.show_lines(lines)

func _on_dialogue_finished() -> void:
	match _dialogue_action:
		"opening":
			player.controls_enabled = true
			_update_objective()
			hud.show_message("Найди три резонатора. Повтори их ритм: короткий, средний, долгий.", 7.0)
		"flower":
			flower_found = true
			_update_objective()
			_wake_stalker()
			_save_progress()
			player.controls_enabled = true
		"gate":
			gate_open = true
			chapter_complete = true
			_update_objective()
			_save_progress()
			_show_dialogue("end")
		"end":
			player.controls_enabled = true
			hud.show_message("ГЛАВА I ЗАВЕРШЕНА · Прогресс сохранён.", 8.0)
	queue_redraw()

func _on_echo_requested(kind: int, origin: Vector2) -> void:
	var pulse = EchoPulse.new()
	pulse_layer.add_child(pulse)
	if is_instance_valid(ambient_audio):
		ambient_audio.trigger_echo(kind)
	pulse.launch(origin, kind)
	echo_reveal = [0.65, 1.5, 2.8][kind]
	var lines := [
		"Короткий импульс. Камень отвечает сухим щелчком.",
		"Среднее эхо раскрывает трещины в кладке.",
		"Долгий крик уходит за стены. И кто-то отвечает издалека."
	]
	hud.show_message(lines[kind], 2.8)
	# Puzzle feedback comes after the generic line so it is not overwritten.
	_test_resonator(kind, origin)
	if is_instance_valid(stalker) and stalker.active:
		stalker.react_to_echo(kind, origin)

func _test_resonator(kind: int, origin: Vector2) -> void:
	# A solved puzzle stays solved: later echoes must not reset it.
	if puzzle_step >= RESONATORS.size():
		return
	var nearest_index := -1
	var nearest_distance := 99999.0
	for i in range(RESONATORS.size()):
		var distance := origin.distance_to(RESONATORS[i])
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i
	if nearest_distance > 92.0:
		return
	if nearest_index == puzzle_step and kind == puzzle_step:
		puzzle_step += 1
		_update_objective()
		if puzzle_step >= 3:
			hud.show_message("Три голоса совпали. В камне что-то щёлкнуло. Ритм восстановлен.", 5.0)
		else:
			hud.show_message("Резонатор отозвался. Следующий звук должен быть глубже.", 3.0)
		_save_progress()
	else:
		puzzle_step = 0
		_update_objective()
		_save_progress()
		hud.show_message("Звук сорвался. Последовательность начнётся сначала.", 3.0)
	queue_redraw()

func _on_hud_echo(kind: int) -> void:
	if not dialogue.is_active() and player.controls_enabled:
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
	hud.show_message("Оно коснулось тебя. Тьма отступает, но оставляет холод под кожей.", 3.0)

func _interact() -> void:
	if not is_instance_valid(player) or dialogue.is_active() or not player.controls_enabled:
		return
	if not flower_found and player.global_position.distance_to(FLOWER_POSITION) < 100.0:
		_show_dialogue("flower")
		return
	if player.global_position.distance_to(GATE_POSITION) < 125.0:
		if flower_found and puzzle_step >= 3 and float(player.get("health")) > 0.0:
			_show_dialogue("gate")
		elif not flower_found:
			hud.show_message("Ворота хранят тепло воспоминания. Найди то, что она оставила.", 4.0)
		elif puzzle_step < 3:
			hud.show_message("Три резонатора всё ещё молчат. Верни им правильный ритм.", 4.0)
		queue_redraw()
		return
	hud.show_message("Пальцы находят только холодный камень.", 2.0)

func _update_objective() -> void:
	if not is_instance_valid(hud):
		return
	if chapter_complete:
		hud.set_objective("ЦЕЛЬ  ·  Глава I завершена. Путь в Город Теней открыт.")
	elif not flower_found and puzzle_step < 3:
		hud.set_objective("ЦЕЛЬ  ·  Найди три резонатора и повтори ритм: короткий → средний → долгий.")
	elif not flower_found:
		hud.set_objective("ЦЕЛЬ  ·  Найди засушенный цветок у правой стены.")
	elif puzzle_step < 3:
		hud.set_objective("ЦЕЛЬ  ·  Верни трём резонаторам правильный ритм.")
	else:
		hud.set_objective("ЦЕЛЬ  ·  Подойди к запечатанным воротам и нажми «Взаимодействие».")

func _save_progress() -> void:
	SAVE_SCRIPT.write_progress({
		"flower_found": flower_found,
		"puzzle_step": puzzle_step,
		"gate_open": gate_open,
		"chapter_complete": chapter_complete
	})

func _load_progress() -> void:
	var data: Dictionary = SAVE_SCRIPT.read_progress()
	flower_found = bool(data.get("flower_found", false))
	puzzle_step = clampi(int(data.get("puzzle_step", 0)), 0, 3)
	gate_open = bool(data.get("gate_open", false))
	chapter_complete = bool(data.get("chapter_complete", false))
