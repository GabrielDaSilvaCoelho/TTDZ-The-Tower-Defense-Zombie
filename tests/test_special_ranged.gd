extends SceneTree

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.money = 5000
	for kind in game.SPECIAL_RANGED:
		var config: Dictionary = game.CASTS[kind]
		var texture: Texture2D = game.projectile_textures[kind]
		assert(texture.get_width() == int(config.cell.x)*(config.travel_frames+config.impact_frames))
		assert(texture.get_height() == int(config.cell.y))
		for index in range(4):
			game.heroes[index].level = 0
			game.recruit(index,kind)
			assert(game.heroes[index].kind == kind)
			var muzzle: Vector2 = game.muzzle_position(index,0)
			assert(muzzle.x > game.SLOTS[index].x and muzzle.y < game.SLOTS[index].y)
			game.heroes[index].level = 0
		game.recruit(0,kind)
		game.shots.clear()
		var target := {"pos":Vector2(1250,680),"hp":500.0,"max_hp":500.0,"lane":0,"speed":0.0,"attack":1.0,"animation":"Walk","anim_time":0.0,"kind":"zombie_1"}
		game.enemies = [target]
		game._process(0.001)
		game.heroes[0].cooldown = 100.0
		assert(target.hp == 500)
		var shot: Dictionary = game.shots.back()
		game._process(shot.delay+shot.flight*0.5)
		assert(target.hp == 500)
		await process_frame
		game._process(shot.flight*0.5+0.001)
		assert(target.hp == 490 and shot.impacted)
		await process_frame
		game._process(0.02)
		assert(target.hp == 490, "An impact must deal damage exactly once")
		game.enemies.clear()
		game._process(1.0)
		assert(game.shots.is_empty())
		assert(game.heroes[0].animation == "Idle")
		game.heroes[0].level = 0
	game.show_recruitment(0)
	await process_frame
	assert(game.recruit_panel.position.y+game.recruit_panel.size.y <= 846, "All ten ranged options must fit above the HUD")
	print("PASS: five special ranged units in four slots, projectile cells, launch origins, flight, impact damage, cleanup and menu fit")
	quit()
