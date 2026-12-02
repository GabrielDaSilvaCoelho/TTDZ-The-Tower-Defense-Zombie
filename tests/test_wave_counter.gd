extends SceneTree
func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(240,180)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var indicator = load("res://scripts/ui/wave_indicator.gd").new()
	viewport.add_child(indicator)
	indicator.set_wave(6)
	assert(indicator.stage == 4)
	await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://dev/previews/wave_preview_6.png")
	indicator.set_wave(10)
	assert(indicator.stage == 4)
	await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("res://dev/previews/wave_preview_10.png")
	print("PASS wave numbers 6 and 10")
	quit()
