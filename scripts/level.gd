extends Node2D
## Разрушенное святилище: земля, колокольня, боярышник и те, кто здесь живёт.

const Strip := preload("res://scripts/sprite_strip.gd")

const GROUND := preload("res://assets/districts/sanctuary/ground.png")
const GROUND_MEMORY := preload("res://assets/districts/sanctuary/ground_memory.png")
const FRONT := preload("res://assets/districts/sanctuary/front.png")
const FRONT_MEMORY := preload("res://assets/districts/sanctuary/front_memory.png")
const NPC := preload("res://assets/characters/npc_placeholder.png")
const MONK := preload("res://assets/characters/monk.png")
const TOWER := preload("res://assets/districts/sanctuary/belltower.png")
const HAWTHORN := preload("res://assets/props/hawthorn.png")
const BELOVED := preload("res://assets/characters/beloved.png")
const BUTTERFLY := preload("res://assets/characters/butterfly.png")
const GLOW := preload("res://assets/props/glow.png")

const WIDTH := 4800.0
const FLOOR := 602.0
const NPC_X := 820.0
const GATE_X := 4600.0
const LANTERN_X := {"candle": 1350.0, "moon": 1800.0, "flower": 2250.0}
## Колокольня: верхний левый угол картинки и доски, по которым можно подняться
## (Rect2: левый край, высота поверхности, ширина, толщина).
const TOWER_CORNER := Vector2(2540, -248)
const LEDGES := [Rect2(2802, 500, 238, 20), Rect2(2640, 400, 260, 20), Rect2(2622, 300, 436, 20)]
## Где сидит монах (точка на полу звонницы) и где он держит ключ.
const MONK_SPOT := Vector2(2735, 300)
const MONK_HANDS := Vector2(2710, 200)
const MONK_HEIGHT := 170.0
## Кусты боярышника во дворе; ключ падает в куст с номером KEY_BUSH.
const BUSH_X := [3400.0, 3650.0, 3900.0]
const KEY_BUSH := 1

## 0 — настоящее, 1 — воспоминание.
var memory := 0.0:
	set(value):
		memory = value
		if _ground != null:
			_ground.queue_redraw()

var _camera_left := 0.0
var _view_width := 1280.0
var _time := 0.0
var _ground: Node2D
var _front: Node2D
var _npc: Sprite2D
var _monk: Sprite2D
var _bushes: Array[Sprite2D] = []
var _gate: Sprite2D
var _key: Node2D
var _lanterns := {}
var _show: Node2D
var _butterflies: Array[Sprite2D] = []
var _memory_centre := Vector2.ZERO

func _ready() -> void:
	_ground = _painter(-2, _draw_ground)
	_front = _painter(12, _draw_front)
	_build_collision()
	_build_props()
	_build_people()

func follow(camera_left: float, view_width: float) -> void:
	_camera_left = camera_left
	_view_width = view_width
	_front.queue_redraw()

## What the hero can do where he stands ("" = nothing).
func nearby(at: Vector2, monk_here: bool, searching: bool) -> String:
	if monk_here and absf(at.x - MONK_SPOT.x) < 140.0 and absf(at.y - MONK_SPOT.y) < 30.0:
		return "monk"
	if at.y < FLOOR - 40.0:
		return ""
	if absf(at.x - NPC_X) < 120.0:
		return "npc"
	if searching and bush_at(at.x) >= 0:
		return "bush"
	if absf(at.x - GATE_X) < 140.0:
		return "gate"
	return ""

func bush_at(x: float) -> int:
	for i in range(BUSH_X.size()):
		if absf(x - BUSH_X[i]) < 110.0:
			return i
	return -1

# ------------------------------------------------------------------ building

func _painter(layer: int, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.z_index = layer
	node.draw.connect(painter)
	add_child(node)
	return node

func _solid(centre: Vector2, size: Vector2, one_way: bool) -> void:
	var body := StaticBody2D.new()
	body.position = centre
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)

func _build_collision() -> void:
	_solid(Vector2(WIDTH * 0.5, FLOOR + 60.0), Vector2(WIDTH + 600.0, 120.0), false)
	for ledge in LEDGES:
		_solid(ledge.get_center(), ledge.size, true)

func _sprite(texture: Texture2D, corner: Vector2, layer: int) -> Sprite2D:
	var node := Sprite2D.new()
	node.texture = texture
	node.centered = false
	node.position = corner
	node.z_index = layer
	add_child(node)
	return node

func _prop(name_: String, x: float, height: float, width: float) -> Sprite2D:
	var texture: Texture2D = load("res://assets/props/%s.png" % name_)
	return _sprite(texture, Vector2(x - width * 0.5, FLOOR - height), 0)

func _build_props() -> void:
	_sprite(TOWER, TOWER_CORNER, -1)
	_gate = _prop("gate_closed", GATE_X, 440.0, 300.0)
	for kind in LANTERN_X:
		_lanterns[kind] = _prop("lantern_%s_off" % kind, LANTERN_X[kind], 229.0, 150.0)
	for i in range(BUSH_X.size()):
		var bush := _sprite(HAWTHORN, Vector2(BUSH_X[i] - 135.0, FLOOR - 180.0), 3)
		bush.flip_h = i != KEY_BUSH
		_bushes.append(bush)

	_key = Node2D.new()
	_key.z_index = 7
	var halo := Sprite2D.new()
	halo.texture = GLOW
	halo.modulate = Color(1.0, 0.86, 0.55, 0.7)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = additive
	_key.add_child(halo)
	var key_art := Sprite2D.new()
	key_art.texture = load("res://assets/props/key.png")
	key_art.scale = Vector2(0.6, 0.6)
	_key.add_child(key_art)
	_key.visible = false
	add_child(_key)

## Житель пока временный; монах нарисован.
func _build_people() -> void:
	_npc = _sprite(NPC, Vector2(NPC_X - 100.0, FLOOR - 298.0), 1)
	# Anchored at his feet, so that breathing does not lift him off the floor.
	_monk = _sprite(MONK, MONK_SPOT, 1)
	_monk.offset = Vector2(-MONK.get_width() * 0.5, -MONK.get_height())
	_monk.scale = Vector2.ONE * (MONK_HEIGHT / MONK.get_height())

# ------------------------------------------------------------------ changes

func show_npc(on: bool) -> void:
	_npc.visible = on

func show_monk(on: bool) -> void:
	_monk.visible = on
	_monk.modulate.a = 1.0

func monk_visible() -> bool:
	return _monk.visible

## Монах тает в воздухе.
func fade_monk(seconds: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(_monk, "modulate:a", 0.0, seconds)
	tween.tween_callback(func(): _monk.visible = false)
	return tween

func set_lantern(kind: String, lit: bool) -> void:
	var sprite: Sprite2D = _lanterns[kind]
	sprite.texture = load("res://assets/props/lantern_%s_%s.png" % [kind, "on" if lit else "off"])

func lantern_lit(kind: String) -> bool:
	return _lanterns[kind].texture.resource_path.ends_with("_on.png")

## Ключ летит по дуге: arc — насколько выше прямой линии.
func fly_key(from: Vector2, to: Vector2, arc: float, seconds: float) -> Tween:
	_key.position = from
	_key.rotation = 0.0
	_key.visible = true
	var tween := create_tween()
	var path := func(t: float) -> void:
		_key.position = from.lerp(to, t) + Vector2(0.0, -arc * 4.0 * t * (1.0 - t))
		_key.rotation = TAU * t * signf(to.x - from.x)
	tween.tween_method(path, 0.0, 1.0, seconds)
	return tween

func hide_key() -> void:
	_key.visible = false

func key_position() -> Vector2:
	return _key.position

func shake_bush(index: int) -> void:
	var bush: Sprite2D = _bushes[index]
	var rest: float = BUSH_X[index] - 135.0
	var tween := create_tween()
	for offset in [9.0, -7.0, 5.0, -3.0, 0.0]:
		tween.tween_property(bush, "position:x", rest + offset, 0.06)

func set_gate_open(open: bool) -> void:
	_gate.texture = load("res://assets/props/gate_%s.png" % ("open" if open else "closed"))

# ------------------------------------------------------------------ memory

func start_memory(hero: Vector2) -> void:
	end_memory()
	_memory_centre = hero
	_show = Node2D.new()
	_show.z_index = 11
	add_child(_show)

	var beloved := Strip.sprite(BELOVED, 8, 7.0)
	beloved.position = hero + Vector2(170, -120)
	beloved.scale = Vector2(0.55, 0.55)
	beloved.flip_h = true
	beloved.modulate.a = 0.0
	_show.add_child(beloved)
	beloved.create_tween().tween_property(beloved, "modulate:a", 0.95, 2.5)

	var petals := CPUParticles2D.new()
	petals.texture = _petal_texture()
	petals.amount = 110
	petals.lifetime = 8.0
	petals.preprocess = 3.0
	petals.position = Vector2(hero.x, -40.0)
	petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	petals.emission_rect_extents = Vector2(1000, 20)
	petals.direction = Vector2(0.4, 1.0)
	petals.spread = 25.0
	petals.gravity = Vector2(6, 22)
	petals.initial_velocity_min = 30.0
	petals.initial_velocity_max = 75.0
	petals.angular_velocity_min = -90.0
	petals.angular_velocity_max = 90.0
	petals.scale_amount_min = 0.7
	petals.scale_amount_max = 1.5
	_show.add_child(petals)

	_butterflies.clear()
	for i in range(7):
		var butterfly := Sprite2D.new()
		butterfly.texture = BUTTERFLY
		_show.add_child(butterfly)
		_butterflies.append(butterfly)
	_move_butterflies()

func end_memory() -> void:
	_butterflies.clear()
	if is_instance_valid(_show):
		_show.queue_free()
	_show = null

func _petal_texture() -> Texture2D:
	var image := Image.create(12, 8, false, Image.FORMAT_RGBA8)
	for x in range(12):
		for y in range(8):
			var dx := (x - 5.5) / 6.0
			var dy := (y - 3.5) / 4.0
			if dx * dx + dy * dy <= 1.0:
				image.set_pixel(x, y, Color(1.0, 0.74 + 0.02 * x, 0.83 + 0.01 * x, 0.92))
	return ImageTexture.create_from_image(image)

func _move_butterflies() -> void:
	for i in range(_butterflies.size()):
		var t := _time * (0.5 + 0.07 * i) + i * 1.9
		_butterflies[i].position = _memory_centre + Vector2(
			cos(t) * (110.0 + 40.0 * i) + 40.0, -150.0 + sin(t * 1.7) * 80.0 - 12.0 * (i % 3))
		_butterflies[i].scale = Vector2(0.35 + 0.35 * absf(sin(_time * 9.0 + i)), 0.6)

# ------------------------------------------------------------------ drawing

func _process(delta: float) -> void:
	_time += delta
	# Quiet breathing.
	_monk.scale.y = MONK_HEIGHT / MONK.get_height() * (1.0 + 0.008 * sin(_time * 1.6))
	_move_butterflies()

func _draw_ground() -> void:
	var width := float(GROUND.get_width())
	var x := -width
	while x < WIDTH + width:
		_ground.draw_texture(GROUND, Vector2(x, FLOOR - 10.0))
		if memory > 0.0:
			_ground.draw_texture(GROUND_MEMORY, Vector2(x, FLOOR - 10.0), Color(1, 1, 1, memory))
		x += width

## Brambles in front of the hero scroll a little faster than the ground.
func _draw_front() -> void:
	var width := float(FRONT.get_width())
	var x := _camera_left - fposmod(_camera_left * 1.25, width)
	while x < _camera_left + _view_width:
		_front.draw_texture(FRONT, Vector2(x, FLOOR + 10.0))
		if memory > 0.0:
			_front.draw_texture(FRONT_MEMORY, Vector2(x, FLOOR + 10.0), Color(1, 1, 1, memory))
		x += width
