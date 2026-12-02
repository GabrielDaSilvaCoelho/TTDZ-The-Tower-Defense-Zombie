extends SceneTree

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.spawn_rng.seed = 12345
	assert(game.heroes.size() == 6)
	game.heroes[4].level = 1
	game.heroes[5].level = 1
	game.start_wave()
	var heights: Dictionary = {}
	var intervals: Dictionary = {}
	var lanes: Dictionary = {}
	game.remaining = 30
	for n in range(30):
		game.spawn_clock = 0.0
		game._process(0.01)
		var spawned: Dictionary = game.enemies.back()
		assert(spawned.start_y >= 535 and spawned.start_y <= 755)
		heights[int(spawned.start_y)] = true
		intervals[int(game.spawn_clock * 1000)] = true
		lanes[spawned.lane] = true
	assert(heights.size() > 10 and intervals.size() > 10)
	assert(lanes.size() == 2)
	# Every first wave must split 4/3, across many random seeds.
	var orders := {}
	for seed_value in range(100):
		game.active = false
		game.wave = 0
		game.enemies.clear()
		game.spawn_rng.seed = seed_value
		game.start_wave()
		var counts := [0,0]
		var order := ""
		for n in range(7):
			game.spawn_clock = 0.0
			game._process(0.001)
			var spawned: Dictionary = game.enemies.back()
			counts[spawned.lane] += 1
			order += str(spawned.lane)
			assert((spawned.start_y < 630) == (spawned.lane == 1))
		assert(absi(counts[0]-counts[1]) == 1)
		orders[order] = true
	assert(orders.size() > 10, "Balanced waves must still have randomized arrival order")
	game.active = false
	game.enemies.clear()
	for lane in range(2):
		game.enemies.append({"lane":lane, "pos":Vector2.ZERO, "hp":500.0, "max_hp":500.0, "speed":45.0, "attack":0.0, "animation":"Walk", "anim_time":0.0})
	for enemy in game.enemies:
		enemy.hp = 500.0
		enemy.max_hp = 500.0
		var slot: int = game.LANE_MELEE_SLOTS[enemy.lane]
		enemy.pos = game.SLOTS[slot] + Vector2(60,0)
	game._process(0.01)
	assert(game.enemies[0].hp == 482 and game.enemies[1].hp == 482, "Each melee must hit its own lane")
	game.heroes[5].level = 0
	game.heroes[4].cooldown = 0
	game.enemies[0].hp = 0
	# Even inside attack radius, the lower melee cannot attack the upper lane.
	game.enemies[1].pos = game.SLOTS[4] + Vector2(20,0)
	var upper_hp: float = game.enemies[1].hp
	game._process(0.01)
	assert(game.enemies[0].hp == upper_hp, "Cross-lane melee targeting must be blocked")
	print("PASS: six slots, randomized road positions and timing, independent melee defenders")
	quit()
