extends SceneTree

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	for i in range(4):
		game.heroes[i].level = 1
		var textures: Dictionary = game.soldier_textures[game.SOLDIER_TYPES[i]]
		assert(textures.Shot.get_width() == 512)
		assert(textures.Idle.get_height() == 128)
		assert(game.heroes[i].animation == "Idle")
	game.enemies.append({"pos":Vector2(1200,690), "hp":500.0, "max_hp":500.0, "speed":0.0, "attack":0.0, "animation":"Walk", "anim_time":0.0})
	game._process(0.01)
	assert(game.enemies[0].hp == 460.0, "All four ranged defenders must damage target")
	for i in range(4):
		assert(game.heroes[i].animation == "Shot")
	# Allow real draw calls to exercise atlas slicing for all three soldier types.
	await process_frame
	await process_frame
	game.enemies.clear()
	game._process(0.41)
	for i in range(4):
		assert(game.heroes[i].animation == "Idle", "Shot must finish and return to idle")
	await process_frame
	for hero in game.heroes:
		hero.level = 0
	for kind in game.GUNNERS:
		var hero: Dictionary = game.heroes[0]
		hero.kind = kind
		hero.level = 1
		hero.cooldown = 0.0
		game.enemies = [{"pos":Vector2(1200,690), "hp":500.0, "max_hp":500.0, "speed":0.0, "attack":0.0, "animation":"Walk", "anim_time":0.0}]
		game._process(0.01)
		assert(game.ranged_shot_frame(kind,0.0) == game.SHOT_START[kind])
		game._process(game.animation_duration(kind,"Shot")+0.01)
		assert(hero.animation == "Shot", "Keep weapon aimed between shots while a target exists")
		assert(game.ranged_shot_frame(kind,hero.anim_time) == game.AIM_FRAME[kind])
		assert(game.enemies[0].hp == 490, "Holding aim must not deal additional damage")
		game._process(hero.cooldown+0.01)
		assert(hero.animation == "Shot" and hero.anim_time == 0.0)
		assert(game.enemies[0].hp == 480)
		await process_frame
		game.enemies.clear()
		game._process(game.animation_duration(kind,"Shot")+0.01)
		assert(hero.animation == "Idle")
	print("PASS: all ranged shot segments, aimed pauses, repeated fire, damage cadence and return to idle")
	quit()
