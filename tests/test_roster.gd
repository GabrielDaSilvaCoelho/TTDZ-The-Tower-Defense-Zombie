extends SceneTree

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var kinds: Array = game.RANGED + game.MELEE + game.ZOMBIES + [game.BOSS_KIND, game.BEAST_KIND, game.SERPENT_KIND, game.MINOTAUR_KIND]
	assert(game.actor_textures.size() == kinds.size())
	for kind in kinds:
		assert(game.actor_textures.has(kind), "Personagem ausente: %s" % kind)
		for animation in game.actor_textures[kind]:
			var texture: Texture2D = game.actor_textures[kind][animation]
			assert(texture != null, "Animação ausente: %s/%s" % [kind, animation])
			assert(texture.get_height() in [96, 128])
			assert(texture.get_width() % texture.get_height() == 0)
	assert(game.projectile_textures.size() == game.SPECIAL_RANGED.size())
	assert(game.heroes.size() == game.SLOTS.size())
	print("PASS elenco completo e sprites carregados")
	game.free()
	quit()
