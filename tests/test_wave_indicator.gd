extends SceneTree

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var indicator = game.wave_indicator
	indicator.set_process(false)
	assert(not indicator.visible)
	game.start_wave()
	assert(game.wave == 0 and not indicator.visible)
	game.heroes[0].level = 1
	for number in range(1,12):
		game.active = false
		game.start_wave()
		assert(indicator.wave_number == number)
		assert(indicator.stage == (number-1)%5)
		assert(indicator.current_frame() == 0)
		assert(indicator.intro_progress() == (0.0 if number == 1 else 1.0))
		indicator._process(0.3)
		game.update_hud()
		assert(indicator.elapsed == 0.3, "HUD refresh must not restart animation")
		indicator._process(2.0)
		assert(indicator.intro_progress() == 1.0)
		assert(indicator.current_frame() == indicator.COUNTS[indicator.stage]-1)
		assert(indicator.bounds[indicator.stage].size.y > 0)
		await process_frame
	indicator.set_wave(0)
	assert(not indicator.visible)
	print("PASS: wave advancement, all five animations, final frame hold, wave 6/11 rollover and reset")
	quit()
