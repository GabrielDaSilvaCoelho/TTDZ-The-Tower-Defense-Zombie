extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1860, 846)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var background = load("res://scripts/environment/ambient_background.gd").new()
	viewport.add_child(background)
	background.set_process(false)
	await process_frame
	background.smoke_layer.elapsed = 0.0
	background.smoke_layer.queue_redraw()
	await RenderingServer.frame_post_draw
	var first: Image = viewport.get_texture().get_image()
	first.save_png("res://dev/previews/ambient_preview_0.png")
	background.smoke_layer.elapsed = 2.0
	background.smoke_layer.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var second: Image = viewport.get_texture().get_image()
	second.save_png("res://dev/previews/ambient_preview_2.png")
	var smoke_changes := 0
	var leaf_changes := 0
	var wall_changes := 0
	for y in range(846):
		for x in range(1860):
			if first.get_pixel(x,y) != second.get_pixel(x,y):
				if Rect2i(560,25,215,275).has_point(Vector2i(x,y)):
					smoke_changes += 1
				if Rect2i(100,720,700,110).has_point(Vector2i(x,y)):
					leaf_changes += 1
				if Rect2i(0,300,1860,546).has_point(Vector2i(x,y)):
					wall_changes += 1
	print("Ambient changed pixels: smoke=", smoke_changes, " foliage=", leaf_changes, " wall=", wall_changes)
	var ok := smoke_changes > 500 and leaf_changes == 0 and wall_changes == 0
	print("PASS ambient render" if ok else "FAIL ambient render")
	quit(0 if ok else 1)



