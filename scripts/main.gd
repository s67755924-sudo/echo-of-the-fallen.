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
const DIM_SHADER := preload("res://shaders/soul_dim.gdshader")

enum Mode { TITLE, PLAY, DIALOGUE, CUTSCENE, MAP, PAUSE }

const LOCATION := "sanctuary"
const LIGHT_RADIUS := 270.0
const LANTERN_ORDER := ["moon", "flower", "candle"]
const START_X := 260.0
const FLAGS := ["npc_met", "bellman_met", "lanterns_solved", "has_key",
	"medallion_found", "soul_saved", "gate_passed"]

var mode: Mode = Mode.TITLE
var flags := {}
var checkpoint_x := START_X
var lit: Array = []
var dim := 0.0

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
var title: Title
var pause_menu: Pause

var _dim_rect: ColorRect
var _fade_rect: ColorRect
var _dim_tween: Tween
var _mode_before_map: Mode = Mode.PLAY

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
	level.build_souls(player)

	camera = Camera2D.new()
	world.add_child(camera)
	camera.make_current()

	player.light_released.connect(_on_light)
	player.hurt.connect(_on_hurt)
	player.fell.connect(_on_fell)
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
		"pause": [KEY_ESCAPE], "map": [KEY_M],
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

## Escape on a computer, the "back" button on a phone.
func _go_back() -> void:
	match mode:
		Mode.PLAY:
			toggle_pause()
		Mode.PAUSE:
			resume()
		Mode.MAP:
			map_screen.close()

# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	_follow_camera(1.0 - exp(-6.0 * delta))
	if mode != Mode.PLAY:
		return
	player.touch_axis = touch.axis
	player.touch_run = touch.running
	touch.light_charge = 1.0 - player.light_cooldown / Player.LIGHT_COOLDOWN
	touch.action_label = Story.PROMPTS.get(current_spot(), "")
	if level.key_visible() and absf(player.position.x - Level.KEY_SPOT.x) < 60.0 \
			and player.position.y > Level.KEY_SPOT.y:
		_run_memory()

func _follow_camera(weight: float) -> void:
	var view := get_viewport_rect().size
	var half := view.x * 0.5
	var goal := clampf(player.position.x + player.facing() * 90.0, half, maxf(half, Level.WIDTH - half))
	camera.position = Vector2(lerpf(camera.position.x, goal, weight), Level.FLOOR + 118.0 - view.y * 0.5)
	backdrop.follow(camera.position.x - half, view)
	level.follow(camera.position.x - half, view.x)

func current_spot() -> String:
	return level.nearby(player.position, flags["medallion_found"], flags["soul_saved"])

func _set_mode(next: Mode) -> void:
	mode = next
	var playing := next == Mode.PLAY
	player.controls_enabled = playing
	player.touch_axis = 0.0
	touch.visible = playing
	hud.visible = next in [Mode.PLAY, Mode.DIALOGUE, Mode.CUTSCENE]
	for soul in level.souls:
		soul.active = playing

# ------------------------------------------------------------------ menu

func _show_title() -> void:
	_set_mode(Mode.TITLE)
	if _dim_tween != null:
		_dim_tween.kill()
	_set_dim(0.0)
	player.position = Vector2(START_X, Level.FLOOR)
	level.show_keeper(false)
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
	for soul in level.souls:
		soul.reset()
	_follow_camera(1.0)
	_set_mode(Mode.PLAY)
	_refresh()
	var place: Dictionary = Locations.find(LOCATION)
	hud.title_card("%s\n%s" % [Locations.chapter_title(place), place["name"]])
	if new_game:
		await _talk("intro")
		hud.message("Слева — идти (до конца — бежать). Справа — прыжок и свет.", 7.0)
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
		"keeper":
			_meet_keeper()
		"stele":
			_talk("stele")
		"bellman":
			_meet_bellman()
		"medallion":
			_take_medallion()
		"gate":
			_use_gate()

func _talk(id: String) -> void:
	_set_mode(Mode.DIALOGUE)
	dialogue.show_dialogue(id)
	if dialogue.is_active():
		await dialogue.finished
	_set_mode(Mode.PLAY)

func _meet_keeper() -> void:
	player.face(Level.KEEPER_X - player.position.x)
	level.keeper_speak(true)
	player.restore()
	if not flags["npc_met"]:
		await _talk("keeper_intro")
		flags["npc_met"] = true
		checkpoint_x = Level.KEEPER_X - 120.0
		_save()
	elif not flags["has_key"]:
		await _talk("keeper_hint")
	else:
		await _talk("keeper_after")
	level.keeper_speak(false)
	_refresh()

func _meet_bellman() -> void:
	player.face(Level.BELLMAN_X - player.position.x)
	if flags["medallion_found"]:
		await _talk("bellman_free")
		flags["soul_saved"] = true
		level.free_bellman()
		audio.play("bell")
		hud.message("Душа обрела покой. Спасённых душ: 1.", 5.0)
		_save()
	elif flags["bellman_met"]:
		await _talk("bellman_wait")
	else:
		await _talk("bellman_first")
		flags["bellman_met"] = true
		_save()

func _take_medallion() -> void:
	flags["medallion_found"] = true
	level.show_medallion(false)
	audio.play("pickup")
	hud.message("Медальон. Внутри выгравировано имя: «Анна».", 5.0)
	_save()

func _use_gate() -> void:
	if not flags["has_key"]:
		audio.play("wrong", -6.0)
		hud.message("Заперто. Воротам нужен ключ памяти.")
		return
	await _talk("gate_open")
	flags["gate_passed"] = true
	_save()
	_refresh()
	open_map()

# ------------------------------------------------------------------ light

func _on_light(origin: Vector2) -> void:
	audio.play("light", -2.0)
	var wave := LightWave.new()
	wave.position = origin
	wave.radius = LIGHT_RADIUS
	wave.z_index = 8
	world.add_child(wave)
	for soul in level.souls:
		if soul.light_from(origin, LIGHT_RADIUS):
			audio.play("disperse", -3.0)
	_try_lanterns(origin)
	_dim_world()

## The price of the light.
func _dim_world() -> void:
	if _dim_tween != null and _dim_tween.is_valid():
		_dim_tween.kill()
	_dim_tween = create_tween()
	_dim_tween.tween_interval(0.3)
	_dim_tween.tween_method(_set_dim, dim, 0.9, 0.3)
	_dim_tween.tween_interval(1.3)
	_dim_tween.tween_method(_set_dim, 0.9, 0.0, 1.0)

func _set_dim(value: float) -> void:
	dim = value
	var material_: ShaderMaterial = _dim_rect.material
	material_.set_shader_parameter("strength", value)
	_dim_rect.visible = value > 0.001

func _try_lanterns(origin: Vector2) -> void:
	if flags["lanterns_solved"] or origin.y < Level.FLOOR - 200.0:
		return
	for kind in Level.LANTERN_X:
		var x: float = Level.LANTERN_X[kind]
		if absf(x - origin.x) > 135.0:
			continue
		if lit.has(kind):
			return
		if kind == LANTERN_ORDER[lit.size()]:
			lit.append(kind)
			level.set_lantern(kind, true)
			audio.play("lantern")
			if lit.size() == LANTERN_ORDER.size():
				flags["lanterns_solved"] = true
				checkpoint_x = 2900.0
				player.restore()
				level.show_key(true)
				audio.play("bell")
				hud.message("Три огня всё помнят. Что-то звякнуло над средним фонарём.", 5.0)
				_save()
				_refresh()
			else:
				hud.message("Фонарь запомнил свет.")
		else:
			lit.clear()
			for other in Level.LANTERN_X:
				level.set_lantern(other, false)
			audio.play("wrong")
			hud.message("Не тот порядок — огни гаснут.")
		return

# ------------------------------------------------------------------ memory, damage

## Picking up the key brings a lost memory back for a little while.
func _run_memory() -> void:
	_set_mode(Mode.CUTSCENE)
	flags["has_key"] = true
	level.show_key(false)
	_set_dim(0.0)
	if _dim_tween != null:
		_dim_tween.kill()
	audio.play("key")
	audio.to_memory(true, 2.0)
	level.start_memory(player.position)
	await _tween_memory(1.0, 2.4).finished
	await get_tree().create_timer(1.0, false).timeout
	_set_mode(Mode.DIALOGUE)
	dialogue.show_dialogue("memory")
	await dialogue.finished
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
	hud.message("Ключ памяти: 1 из %d. Ворота на востоке открылись." % Locations.KEY_COUNT, 6.0)

func _tween_memory(goal: float, seconds: float) -> Tween:
	var tween := create_tween()
	tween.tween_method(_set_memory, backdrop.memory, goal, seconds)
	return tween

func _set_memory(value: float) -> void:
	backdrop.memory = value
	level.memory = value

func _on_hurt(_health: int) -> void:
	audio.play("hurt")
	_refresh()

func _on_fell() -> void:
	if mode != Mode.PLAY:
		return
	_set_mode(Mode.CUTSCENE)
	await _fade(1.0, 0.7).finished
	player.position = Vector2(checkpoint_x, Level.FLOOR)
	player.restore()
	for soul in level.souls:
		soul.reset()
	_follow_camera(1.0)
	await get_tree().create_timer(0.4, false).timeout
	await _fade(0.0, 0.8).finished
	_set_mode(Mode.PLAY)
	_refresh()
	hud.message("Свет угас… но память тебя не отпустила.", 5.0)

func _fade(goal: float, seconds: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(_fade_rect, "modulate:a", goal, seconds)
	return tween

# ------------------------------------------------------------------ progress

func objective_id() -> String:
	if not flags["npc_met"] and not flags["lanterns_solved"]:
		return "meet"
	if not flags["lanterns_solved"]:
		return "lanterns"
	if not flags["has_key"]:
		return "key"
	if not flags["gate_passed"]:
		return "gate"
	return "done"

func _refresh() -> void:
	var place: Dictionary = Locations.find(LOCATION)
	hud.set_state(player.health, 1 if flags["has_key"] else 0, Locations.KEY_COUNT)
	hud.set_place("%s  ·  %s" % [Locations.chapter_title(place), place["name"]])
	hud.set_objective(Story.OBJECTIVES[objective_id()])

func _save() -> void:
	var data: Dictionary = flags.duplicate()
	data["checkpoint_x"] = checkpoint_x
	Save.write_progress(data)

func _load_progress() -> void:
	var data: Dictionary = Save.read_progress()
	for flag in FLAGS:
		flags[flag] = bool(data.get(flag, false))
	checkpoint_x = clampf(float(data.get("checkpoint_x", START_X)), START_X, Level.GATE_X)

func _apply_progress() -> void:
	var solved: bool = flags["lanterns_solved"]
	lit = LANTERN_ORDER.duplicate() if solved else []
	for kind in Level.LANTERN_X:
		level.set_lantern(kind, solved)
	level.show_key(solved and not flags["has_key"])
	level.set_gate_open(flags["has_key"])
	level.show_medallion(not flags["medallion_found"])
	level.show_bellman(not flags["soul_saved"])
	level.show_keeper(true)
	level.keeper_speak(false)
	level.end_memory()
	_set_memory(0.0)
