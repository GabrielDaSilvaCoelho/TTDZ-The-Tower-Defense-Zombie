extends SceneTree

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.money = 1000
	for kind in game.MELEE:
		game.recruit(4,kind)
		game.recruit(5,"samurai")
		game.heroes[4].cooldown = 100.0
		game.heroes[5].cooldown = 100.0
		game.health = 100
		var enemy := {"pos":game.SLOTS[4]+Vector2(60,0),"lane":0,"hp":1000.0,"max_hp":1000.0,"speed":45.0,"attack":0.0,"animation":"Walk","anim_time":0.0,"kind":"zombie_1"}
		game.enemies = [enemy]
		game._process(0.5)
		assert(game.health == 100, "Living melee must protect base completely")
		assert(game.heroes[4].hp == 108)
		assert(game.heroes[5].hp == 120, "Other lane defender must not be damaged")
		game.heroes[4].hp = 12
		enemy.attack = 0
		game._process(0.01)
		assert(game.heroes[4].hp == 0 and game.heroes[4].animation == "Dead")
		assert(game.health == 100, "Fatal melee hit must not spill into base")
		var cash: int = game.money
		game.recruit(4,kind)
		assert(game.money == cash, "Cannot replace during death animation")
		var x: float = enemy.pos.x
		game.heroes[4].cooldown = 0.0
		game._process(0.1)
		assert(enemy.pos.x < x and enemy.animation == "Walk", "Zombie must advance toward the marked tower point")
		assert(game.health == 100, "Walking zombies must not damage base")
		assert(enemy.hp == 1000, "Dead defender must stop attacking")
		await process_frame
		game._process(game.animation_duration(kind,"Dead",5.0)+0.6)
		assert(game.heroes[4].level == 0)
		if enemy.pos.x > game.LANE_ENDS[0].x:
			game._process((enemy.pos.x-game.LANE_ENDS[0].x)/(enemy.speed*game.ZOMBIE_MOVE_SPEED)+0.01)
		assert(enemy.pos == game.LANE_ENDS[0], "Zombie must stop exactly at the marked point")
		assert(game.health == 100)
		game._process(0.5)
		assert(game.health == 92, "Zombie must damage base only after arrival")
		game.recruit(4,kind)
		assert(game.heroes[4].hp == 120 and game.heroes[4].animation == "Idle")
		game._process(1.3)
		assert(game.health == 84, "A zombie already past the defender keeps attacking the base")
		assert(game.heroes[4].hp == 120)
		game.heroes[4].level = 0
		game.enemies.clear()
	print("PASS: all melee deaths, advance to marked point, no damage in transit and base attack on arrival")
	quit()
