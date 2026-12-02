extends SceneTree

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var game = load("res://scripts/core/main.gd").new()
	root.add_child(game)
	game.set_process(false)
	var expected := [game.BOSS_KIND, game.BEAST_KIND, game.SERPENT_KIND, game.MINOTAUR_KIND]
	for kind in expected:
		assert(game.actor_textures.has(kind))
		assert(game.actor_textures[kind].has("Dead"))
	var chosen: Array[String] = []
	for i in range(4):
		chosen.append(game.next_boss_kind())
	for kind in expected:
		assert(chosen.count(kind) == 1)
	assert(game.BEAST_SPEED_MULT > 1.0)
	assert(game.MINOTAUR_SPEED_MULT < game.REAPER_SPEED_MULT)
	assert(game.MINOTAUR_DAMAGE_MULT > game.BEAST_DAMAGE_MULT)
	var skeleton := {"kind": game.BOSS_KIND, "hp": 100.0, "protect_time": 0.5, "animation": "Protect"}
	game.damage_enemy(skeleton, 50.0)
	assert(skeleton.hp == 100.0)
	skeleton.protect_time = 0.0
	game.damage_enemy(skeleton, 50.0)
	assert(skeleton.hp == 50.0)
	for hero in game.heroes:
		hero.level = 1
		hero.hp = 100.0
	var serpent := {"kind": game.SERPENT_KIND, "hp": 100.0, "max_hp": 100.0, "animation": "Special", "anim_time": 0.0, "hurt_time": 0.0, "hurt_cooldown": 0.0, "run_time": 0.0, "run_clock": 0.0, "special_clock": 0.0, "special_time": 0.4, "special_hit": false, "strike_pending": false, "pos": Vector2(1200, 680), "speed": 20.0, "attack": 0.0}
	game.update_serpent(serpent, 0.2, 1000.0, false, 4, 0)
	assert(serpent.special_hit)
	assert(game.heroes[0].slow_time == 3.0)
	game.intro_layer.hide()
	game.active = true
	game.remaining = 1
	game.boss_pending = true
	game.wave = 2
	game.spawn_clock = 0.0
	game._process(0.1)
	assert(game.enemies.size() == 1)
	assert(game.enemies[0].boss)
	assert(game.enemies[0].kind in expected)
	assert(game.enemies[0].boss_scale > 1.0)
	print("PASS four bosses, shuffled order, shield and slow")
	game.free()
	quit()
