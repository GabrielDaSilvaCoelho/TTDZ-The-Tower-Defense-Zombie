extends Node2D

const ART = preload("res://assets/ui/base_health.png")
const PIXEL_SCALE := 5.0
var empty_texture: ImageTexture
var fill_texture: ImageTexture
var value := 100.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Preserve the supplied frame. Separate only its red interior for clipping.
	var empty := ART.get_image().get_region(Rect2i(3,7,122,14))
	var fill := Image.create(122,14,false,Image.FORMAT_RGBA8)
	for y in range(empty.get_height()):
		for x in range(empty.get_width()):
			var color := empty.get_pixel(x,y)
			if color.a > 0.0 and color.r > 0.5 and color.r > color.g * 2.0:
				fill.set_pixel(x,y,color)
				empty.set_pixel(x,y,Color("331b20"))
	empty_texture = ImageTexture.create_from_image(empty)
	fill_texture = ImageTexture.create_from_image(fill)
	queue_redraw()

func set_health(current: float) -> void:
	value = clampf(current,0.0,100.0)
	queue_redraw()

func _draw() -> void:
	if empty_texture == null:
		return
	var font := ThemeDB.fallback_font
	draw_texture_rect(empty_texture,Rect2(0,0,610,70),false)
	# The red interior spans x=5..116 in the cropped asset.
	var width := 112.0 * value / 100.0
	if width > 0.0:
		draw_texture_rect_region(fill_texture,Rect2(5*PIXEL_SCALE,0,width*PIXEL_SCALE,70),Rect2(5,0,width,14))
	var caption := "%d%%" % int(value)
	var text_width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	var origin := Vector2((610-text_width)/2.0,37)
	draw_string_outline(font,origin,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14,2,Color("1c1014"))
	draw_string(font,origin,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
