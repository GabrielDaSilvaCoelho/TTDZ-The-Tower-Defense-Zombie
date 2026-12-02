extends SceneTree
func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	var manager = load("res://scripts/core/audio_manager.gd").new()
	root.add_child(manager)
	var kinds := ["soldier_1", "soldier_2", "soldier_3", "gangster_1", "gangster_3", "fire_wizard", "lightning_mage", "wanderer", "kitsune", "samurai_archer", "knight", "samurai", "brawler"]
	for kind in kinds:
		var stream: AudioStream = load("res://assets/audio/attacks/%s.wav" % kind)
		assert(stream != null and stream.get_length() > 0.1)
		manager.play_hero_attack(kind)
		await create_timer(0.04).timeout
	assert(manager._attack_streams.size() == kinds.size())
	print("PASS 13 distinct attack sounds loaded and played")
	quit()

