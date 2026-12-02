extends Node2D

const COUNTS = [7,6,7,7,1]
const FRAME_SECONDS = [0.14,0.14,0.11,0.14,0.14]
const INTRO_HOLD := 0.7
const INTRO_MOVE := 1.2
var clips: Array = []
var bounds: Array[Rect2] = []
var wave_number := 0
var stage := 0
var elapsed := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in range(5):
		var frames: Array[Texture2D] = []
		var region := Rect2()
		for n in range(COUNTS[i]):
			var texture: Texture2D = load("res://assets/ui/waves/stage_%d_%d.png" % [i+1,n])
			frames.append(texture)
			var used := Rect2(texture.get_image().get_used_rect())
			region = used if n == 0 else region.merge(used)
		clips.append(frames)
		bounds.append(region)
	visible = false

func set_wave(number: int) -> void:
	if number == wave_number:
		return
	wave_number = number
	visible = number > 0
	stage = clampi(number-1,0,4)
	elapsed = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if not visible or elapsed >= maxf(1.3,INTRO_HOLD+INTRO_MOVE):
		return
	elapsed += delta
	queue_redraw()

func current_frame() -> int:
	return mini(int(elapsed/FRAME_SECONDS[stage]),COUNTS[stage]-1)

func intro_progress() -> float:
	if wave_number != 1:
		return 1.0
	var progress := clampf((elapsed-INTRO_HOLD)/INTRO_MOVE,0.0,1.0)
	return progress*progress*(3.0-2.0*progress)

func _draw() -> void:
	if wave_number == 0 or clips.is_empty():
		return
	var font := ThemeDB.fallback_font
	var label := "ONDA %d" % wave_number
	var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	var baseline := (font.get_ascent(26)-font.get_descent(26))/2.0
	var destination := Vector2(180-width/2.0,24-baseline)
	var progress := intro_progress()
	var center := to_local(Vector2(930,423)).lerp(destination,progress)
	var text_scale := lerpf(3.0,1.0,progress)
	draw_set_transform(center,0.0,Vector2.ONE*text_scale)
	var label_pos := Vector2(-width/2.0,baseline)
	draw_string_outline(font,label_pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,26,3,Color("201514"))
	draw_string(font,label_pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("db3036"))
	draw_set_transform(Vector2.ZERO)
	if wave_number > 5:
		# The supplied artwork stops at five. Show the actual round number after that.
		var count_text := str(wave_number)
		var count_size := 108 if wave_number < 10 else 88
		var count_width := font.get_string_size(count_text,HORIZONTAL_ALIGNMENT_LEFT,-1,count_size).x
		var count_pos := Vector2(180.0-count_width/2.0,132.0)
		draw_string_outline(font,count_pos,count_text,HORIZONTAL_ALIGNMENT_LEFT,-1,count_size,8,Color("3b080a"))
		draw_string(font,count_pos,count_text,HORIZONTAL_ALIGNMENT_LEFT,-1,count_size,Color("b51d24"))
		return
	var region := bounds[stage]
	# One scale for all five stages; the strokes retain their proportions.
	var art_scale := minf(180.0/bounds[4].size.x,145.0/bounds[4].size.y)*0.8
	var size := region.size*art_scale
	var rect := Rect2(Vector2(180-size.x,145-size.y),size)
	var texture: Texture2D = clips[stage][current_frame()]
	# The fifth asset is static: reveal it once to mark completion of the group.
	if stage == 4:
		var reveal := clampf(elapsed/0.55,0.0,1.0)
		region.size.y *= reveal
		rect.size.y *= reveal
	if rect.size.y > 0:
		draw_texture_rect_region(texture,rect,region)
