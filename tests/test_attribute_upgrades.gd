extends SceneTree
func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	var game = load("res://scripts/core/main.gd").new()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.recruit(4, "brawler")
	assert(game.heroes[4].level == 1)
	game.money = 10000
	for attribute in ["health", "resistance", "attack"]:
		game.upgrade_hero(4, attribute)
	assert(game.heroes[4].upgrades.attack == 1 and game.heroes[4].upgrades.health == 1 and game.heroes[4].upgrades.resistance == 1)
	assert(game.heroes[4].max_hp > 120)
	game.recruit(0, "soldier_1")
	game.upgrade_hero(0, "range")
	game.upgrade_hero(0, "attack")
	game.upgrade_hero(0, "fire_rate")
	assert(game.heroes[0].upgrades.fire_rate == 1)
	assert(game.heroes[0].upgrades.range == 1 and game.heroes[0].upgrades.attack == 1)
	game.upgrade_hero(0, "health")
	assert(game.heroes[0].upgrades.health == 0)
	game.upgrade_hero(0, "attack")
	game.upgrade_hero(0, "attack")
	assert(game.heroes[0].upgrades.attack == 3)
	print("PASS independent uncapped upgrades")
	quit()

