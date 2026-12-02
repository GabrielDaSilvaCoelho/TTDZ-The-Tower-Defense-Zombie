extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1860,846)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var background = load("res://scripts/environment/ambient_background.gd").new()
	viewport.add_child(background)
	background.set_process(false)
	await process_frame
	background.wind_material.set_shader_parameter("wind_time",0.0)
	await RenderingServer.frame_post_draw
	var first: Image = viewport.get_texture().get_image()
	background.wind_material.set_shader_parameter("wind_time",2.0)
	await process_frame
	await RenderingServer.frame_post_draw
	var second: Image = viewport.get_texture().get_image()
	second.save_png("res://dev/previews/wind_preview.png")
	var grass := 0
	var tree := 0
	var structures := 0
	for y in range(846):
		for x in range(1860):
			if first.get_pixel(x,y) == second.get_pixel(x,y):
				continue
			if y >= 655:
				grass += 1
			if Rect2i(802,313,91,103).has_point(Vector2i(x,y)) or Rect2i(1542,335,114,115).has_point(Vector2i(x,y)):
				tree += 1
			if Rect2i(0,0,790,650).has_point(Vector2i(x,y)) or Rect2i(900,0,960,310).has_point(Vector2i(x,y)):
				structures += 1
	print("Wind: grass=",grass," branches=",tree," protected structures=",structures)
	var ok := grass > 500 and tree > 10 and structures == 0
	print("PASS wind" if ok else "FAIL wind")
	quit(0 if ok else 1)

