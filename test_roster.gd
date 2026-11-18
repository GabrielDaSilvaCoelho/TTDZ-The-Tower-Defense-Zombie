extends SceneTree

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.spawn_rng.seed = 12345
	assert(game.actor_textures.size() == 20)
	for kind in game.actor_textures:
		for animation in game.actor_textures[kind]:
			var texture: Texture2D = game.actor_textures[kind][animation]
			assert(texture != null)
			assert(texture.get_height() in [96,128])
			assert(texture.get_width() % texture.get_height() == 0)
	game.show_recruitment(0)
	assert(game.recruit_choices.get_child_count() == 12)
	game.show_recruitment(4)
	assert(game.recruit_choices.get_child_count() == 5)
	game.money = 0
	game.recruit(4,"knight")
	assert(game.heroes[4].level == 0)
	game.money = 1000
	game.recruit(0,"knight")
	assert(game.heroes[0].level == 0, "Melee cannot occupy a ranged slot")
	for kind in game.RANGED + game.MELEE:
		var slot := 0 if kind in game.RANGED else 4
		for hero in game.heroes:
			hero.level = 0
		game.recruit(slot,kind)
		assert(game.heroes[slot].kind == kind and game.heroes[slot].level == 1)
		game.heroes[slot].cooldown = 0.0
		game.enemies = [{"pos":Vector2(1060,695), "lane":0, "hp":500.0, "max_hp":500.0, "speed":0.0, "attack":1.0, "animation":"Walk", "anim_time":0.0, "kind":"wild"}]
		game._process(0.01)
		assert(game.heroes[slot].animation != "Idle")
		if kind in game.SPECIAL_RANGED:
			assert(game.enemies[0].hp == 500, "Magic and arrows deal damage on arrival")
			var shot: Dictionary = game.shots.back()
			game.heroes[slot].cooldown = 100.0
			game._process(shot.delay+shot.flight+0.001)
		assert(game.enemies[0].hp < 500)
		var duration: float = game.animation_duration(kind,game.heroes[slot].animation)
		assert(game.heroes[slot].cooldown >= duration)
		await process_frame
		game.enemies.clear()
		game._process(duration + 0.01)
		assert(game.heroes[slot].animation == "Idle")
		if kind in game.MELEE:
			var variants := {}
			for n in range(60):
				variants[game.attack_animation(kind)] = true
			assert(variants.size() == 3)
	for hero in game.heroes:
		hero.level = 0
	for kind in game.ZOMBIES:
		game.enemies = [{"pos":Vector2(900,695), "lane":0, "hp":500.0, "max_hp":500.0, "speed":0.0, "attack":1.0, "animation":"Walk", "anim_time":0.0, "kind":kind}]
		game._process(0.01)
		assert(game.enemies[0].animation.begins_with("Attack"))
		await process_frame
		game.enemies[0].hp = 0
		game._process(0.01)
		assert(game.corpses.back().kind == kind)
		await process_frame
		game._process(1.81)
		assert(game.corpses.is_empty())
	game.active = true
	game.remaining = 100
	var spawned := {}
	for n in range(100):
		game.spawn_clock = 0.0
		game._process(0.001)
		spawned[game.enemies.back().kind] = true
	assert(spawned.size() == 7)
	print("PASS: 20 character sets, recruitment rules, all hero attacks, three melee variants, all zombie deaths and mixed spawns")
	quit()
