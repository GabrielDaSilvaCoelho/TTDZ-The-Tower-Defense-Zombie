extends SceneTree
func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	var game = load("res://scripts/core/main.gd").new()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.merchant.open_shop()
	assert(game.merchant.shop.visible and game.merchant.actor.animation == "Approval" and game.merchant.actor.sprite_frames.get_animation_loop("Approval"))
	game.merchant.shop.hide()
	assert(game.merchant.actor.animation == "Idle")
	game.merchant.open_shop()
	game.merchant.select_hero("soldier_1")
	assert(game.selected_kind == "soldier_1")
	assert(game.money == 55)
	game.place_selected(0)
	assert(game.heroes[0].level == 1 and game.money == 5)
	game.upgrade_hero(0, "attack")
	assert(game.heroes[0].level == 1 and game.money == 5)
	assert(game.upgrade_cost("soldier_1", 0) == 100)
	assert(game.upgrade_cost("soldier_1", 1) == 200)
	assert(game.upgrade_cost("fire_wizard", 0) == 390)
	assert(game.upgrade_cost("fire_wizard", 1) == 780)
	game.money = 800
	game.merchant.open_shop(true)
	game.upgrade_hero(0, "attack")
	assert(game.heroes[0].upgrades.attack == 1 and game.money == 700)
	game.upgrade_hero(0, "attack")
	game.upgrade_hero(0, "attack")
	assert(game.heroes[0].upgrades.attack == 3 and game.money == 100)
	game.merchant.refresh()
	await process_frame
	await RenderingServer.frame_post_draw
	game.merchant.open_shop()
	game.merchant.aura.show()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://dev/previews/merchant_preview.png")
	print("PASS merchant: selection, placement, insufficient funds and progressive upgrades")
	quit()






