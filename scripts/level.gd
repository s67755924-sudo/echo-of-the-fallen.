extends Node2D
## Разрушенное святилище: земля, уступы, предметы и те, кто здесь живёт.

const Strip := preload("res://scripts/sprite_strip.gd")
const LostSoul := preload("res://scripts/lost_soul.gd")

const GROUND := preload("res://assets/districts/sanctuary/ground.png")
const GROUND_MEMORY := preload("res://assets/districts/sanctuary/ground_memory.png")
const FRONT := preload("res://assets/districts/sanctuary/front.png")
const FRONT_MEMORY := preload("res://assets/districts/sanctuary/front_memory.png")
const KEEPER := preload("res://assets/characters/keeper.png")
const KEEPER_SPEAK := preload("res://assets/characters/keeper_speak.png")
const BELLMAN := preload("res://assets/characters/bellman.png")
const BELOVED := preload("res://assets/characters/beloved.png")
const BUTTERFLY := preload("res://assets/characters/butterfly.png")
const GLOW := preload("res://assets/props/glow.png")
const LEDGE := preload("res://assets/props/ledge.png")

const WIDTH := 4800.0
const FLOOR := 602.0
const KEEPER_X := 820.0
const BELLMAN_X := 2100.0
const BELL_X := 2215.0
const STELE_X := 2480.0
const GATE_X := 4600.0
const LANTERN_X := {"candle": 2750.0, "moon": 3050.0, "flower": 3350.0}
## Centre of each ledge and the height of its top.
const LEDGES := [Vector2(3700, 492), Vector2(3960, 385)]
const MEDALLION := Vector2(3995, 385)
const KEY_SPOT := Vector2(3050, 440)
const SOUL_HOMES := [1400.0, 3980.0]

## 0 — настоящее, 1 — воспоминание.
var memory := 0.0:
	set(value):
		memory = value
		if _ground != null:
			_ground.queue_redraw()
var souls: Array[LostSoul] = []

var _camera_left := 0.0
var _view_width := 1280.0
var _time := 0.0
var _ground: Node2D
var _front: Node2D
var _keeper: AnimatedSprite2D
var _bellman: AnimatedSprite2D
var _medallion: Sprite2D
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

func build_souls(target: CharacterBody2D) -> void:
	for x in SOUL_HOMES:
		var soul := LostSoul.new()
		soul.position = Vector2(x, FLOOR)
		soul.target = target
		soul.z_index = 6
		add_child(soul)
		souls.append(soul)

func follow(camera_left: float, view_width: float) -> void:
	_camera_left = camera_left
	_view_width = view_width
	_front.queue_redraw()

## What the hero can do where he stands ("" = nothing).
func nearby(at: Vector2, medallion_taken: bool, soul_saved: bool) -> String:
	if not medallion_taken and absf(at.x - MEDALLION.x) < 75.0 and absf(at.y - MEDALLION.y) < 40.0:
		return "medallion"
	if at.y < FLOOR - 40.0:
		return ""
	if absf(at.x - KEEPER_X) < 120.0:
		return "keeper"
	if not soul_saved and absf(at.x - BELLMAN_X) < 100.0:
		return "bellman"
	if absf(at.x - STELE_X) < 90.0:
		return "stele"
	if absf(at.x - GATE_X) < 140.0:
		return "gate"
	return ""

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
		_solid(Vector2(ledge.x, ledge.y + 10.0), Vector2(236.0, 20.0), true)
		_sprite(LEDGE, Vector2(ledge.x - 120.0, ledge.y - 3.0), 0)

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
	_prop("bell", BELL_X, 279.0, 230.0)
	_prop("stele", STELE_X, 170.0, 130.0)
	_gate = _prop("gate_closed", GATE_X, 440.0, 300.0)
	for kind in LANTERN_X:
		_lanterns[kind] = _prop("lantern_%s_off" % kind, LANTERN_X[kind], 229.0, 150.0)
	_medallion = _sprite(load("res://assets/props/medallion.png"), MEDALLION + Vector2(-35, -68), 1)

	_key = Node2D.new()
	_key.position = KEY_SPOT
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
	key_art.scale = Vector2(0.7, 0.7)
	_key.add_child(key_art)
	_key.visible = false
	add_child(_key)

func _build_people() -> void:
	var frames := SpriteFrames.new()
	Strip.add(frames, &"idle", KEEPER, 8, 6.0)
	Strip.add(frames, &"speak", KEEPER_SPEAK, 8, 6.0)
	_keeper = AnimatedSprite2D.new()
	_keeper.sprite_frames = frames
	_keeper.position = Vector2(KEEPER_X, FLOOR + 4.0)
	_keeper.scale = Vector2(0.68, 0.68)
	_keeper.flip_h = true
	_keeper.z_index = 1
	add_child(_keeper)
	keeper_speak(false)

	_bellman = Strip.sprite(BELLMAN, 8, 6.0)
	_bellman.position = Vector2(BELLMAN_X, FLOOR + 2.0)
	_bellman.offset = Vector2(0, -150)
	_bellman.scale = Vector2(0.66, 0.66)
	_bellman.flip_h = true
	_bellman.z_index = 1
	add_child(_bellman)

# ------------------------------------------------------------------ changes

func keeper_speak(speaking: bool) -> void:
	_keeper.offset = Vector2(33, -167) if speaking else Vector2(0, -174)
	_keeper.play(&"speak" if speaking else &"idle")

func show_keeper(on: bool) -> void:
	_keeper.visible = on

func set_lantern(kind: String, lit: bool) -> void:
	var sprite: Sprite2D = _lanterns[kind]
	sprite.texture = load("res://assets/props/lantern_%s_%s.png" % [kind, "on" if lit else "off"])

func show_key(on: bool) -> void:
	_key.visible = on

func key_visible() -> bool:
	return _key.visible

func set_gate_open(open: bool) -> void:
	_gate.texture = load("res://assets/props/gate_%s.png" % ("open" if open else "closed"))

func show_medallion(on: bool) -> void:
	_medallion.visible = on

func show_bellman(on: bool) -> void:
	_bellman.visible = on
	_bellman.position.y = FLOOR + 2.0
	_bellman.modulate = Color.WHITE

## The saved soul turns golden and rises.
func free_bellman() -> void:
	var tween := create_tween()
	tween.tween_property(_bellman, "modulate", Color(1.6, 1.35, 0.85, 1.0), 0.8)
	tween.tween_property(_bellman, "position:y", FLOOR - 260.0, 2.4)
	tween.parallel().tween_property(_bellman, "modulate:a", 0.0, 2.4)
	tween.tween_callback(func(): _bellman.visible = false)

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
	if _key.visible:
		_key.position.y = KEY_SPOT.y + sin(_time * 2.2) * 9.0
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
