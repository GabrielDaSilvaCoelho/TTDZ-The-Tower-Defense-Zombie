extends SceneTree

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.heroes[4].level = 1
	game.start_wave()
	game._process(0.2)
	assert(game.enemies.size() == 1, "Wave must spawn a zombie")
	var zombie: Dictionary = game.enemies[0]
	zombie.lane = 0
	zombie.start_y = 695.0
	assert(zombie.animation == "Walk")
	var initial_x: float = zombie.pos.x
	game._process(0.1)
	assert(zombie.pos.x < initial_x, "Zombie must walk left")
	zombie.pos = game.SLOTS[4] + Vector2(60,0)
	game._process(0.1)
	assert(zombie.animation.begins_with("Attack"), "Zombie must attack at defender")
	game.heroes[4].level = 0
	var initial_health: int = game.health
	game._process(0.6)
	assert(game.health == initial_health)
	game.active = false
	game._process(4.0)
	# Without the defender, reach the marked tower point before attacking.
	assert(zombie.pos == game.LANE_ENDS[0])
	game._process(0.6)
	assert(game.health < initial_health, "Attack must damage base")
	zombie.hp = 0
	var initial_money: int = game.money
	game._process(0.01)
	assert(game.corpses.size() == 1, "Death animation must be retained")
	assert(game.money == initial_money + 12, "Reward must be issued once")
	game.remaining = 0
	game._process(2.0)
	assert(game.corpses.is_empty(), "Death animation must expire")
	print("PASS: walk, attack, damage, death, reward and corpse cleanup")
	quit()
