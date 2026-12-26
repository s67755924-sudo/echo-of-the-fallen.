extends CanvasLayer
## Концовка «Отпустить»: герой на скамейке в парке настоящего мира.
## Пока никуда не подключена: выбор у Смерти ещё не сделан.
## Показать: add_child(preload("res://scenes/ending_release.tscn").instantiate())

## Игрок коснулся экрана после того, как вернулись краски.
signal finished

const ART := "res://assets/ending/release/"
const WIND := preload("res://shaders/ending_wind.gdshader")
const GRADE := preload("res://shaders/ending_grade.gdshader")
const PICTURE := Vector2(1672, 940)
const LOOP := 12.0
const EYES_AT := Vector2(648, 397)

## Машины: где стоят на картинке, когда едут (секунды круга) и откуда куда.
const CARS := [
	{"art": "car_white", "at": Vector2(1300, 599), "from": 0.5, "to": 6.7, "first": 372.0, "last": -395.0},
	{"art": "car_dark", "at": Vector2(1115, 584), "from": 5.2, "to": 12.0, "first": 565.0, "last": -232.0},
]

var elapsed := 0.0
var cars: Array = []
var eyes: Sprite2D

var _stage: Node2D
var _wind: ShaderMaterial
var _grade: ColorRect
var _lights: Node2D
var _leaves: Node2D
var _glow: ImageTexture
var _leaf_art: Array = []
var _falling: Array = []
var _motes: Array = []

func _ready() -> void:
	layer = 20
	_prepare_particles()

	var back := ColorRect.new()
	back.color = Color.BLACK
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_stage = Node2D.new()
	add_child(_stage)
	_wind = ShaderMaterial.new()
	_wind.shader = WIND
	_wind.set_shader_parameter("weights", load(ART + "weights.png"))
	_wind.set_shader_parameter("weights2", load(ART + "weights2.png"))

	# Снизу вверх: картина без машин, машины, забор и кусты перед дорогой.
	_add_sprite("plate.webp", Vector2.ZERO).material = _wind
	for car in CARS:
		cars.append(_add_sprite(car["art"] + ".png", car["at"]))
	_add_sprite("front.png", Vector2.ZERO).material = _wind
	eyes = _add_sprite("eyes.png", EYES_AT)

	_lights = Node2D.new()
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lights.material = additive
	_lights.draw.connect(_draw_lights)
	_stage.add_child(_lights)

	_leaves = Node2D.new()
	_leaves.draw.connect(_draw_leaves)
	_stage.add_child(_leaves)

	_grade = ColorRect.new()
	var grade := ShaderMaterial.new()
	grade.shader = GRADE
	_grade.material = grade
	_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grade)
	_grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	set_time(0.0)

func _process(delta: float) -> void:
	set_time(elapsed + delta)

func set_time(time: float) -> void:
	elapsed = time
	var view := get_viewport().get_visible_rect().size
	var zoom := maxf(view.x / PICTURE.x, view.y / PICTURE.y)
	_stage.scale = Vector2(zoom, zoom)
	_stage.position = (view - PICTURE * zoom) * 0.5

	var loop_time := fmod(time, LOOP)
	_wind.set_shader_parameter("clock", loop_time)

	var road_time := fmod(time + 3.5, LOOP)
	for i in range(CARS.size()):
		var car: Dictionary = CARS[i]
		var sprite: Sprite2D = cars[i]
		var from: float = car["from"]
		var to: float = car["to"]
		sprite.visible = road_time >= from and road_time <= to
		var shift := lerpf(car["first"], car["last"], (road_time - from) / (to - from))
		var at: Vector2 = car["at"]
		sprite.position = at + Vector2(shift, 0.5 * sin(road_time * 17.0))

	# Ненадолго закрывает глаза, чувствуя ветер.
	eyes.modulate.a = smoothstep(7.2, 7.45, loop_time) * (1.0 - smoothstep(8.7, 9.0, loop_time))
	eyes.position = EYES_AT + Vector2(0.0, 1.4 * sin(3.0 * loop_time * TAU / LOOP))

	var colour := smoothstep(0.8, 3.8, time)
	(_grade.material as ShaderMaterial).set_shader_parameter("colour", colour)
	_grade.visible = colour < 1.0

	_lights.queue_redraw()
	_leaves.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	var tapped: bool = (event is InputEventScreenTouch or event is InputEventMouseButton) and event.is_pressed()
	if elapsed > 6.0 and (tapped or event.is_action_pressed("ui_accept")):
		finished.emit()

func _add_sprite(file: String, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + file)
	sprite.centered = false
	sprite.position = at
	_stage.add_child(sprite)
	return sprite

func _prepare_particles() -> void:
	var dot := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var far := Vector2(x - 31.5, y - 31.5).length() / 32.0
			var strength := clampf(1.0 - far, 0.0, 1.0)
			dot.set_pixel(x, y, Color(1, 1, 1, strength * strength))
	_glow = ImageTexture.create_from_image(dot)

	for i in range(7):
		_leaf_art.append(load(ART + "leaf_%d.png" % i))
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for i in range(15):
		_falling.append({
			"art": random.randi_range(0, 6), "width": random.randf_range(17.0, 40.0),
			"speed": random.randi_range(1, 2), "start": i / 15.0 + random.randf_range(0.0, 0.05),
			"x": random.randf_range(150.0, 1900.0), "ground": random.randf_range(790.0, 935.0),
			"turn": random.randf_range(0.0, TAU), "spin": 1.0 if random.randf() > 0.5 else -1.0,
		})
	for i in range(44):
		_motes.append({
			"at": Vector2(random.randf_range(430.0, 1650.0), random.randf_range(180.0, 900.0)),
			"radius": random.randf_range(1.2, 2.6),
			"beat": Vector3(random.randi_range(1, 2), random.randi_range(1, 2), random.randi_range(3, 4)),
			"phase": Vector3(random.randf(), random.randf(), random.randf()) * TAU,
		})

func _light(at: Vector2, radius: float, colour: Color) -> void:
	_lights.draw_texture_rect(_glow, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, colour)

func _draw_lights() -> void:
	var w := fmod(elapsed, LOOP) * TAU / LOOP
	var lamp := Color8(255, 188, 96)
	lamp.a = 0.20 + 0.045 * sin(9.0 * w) + 0.025 * sin(23.0 * w + 1.0)
	_light(Vector2(388, 108), 95.0, lamp)
	lamp.a = 0.22 + 0.05 * sin(13.0 * w)
	_light(Vector2(1014, 455), 36.0, lamp)

	for mote in _motes:
		var beat: Vector3 = mote["beat"]
		var phase: Vector3 = mote["phase"]
		var drift := Vector2(34.0 * sin(beat.x * w + phase.x), 22.0 * sin(beat.y * w + phase.y))
		var spark := maxf(0.0, sin(beat.z * w + phase.z))
		var at: Vector2 = mote["at"]
		var radius: float = mote["radius"]
		var colour := Color8(255, 232, 190)
		colour.a = 0.12 + 0.6 * spark * spark
		_light(at + drift, ceilf(radius * 2.2), colour)

func _draw_leaves() -> void:
	for leaf in _falling:
		var fall := fposmod(elapsed * float(leaf["speed"]) / LOOP + float(leaf["start"]), 1.0)
		var turn: float = leaf["turn"]
		var art: Texture2D = _leaf_art[leaf["art"]]
		var zoom: float = float(leaf["width"]) / art.get_width()
		# Лист кувыркается: то поворачивается лицом, то ребром.
		var flip := cos(fall * TAU * 3.0 + turn)
		var across := zoom * (1.0 if flip >= 0.0 else -1.0) * maxf(0.3, absf(flip))
		var angle := turn + float(leaf["spin"]) * fall * TAU + 0.5 * sin(fall * TAU * 3.0)
		var at := Vector2(float(leaf["x"]) - fall * 250.0 + 34.0 * sin(fall * TAU * 2.0 + turn),
			-50.0 + fall * (float(leaf["ground"]) + 50.0))
		var fade := clampf(minf(fall / 0.06, (1.0 - fall) / 0.1), 0.0, 1.0)
		_leaves.draw_set_transform_matrix(Transform2D(angle, Vector2(across, zoom), 0.0, at))
		_leaves.draw_texture(art, -art.get_size() * 0.5, Color(1, 1, 1, fade))
	_leaves.draw_set_transform_matrix(Transform2D.IDENTITY)
