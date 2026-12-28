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

## Waits for something that happens at the end of an animation.
func until(condition: Callable, seconds := 12.0) -> bool:
	var left := seconds
	while not condition.call() and left > 0.0:
		await wait(0.1)
		left -= 0.1
	return condition.call()

func answer(text: String) -> void:
	main.riddle.set_answer(text)
	main.riddle.submit()
	await wait(0.1)

## Presses keys as a computer keyboard would.
func type_and_enter(text: String) -> void:
	for i in range(text.length()):
		var letter := InputEventKey.new()
		letter.pressed = true
		letter.unicode = text.unicode_at(i)
		root.push_input(letter)
	await process_frame
	check(main.riddle.typed() == text, "буквы с клавиатуры попадают в поле: " + text)
	var enter := InputEventKey.new()
	enter.pressed = true
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	root.push_input(enter)
	await wait(0.1)

func climb_to_monk() -> void:
	await stand(2940.0)
	main.player.jump()
	await wait(1.1)
	check(absf(main.player.position.y - 500.0) < 6.0, "запрыгнул на первую доску колокольни")
	main.player.position.x = 2860.0
	await wait(0.2)
	main.player.jump()
	await wait(1.1)
	check(absf(main.player.position.y - 400.0) < 6.0, "запрыгнул на вторую доску")
	main.player.jump()
	await wait(1.1)
	check(absf(main.player.position.y - 300.0) < 6.0, "поднялся к монаху")

func finish_memory(what: String) -> void:
	check(await until(func(): return main.backdrop.memory > 0.9 and main.dialogue.is_active()),
		what + ": мир расцвёл и звучит воспоминание")
	await talk_through()
	check(await until(func(): return main.mode == main.Mode.PLAY), what + ": управление вернулось")
	check(main.flags["has_key"], what + ": ключ получен")
	check(main.backdrop.memory < 0.05 and main.haze < 0.05, what + ": мир вернулся к обычному")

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

	print("Компьютер и телефон")
	check(not main.touch_screen and not main.touch.visible, "на компьютере экранных кнопок нет")
	main.touch_screen = true
	main._set_mode(main.Mode.PLAY)
	check(main.touch.visible, "на телефоне кнопки есть")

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
	main.touch_screen = false
	main._set_mode(main.Mode.PLAY)

	print("НПС")
	await stand(780.0)
	check(main.current_spot() == "npc", "рядом с НПС есть действие")
	check(main.hud.prompt_text() == "E — Говорить", "подсказка с клавишей действия")
	main.interact()
	await wait(0.2)
	check(main.dialogue.is_active(), "разговор начался")
	await talk_through()
	check(main.flags["npc_met"], "знакомство запомнено")

	print("Свет")
	await stand(1350.0)
	await flash()
	await wait(0.8)
	check(main.dim > 0.3, "после света мир тускнеет")
	check(main.level.lantern_lit("candle"), "свет зажёг фонарь")
	await wait(2.5)
	check(main.dim < 0.05, "потом всё возвращается")

	print("Ворота заперты")
	await stand(4580.0)
	main.interact()
	await wait(0.1)
	check(main.mode == main.Mode.PLAY and not main.flags["gate_passed"], "без ключа не пройти")

	print("Колокольня и монах")
	await climb_to_monk()
	check(main.current_spot() == "monk", "рядом с монахом есть действие")
	main.interact()
	await wait(0.2)
	check(main.dialogue.is_active(), "монах говорит")
	await talk_through()
	check(main.mode == main.Mode.RIDDLE and main.riddle.is_open(), "появилась загадка")
	check(main.hud.objective() == "Разгадай загадку монаха.", "цель обновилась")
	main.riddle.dismiss()
	check(main.mode == main.Mode.PLAY and not main.riddle.is_open(), "можно уйти подумать")
	main.interact()
	await wait(0.2)
	check(main.riddle.is_open() and not main.dialogue.is_active(), "вернулся к загадке без вступления")

	print("Почти верные ответы")
	await type_and_enter("прости")
	check(main.riddle.reply_text().contains("Близко"), "Enter отправляет ответ")
	await type_and_enter("прощение")
	check(main.riddle.reply_text().contains("родня"), "после ответа можно сразу печатать дальше")
	for near in [["прости", "Близко"], ["Прощение.", "родня"], ["До свидания!", "вернуться"]]:
		await answer(near[0])
		check(main.riddle.reply_text().contains(near[1]), "ответ монаха на «%s»" % near[0])
	check(main.wrong_answers == 0 and main.riddle.is_open(), "почти верные не тратят попытку")

	print("Верный ответ")
	await answer("  Прощай! ")
	check(not main.riddle.is_open() and main.dialogue.is_active(), "загадка разгадана")
	await talk_through()
	await finish_memory("после верного ответа")
	check(not main.level.monk_visible(), "монах исчез")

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
	check(main.flags["has_key"] and not main.level.monk_visible(), "прогресс загружен")

	print("Три ошибки: ключ в боярышнике")
	main.queue_free()
	await wait(0.3)
	Save.erase()
	await start_main()
	main.start_game(true)
	await wait(0.2)
	await talk_through()
	await stand(2800.0, 300.0)
	main.interact()
	await wait(0.2)
	await talk_through()
	check(main.riddle.is_open(), "появилась загадка")
	await answer("смерть")
	await answer("")
	await answer("люблю")
	check(main.wrong_answers == 2 and main.riddle.is_open(), "две ошибки, пустой ответ не считается")
	await answer("память")
	check(not main.riddle.is_open() and main.dialogue.is_active(), "после третьей ошибки монах отвечает")
	await talk_through()
	check(await until(func(): return main.camera.position.x > 3300.0), "камера летит за ключом")
	check(await until(func(): return main.mode == main.Mode.PLAY), "управление вернулось")
	check(not main.level.monk_visible(), "монах исчез")
	check(main.haze > 0.5, "мир посерел")
	check(main.hud.objective() == "Найди ключ в кустах боярышника.", "цель: найти ключ")

	print("Выход во время поиска")
	main.queue_free()
	await wait(0.3)
	await start_main()
	main.start_game(false)
	await wait(0.3)
	check(main.flags["key_thrown"] and not main.level.monk_visible() and main.haze > 0.5,
		"после перезапуска ключ всё ещё в кустах")

	print("Поиск ключа")
	await stand(3400.0)
	check(main.current_spot() == "bush", "у куста можно искать")
	main.interact()
	await wait(0.2)
	check(main.mode == main.Mode.PLAY and not main.flags["has_key"], "в этом кусте пусто")
	await stand(3650.0)
	main.interact()
	await wait(1.0)
	check(main.story_card.is_open(), "руки в царапинах")
	main.story_card.advance()
	await finish_memory("после поиска")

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
