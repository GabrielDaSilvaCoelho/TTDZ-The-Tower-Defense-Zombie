extends SceneTree
func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	var game = load("res://scripts/core/main.gd").new()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	assert(game.intro_layer.visible)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dev/previews/intro_preview.png")
	game.health = 0
	game._process(0.1)
	assert(not game.ended)
	game.health = 100
	game.start_tutorial()
	assert(game.tutorial_step == 0)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dev/previews/tutorial_preview.png")
	game.merchant.open_shop()
	assert(game.tutorial_step == 1)
	game.merchant.select_hero("soldier_1")
	assert(game.tutorial_step == 2)
	game.recruit(0, "soldier_1")
	assert(game.tutorial_step == 3)
	game.start_wave()
	assert(game.tutorial_step == 4)
	for n in range(2):
		game.enemies.append({"pos": Vector2(1400 + n * 30, 680), "hp": 0.0, "kind": "zombie_1"})
	game.health = 0
	game._process(0.1)
	assert(game.ended and game.game_over_layer.visible)
	var label: Label = game.game_over_layer.get_meta("description")
	assert(game.monsters_killed == 2)
	assert(label.text.contains("Onda alcançada: 1"))
	assert(label.text.contains("Monstros eliminados: 2"))
	assert(label.text.contains("Ondas concluídas: 0"))
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dev/previews/game_over_preview.png")
	print("PASS introduction gate and game over")
	quit()



