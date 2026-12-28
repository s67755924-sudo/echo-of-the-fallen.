extends Node2D
## Ход игры: меню, исследование, разговоры, воспоминания и карта.

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const Player := preload("res://scripts/player.gd")
const Backdrop := preload("res://scripts/backdrop.gd")
const Level := preload("res://scripts/level.gd")
const Hud := preload("res://scripts/hud.gd")
const Touch := preload("res://scripts/touch_controls.gd")
const Dialogue := preload("res://scripts/dialogue_box.gd")
const MapScreen := preload("res://scripts/map_screen.gd")
const Title := preload("res://scripts/title_screen.gd")
const Pause := preload("res://scripts/pause_menu.gd")
const Audio := preload("res://scripts/audio.gd")
const LightWave := preload("res://scripts/light_wave.gd")
const Save := preload("res://scripts/save_manager.gd")
const Story := preload("res://scripts/story.gd")
const Locations := preload("res://scripts/locations.gd")
const RiddlePanel := preload("res://scripts/riddle_panel.gd")
const StoryCard := preload("res://scripts/story_card.gd")
const DIM_SHADER := preload("res://shaders/soul_dim.gdshader")
const THORN_HANDS := preload("res://assets/story/thorn_hands.png")

enum Mode { TITLE, PLAY, DIALOGUE, CUTSCENE, MAP, PAUSE, RIDDLE }

const LOCATION := "sanctuary"
const LIGHT_RADIUS := 270.0
## Насколько сереет мир, пока ключ лежит в кустах.
const LOST_KEY_HAZE := 0.65
const START_X := 260.0
const FLAGS := ["npc_met", "monk_met", "key_thrown", "has_key", "gate_passed"]

var mode: Mode = Mode.TITLE
var flags := {}
var checkpoint_x := START_X
var wrong_answers := 0
var dim := 0.0
var haze := 0.0

var world: Node2D
var backdrop: Backdrop
var level: Level
var player: Player
var camera: Camera2D
var audio: Audio
var hud: Hud
var touch: Touch
var dialogue: Dialogue
var map_screen: MapScreen
## On-screen buttons are shown only on a phone.
var touch_screen := OS.has_feature("mobile")
var title: Title
var pause_menu: Pause
var riddle: RiddlePanel
var story_card: StoryCard

var _dim_rect: ColorRect
var _fade_rect: ColorRect
var _dim_tween: Tween
var _mode_before_map: Mode = Mode.PLAY
## While a cutscene watches something else than the hero.
var _camera_on_key := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_configure_input()
	_build_world()
	_build_screens()
	_load_progress()
	_show_title()

# ------------------------------------------------------------------ setup

func _build_world() -> void:
	world = Node2D.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)

	var place: Dictionary = Locations.find(LOCATION)
	backdrop = Backdrop.new()
	world.add_child(backdrop)
	backdrop.setup(place["folder"], Level.WIDTH)

	level = Level.new()
	world.add_child(level)

	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(START_X, Level.FLOOR)
	player.right_limit = Level.GATE_X + 90.0
	player.z_index = 5
	world.add_child(player)

	camera = Camera2D.new()
	world.add_child(camera)
	camera.make_current()

	player.light_released.connect(_on_light)
	player.jumped.connect(func(): audio.play("jump", -10.0))
	player.landed.connect(func(): audio.play("land", -10.0))
	player.stepped.connect(func(): audio.footstep())

func _overlay(layer_number: int) -> CanvasLayer:
	var canvas := CanvasLayer.new()
	canvas.layer = layer_number
	add_child(canvas)
	return canvas

func _build_screens() -> void:
	audio = Audio.new()
	add_child(audio)

	_dim_rect = ColorRect.new()
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material_ := ShaderMaterial.new()
	material_.shader = DIM_SHADER
	_dim_rect.material = material_
	_dim_rect.visible = false
	_overlay(5).add_child(_dim_rect)
	_dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	hud = Hud.new()
	add_child(hud)
	hud.map_pressed.connect(open_map)
	hud.pause_pressed.connect(toggle_pause)

	var controls := _overlay(12)
	controls.process_mode = Node.PROCESS_MODE_PAUSABLE
	touch = Touch.new()
	controls.add_child(touch)
	touch.jump_pressed.connect(_jump)
	touch.light_pressed.connect(_use_light)
	touch.action_pressed.connect(interact)

	dialogue = Dialogue.new()
	dialogue.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(dialogue)

	riddle = RiddlePanel.new()
	add_child(riddle)
	riddle.answered.connect(_on_riddle_answer)
	riddle.dismissed.connect(func(): _set_mode(Mode.PLAY))

	story_card = StoryCard.new()
	add_child(story_card)

	map_screen = MapScreen.new()
	add_child(map_screen)
	map_screen.closed.connect(_on_map_closed)

	title = Title.new()
	add_child(title)
	title.start_requested.connect(start_game)

	pause_menu = Pause.new()
	add_child(pause_menu)
	pause_menu.resume_requested.connect(resume)
	pause_menu.map_requested.connect(open_map)
	pause_menu.menu_requested.connect(_back_to_menu)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 1)
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay(40).add_child(_fade_rect)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _configure_input() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "run": [KEY_SHIFT],
		"jump": [KEY_SPACE, KEY_W, KEY_UP], "light": [KEY_F, KEY_Q], "interact": [KEY_E],
		"pause": [KEY_ESCAPE], "map": [KEY_M], "fullscreen": [KEY_F11],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for code in keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action, event)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_jump()
	elif event.is_action_pressed("light"):
		_use_light()
	elif event.is_action_pressed("interact"):
		interact()
	elif event.is_action_pressed("fullscreen"):
		_toggle_fullscreen()
	elif event.is_action_pressed("pause"):
		_go_back()
	elif event.is_action_pressed("map"):
		if mode == Mode.MAP:
			map_screen.close()
		else:
			open_map()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and mode == Mode.PLAY:
		toggle_pause()

func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full
		else DisplayServer.WINDOW_MODE_FULLSCREEN)

## Escape on a computer, the "back" button on a phone.
func _go_back() -> void:
	match mode:
		Mode.PLAY:
			toggle_pause()
		Mode.PAUSE:
			resume()
		Mode.MAP:
			map_screen.close()
		Mode.RIDDLE:
			riddle.dismiss()

# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	_follow_camera(1.0 - exp(-6.0 * delta))
	if mode != Mode.PLAY:
		return
	player.touch_axis = touch.axis
	player.touch_run = touch.running
	touch.light_charge = 1.0 - player.light_cooldown / Player.LIGHT_COOLDOWN
	var action: String = Story.PROMPTS.get(current_spot(), "")
	touch.action_label = action
	hud.set_prompt("" if touch_screen or action.is_empty() else "E — " + action)
	hud.set_light_ready(player.light_cooldown <= 0.0)

func _follow_camera(weight: float) -> void:
	var view := get_viewport_rect().size
	var half := view.x * 0.5
	var watched := player.position.x + player.facing() * 90.0
	if _camera_on_key:
		watched = level.key_position().x
	var goal := clampf(watched, half, maxf(half, Level.WIDTH - half))
	camera.position = Vector2(lerpf(camera.position.x, goal, weight), Level.FLOOR + 118.0 - view.y * 0.5)
	backdrop.follow(camera.position.x - half, view)
	level.follow(camera.position.x - half, view.x)

func current_spot() -> String:
	return level.nearby(player.position, _monk_waits(), _key_is_lost())

func _monk_waits() -> bool:
	return not flags["has_key"] and not flags["key_thrown"]

func _key_is_lost() -> bool:
	return flags["key_thrown"] and not flags["has_key"]

func _set_mode(next: Mode) -> void:
	mode = next
	var playing := next == Mode.PLAY
	player.controls_enabled = playing
	player.touch_axis = 0.0
	touch.visible = playing and touch_screen
	if not playing:
		hud.set_prompt("")
	hud.visible = next in [Mode.PLAY, Mode.DIALOGUE, Mode.CUTSCENE]

# ------------------------------------------------------------------ menu

func _show_title() -> void:
	_set_mode(Mode.TITLE)
	if _dim_tween != null:
		_dim_tween.kill()
	_set_dim(0.0)
	_set_haze(0.0)
	player.position = Vector2(START_X, Level.FLOOR)
	level.show_npc(false)
	_follow_camera(1.0)
	title.open(not Save.read_progress().is_empty())

func start_game(new_game: bool) -> void:
	if new_game:
		Save.erase()
	_load_progress()
	_apply_progress()
	title.close()
	player.position = Vector2(checkpoint_x, Level.FLOOR)
	player.velocity = Vector2.ZERO
	player.restore()
	player.face(1.0)
	_follow_camera(1.0)
	_set_mode(Mode.PLAY)
	_refresh()
	var place: Dictionary = Locations.find(LOCATION)
	hud.title_card(Locations.heading(place, "\n"))
	if new_game:
		await _talk("intro")
		if touch_screen:
			hud.message("Слева — идти (до конца — бежать). Справа — прыжок и свет.", 7.0)
		else:
			hud.message("A, D или стрелки — идти, Shift — бежать, пробел — прыжок, F — свет, E — действие.", 10.0)
	else:
		hud.message("Ты вернулся в святилище.")

func toggle_pause() -> void:
	if mode == Mode.PAUSE:
		resume()
	elif mode == Mode.PLAY:
		_set_mode(Mode.PAUSE)
		get_tree().paused = true
		pause_menu.open()

func resume() -> void:
	get_tree().paused = false
	pause_menu.close()
	_set_mode(Mode.PLAY)

func _back_to_menu() -> void:
	get_tree().paused = false
	pause_menu.close()
	_save()
	_show_title()

func open_map() -> void:
	if mode != Mode.PLAY and mode != Mode.PAUSE:
		return
	_mode_before_map = mode
	pause_menu.close()
	_set_mode(Mode.MAP)
	var found: Array = [LOCATION] if flags["has_key"] else []
	map_screen.open(LOCATION, found)

func _on_map_closed() -> void:
	_set_mode(_mode_before_map)
	if mode == Mode.PAUSE:
		pause_menu.open()

# ------------------------------------------------------------------ actions

func _jump() -> void:
	if mode == Mode.PLAY:
		player.jump()

func _use_light() -> void:
	if mode == Mode.PLAY:
		player.release_light()

func interact() -> void:
	if mode != Mode.PLAY:
		return
	match current_spot():
		"npc":
			_meet_npc()
		"monk":
			_meet_monk()
		"bush":
			_search_bush()
		"gate":
			_use_gate()

func _talk(id: String) -> void:
	await _say(id)
	_set_mode(Mode.PLAY)

## A dialogue inside a longer scene: control does not return afterwards.
func _say(id: String) -> void:
	_set_mode(Mode.DIALOGUE)
	dialogue.show_dialogue(id)
	if dialogue.is_active():
		await dialogue.finished

func _meet_npc() -> void:
	player.face(Level.NPC_X - player.position.x)
	player.restore()
	if not flags["npc_met"]:
		await _talk("npc_intro")
		flags["npc_met"] = true
		checkpoint_x = Level.NPC_X - 120.0
		_save()
	elif not flags["has_key"]:
		await _talk("npc_hint")
	else:
		await _talk("npc_after")
	_refresh()

func _use_gate() -> void:
	if not flags["has_key"]:
		audio.play("wrong", -6.0)
		hud.message("Заперто. Нужен ключ.")
		return
	await _talk("gate_open")
	flags["gate_passed"] = true
	_save()
	_refresh()
	open_map()

# ------------------------------------------------------------------ the blind monk

func _meet_monk() -> void:
	player.face(Level.MONK_SPOT.x - player.position.x)
	player.restore()
	if not flags["monk_met"]:
		await _say("monk_intro")
		flags["monk_met"] = true
		checkpoint_x = Level.MONK_SPOT.x + 120.0
		_save()
		_refresh()
	_set_mode(Mode.RIDDLE)
	riddle.open(wrong_answers)

func _on_riddle_answer(text: String) -> void:
	var verdict: String = RiddlePanel.judge(text)
	if verdict == "right":
		riddle.close()
		_monk_gives_key()
	elif verdict == "wrong":
		wrong_answers += 1
		audio.play("wrong", -6.0)
		_save()
		if wrong_answers >= RiddlePanel.TRIES:
			riddle.close()
			_monk_throws_key()
		else:
			riddle.reply(Story.RIDDLE_REPLIES["wrong_%d" % wrong_answers], wrong_answers)
	else:
		riddle.reply(Story.RIDDLE_REPLIES[verdict], wrong_answers)

## Разгадано: монах отдаёт ключ и исчезает, мир на секунду тускнеет.
func _monk_gives_key() -> void:
	await _say("monk_right")
	_set_mode(Mode.CUTSCENE)
	audio.play("key")
	await level.fly_key(Level.MONK_HANDS, player.position + Vector2(0, -110), 50.0, 1.2).finished
	level.hide_key()
	await level.fade_monk(1.4).finished
	_stop_dim_tween()
	_dim_tween = create_tween()
	_dim_tween.tween_method(_set_dim, 0.0, 0.85, 0.4)
	_dim_tween.tween_interval(1.0)
	_dim_tween.tween_method(_set_dim, 0.85, 0.0, 0.6)
	await _dim_tween.finished
	# Что-то просыпается в памяти героя.
	audio.play("bell", -4.0)
	_wave(player.position + Vector2(0, -95))
	await get_tree().create_timer(0.8, false).timeout
	await _play_memory()

## Три неверных ответа: ключ летит в боярышник, камера следит за ним.
func _monk_throws_key() -> void:
	flags["key_thrown"] = true
	_save()
	await _say("monk_wrong")
	_set_mode(Mode.CUTSCENE)
	_stop_dim_tween()
	_set_dim(0.0)
	audio.play("jump", -4.0, 0.8)
	_camera_on_key = true
	var landing := Vector2(Level.BUSH_X[Level.KEY_BUSH], Level.FLOOR - 50.0)
	await level.fly_key(Level.MONK_HANDS, landing, 130.0, 2.4).finished
	level.shake_bush(Level.KEY_BUSH)
	audio.play("land", -4.0)
	level.hide_key()
	await get_tree().create_timer(1.2, false).timeout
	# Пока камера смотрит на кусты, монах исчезает.
	level.show_monk(false)
	_camera_on_key = false
	await get_tree().create_timer(1.2, false).timeout
	await _tween_haze(LOST_KEY_HAZE, 1.5).finished
	player.restore()
	_set_mode(Mode.PLAY)
	_refresh()
	hud.message("Монах исчез. Ключ остался где-то в боярышнике.", 6.0)

func _search_bush() -> void:
	var index := level.bush_at(player.position.x)
	player.face(Level.BUSH_X[index] - player.position.x)
	player.restore()
	level.shake_bush(index)
	if index != Level.KEY_BUSH:
		audio.play("wrong", -10.0)
		hud.message("Только колючки. Ключа здесь нет.")
		return
	_set_mode(Mode.CUTSCENE)
	audio.play("land", -6.0)
	story_card.show_card(THORN_HANDS, "Колючки царапают руки.")
	await story_card.finished
	audio.play("key")
	var from := Vector2(Level.BUSH_X[index], Level.FLOOR - 50.0)
	await level.fly_key(from, player.position + Vector2(0, -110), 70.0, 0.9).finished
	level.hide_key()
	await _tween_haze(0.0, 1.0).finished
	await _play_memory()

# ------------------------------------------------------------------ light

func _on_light(origin: Vector2) -> void:
	audio.play("light", -2.0)
	_wave(origin)
	_light_lanterns(origin)
	_dim_world()

func _wave(origin: Vector2) -> void:
	var wave := LightWave.new()
	wave.position = origin
	wave.radius = LIGHT_RADIUS
	wave.z_index = 8
	world.add_child(wave)

## The price of the light.
func _dim_world() -> void:
	_stop_dim_tween()
	_dim_tween = create_tween()
	_dim_tween.tween_interval(0.3)
	_dim_tween.tween_method(_set_dim, dim, 0.9, 0.3)
	_dim_tween.tween_interval(1.3)
	_dim_tween.tween_method(_set_dim, 0.9, 0.0, 1.0)

func _stop_dim_tween() -> void:
	if _dim_tween != null and _dim_tween.is_valid():
		_dim_tween.kill()

func _set_dim(value: float) -> void:
	dim = value
	_apply_veil()

## The grey that stays while the key is lost.
func _set_haze(value: float) -> void:
	haze = value
	_apply_veil()

func _tween_haze(goal: float, seconds: float) -> Tween:
	var tween := create_tween()
	tween.tween_method(_set_haze, haze, goal, seconds)
	return tween

func _apply_veil() -> void:
	var material_: ShaderMaterial = _dim_rect.material
	material_.set_shader_parameter("strength", dim)
	material_.set_shader_parameter("haze", haze)
	_dim_rect.visible = maxf(dim, haze) > 0.001

## Свет зажигает фонарь, рядом с которым стоит герой.
func _light_lanterns(origin: Vector2) -> void:
	if origin.y < Level.FLOOR - 200.0:
		return
	for kind in Level.LANTERN_X:
		if absf(Level.LANTERN_X[kind] - origin.x) <= 135.0 and not level.lantern_lit(kind):
			level.set_lantern(kind, true)
			audio.play("lantern")
			hud.message("Фонарь запомнил свет.")

# ------------------------------------------------------------------ memory

## The key brings a lost memory back for a little while.
func _play_memory() -> void:
	_set_mode(Mode.CUTSCENE)
	flags["has_key"] = true
	_stop_dim_tween()
	_set_dim(0.0)
	audio.to_memory(true, 2.0)
	level.start_memory(player.position)
	await _tween_memory(1.0, 2.4).finished
	await get_tree().create_timer(1.0, false).timeout
	await _say("memory")
	_set_mode(Mode.CUTSCENE)
	audio.to_memory(false, 2.0)
	await _tween_memory(0.0, 2.0).finished
	level.end_memory()
	level.set_gate_open(true)
	audio.play("gate")
	player.restore()
	_save()
	_set_mode(Mode.PLAY)
	_refresh()
	hud.message("Ключ найден. Ворота на востоке открылись.", 6.0)

func _tween_memory(goal: float, seconds: float) -> Tween:
	var tween := create_tween()
	tween.tween_method(_set_memory, backdrop.memory, goal, seconds)
	return tween

func _set_memory(value: float) -> void:
	backdrop.memory = value
	level.memory = value

func _fade(goal: float, seconds: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(_fade_rect, "modulate:a", goal, seconds)
	return tween

# ------------------------------------------------------------------ progress

func objective_id() -> String:
	if flags["gate_passed"]:
		return "done"
	if flags["has_key"]:
		return "gate"
	if flags["key_thrown"]:
		return "search"
	if flags["monk_met"]:
		return "riddle"
	if flags["npc_met"]:
		return "tower"
	return "meet"

func _refresh() -> void:
	var place: Dictionary = Locations.find(LOCATION)
	hud.set_state(1 if flags["has_key"] else 0)
	hud.set_place(Locations.heading(place, "  ·  "))
	hud.set_objective(Story.OBJECTIVES[objective_id()])

func _save() -> void:
	var data: Dictionary = flags.duplicate()
	data["checkpoint_x"] = checkpoint_x
	data["wrong_answers"] = wrong_answers
	Save.write_progress(data)

func _load_progress() -> void:
	var data: Dictionary = Save.read_progress()
	for flag in FLAGS:
		flags[flag] = bool(data.get(flag, false))
	checkpoint_x = clampf(float(data.get("checkpoint_x", START_X)), START_X, Level.GATE_X)
	wrong_answers = clampi(int(data.get("wrong_answers", 0)), 0, RiddlePanel.TRIES)

func _apply_progress() -> void:
	for kind in Level.LANTERN_X:
		level.set_lantern(kind, false)
	level.hide_key()
	level.set_gate_open(flags["has_key"])
	level.show_monk(_monk_waits())
	level.show_npc(true)
	level.end_memory()
	_set_memory(0.0)
	_set_haze(LOST_KEY_HAZE if _key_is_lost() else 0.0)
