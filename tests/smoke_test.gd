extends SceneTree
## Проходит первый район от начала до конца и проверяет каждый шаг.
## Запуск: godot --headless --path . --script res://tests/smoke_test.gd

const Save := preload("res://scripts/save_manager.gd")

var main
var failures := 0

func _initialize() -> void:
	_run()

func check(condition: bool, what: String) -> void:
	if condition:
		print("  ok    ", what)
	else:
		failures += 1
		print("::error::TEST FAILED: ", what)

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func stand(x: float, y := 602.0) -> void:
	main.player.position = Vector2(x, y)
	main.player.velocity = Vector2.ZERO
	await wait(0.3)

func talk_through() -> void:
	var steps := 0
	while main.dialogue.is_active() and steps < 60:
		main.dialogue.advance()
		steps += 1
		await process_frame
	await wait(0.1)

func flash() -> void:
	main.player.light_cooldown = 0.0
	main.player.release_light()
	await wait(0.2)

func banish(index: int) -> void:
	var soul = main.level.souls[index]
	soul.light_from(soul.position, 9999.0)

func start_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await wait(0.5)

func _run() -> void:
	await process_frame
	Save.erase()
	await start_main()

	print("Меню")
	check(main.mode == main.Mode.TITLE, "игра открывается в главном меню")
	check(main.title.is_open(), "меню видно")

	print("Начало")
	main.start_game(true)
	await wait(0.2)
	check(main.dialogue.is_active(), "идёт вступление")
	await talk_through()
	check(main.mode == main.Mode.PLAY, "после вступления можно играть")
	await wait(0.6)
	check(main.player.is_on_floor(), "герой стоит на земле")

	print("Ходьба, бег, прыжок")
	var from_x: float = main.player.position.x
	Input.action_press("move_right")
	await wait(0.8)
	var walked: float = main.player.position.x - from_x
	check(walked > 60.0, "идёт вправо")
	check(main.player.animation_name() == &"walk", "анимация шага")
	Input.action_press("run")
	await wait(0.8)
	check(main.player.animation_name() == &"run", "анимация бега")
	Input.action_release("run")
	Input.action_release("move_right")
	await wait(0.5)
	check(main.player.animation_name() == &"idle", "остановился")
	main.player.jump()
	await wait(0.25)
	check(main.player.position.y < 560.0, "прыгает")
	check(main.player.animation_name() == &"jump", "анимация прыжка")
	await wait(1.0)
	check(main.player.is_on_floor(), "приземлился")

	print("Сенсорное управление")
	var stick := Vector2(200.0, main.touch.get_viewport_rect().size.y - 150.0)
	main.touch.press(3, stick)
	main.touch.drag(stick + Vector2(120.0, 0.0))
	check(main.touch.axis == 1.0 and main.touch.running, "стик до конца — бег")
	main.touch.drag(stick + Vector2(-50.0, 0.0))
	check(main.touch.axis == -1.0 and not main.touch.running, "стик наполовину — шаг")
	main.touch.press(4, main.touch.button_centre("jump"))
	await wait(0.2)
	check(main.player.position.y < 590.0, "прыжок вторым пальцем во время движения")
	main.touch.release(3)
	check(main.touch.axis == 0.0, "палец убран — герой стоит")
	await wait(1.0)

	print("НПС")
	await stand(780.0)
	check(main.current_spot() == "npc", "рядом с НПС есть действие")
	main.interact()
	await wait(0.2)
	check(main.dialogue.is_active(), "разговор начался")
	await talk_through()
	check(main.flags["npc_met"], "знакомство запомнено")

	print("Заблудшая душа и свет")
	await stand(1180.0)
	await wait(0.3)
	var soul = main.level.souls[0]
	soul.position.x = main.player.position.x + 170.0
	await flash()
	check(soul.is_gone(), "свет рассеивает душу")
	await wait(0.8)
	check(main.dim > 0.3, "после света мир тускнеет")
	await wait(2.5)
	check(main.dim < 0.05, "потом всё возвращается")

	print("Урон и возвращение")
	soul.reset()
	for i in range(3):
		main.player._invulnerable = 0.0
		main.player.take_hit(main.player.position.x + 40.0)
	await wait(3.0)
	check(main.mode == main.Mode.PLAY, "после потери сил игра продолжается")
	check(main.player.health == 3, "силы восстановлены")
	check(absf(main.player.position.x - 700.0) < 80.0, "вернулся к НПС")

	print("Уступы и вещь")
	banish(1)
	await stand(3670.0)
	main.player.jump()
	await wait(1.2)
	check(absf(main.player.position.y - 492.0) < 6.0, "запрыгнул на первый уступ")
	main.player.position.x = 3790.0
	await wait(0.2)
	Input.action_press("move_right")
	main.player.jump()
	await wait(0.75)
	Input.action_release("move_right")
	await wait(0.5)
	check(absf(main.player.position.y - 385.0) < 6.0, "запрыгнул на второй уступ")
	await stand(3995.0, 385.0)
	check(main.current_spot() == "item", "вещь можно взять")
	main.interact()
	check(main.flags["medallion_found"], "вещь взята")

	print("Душа")
	await stand(2060.0)
	check(main.current_spot() == "soul", "рядом с душой есть действие")
	main.interact()
	await wait(0.2)
	await talk_through()
	check(main.flags["soul_saved"], "душа спасена")

	print("Ворота заперты")
	await stand(4580.0)
	main.interact()
	await wait(0.1)
	check(main.mode == main.Mode.PLAY and not main.flags["gate_passed"], "без ключа не пройти")

	print("Три фонаря")
	await stand(2480.0)
	main.interact()
	await wait(0.2)
	await talk_through()
	await stand(2750.0)
	await flash()
	check(main.lit.is_empty(), "неверный порядок гасит огни")
	for x in [3050.0, 3350.0, 2750.0]:
		await stand(x)
		await flash()
	check(main.flags["lanterns_solved"], "головоломка решена")
	check(main.level.key_visible(), "появился ключ")

	print("Ключ и воспоминание")
	await stand(3050.0)
	await wait(4.5)
	check(main.backdrop.memory > 0.9, "мир расцвёл")
	check(main.dialogue.is_active(), "звучит воспоминание")
	await talk_through()
	await wait(3.0)
	check(main.flags["has_key"], "ключ получен")
	check(main.backdrop.memory < 0.05, "мир снова серый")
	check(main.mode == main.Mode.PLAY, "управление вернулось")

	print("Ворота и карта")
	await stand(4580.0)
	main.interact()
	await wait(0.2)
	await talk_through()
	check(main.mode == main.Mode.MAP and main.map_screen.is_open(), "открылась карта города")
	for place in ["catacombs", "castle", "loisa"]:
		main.map_screen.select(place)
		check(main.map_screen.info_text().length() > 10, "описание локации " + place)
	main.map_screen.close()
	await wait(0.2)
	check(main.mode == main.Mode.PLAY, "карта закрывается")

	print("Пауза")
	main.toggle_pause()
	check(paused and main.pause_menu.is_open(), "пауза")
	main.open_map()
	check(main.map_screen.is_open(), "карта из паузы")
	main.map_screen.close()
	check(main.mode == main.Mode.PAUSE, "обратно в паузу")
	main.resume()
	check(not paused and main.mode == main.Mode.PLAY, "снова игра")

	print("Сохранение")
	main.queue_free()
	await wait(0.3)
	await start_main()
	check(main.title.has_save, "меню предлагает продолжить")
	main.start_game(false)
	await wait(0.5)
	check(main.flags["has_key"] and main.flags["soul_saved"], "прогресс загружен")

	print("Концовка «Отпустить»")
	main.queue_free()
	await wait(0.3)
	var ending = load("res://scenes/ending_release.tscn").instantiate()
	root.add_child(ending)
	await wait(0.5)
	check(ending.cars.size() == 2, "сцена собралась")
	ending.set_process(false)
	ending.set_time(2.0)
	check(ending.cars[0].visible or ending.cars[1].visible, "машина на дороге")
	ending.set_time(8.0)
	check(ending.eyes.modulate.a > 0.9, "герой закрывает глаза")
	ending.set_process(true)
	await wait(0.3)
	ending.queue_free()

	Save.erase()
	print("Итог: ошибок ", failures)
	quit(1 if failures > 0 else 0)
