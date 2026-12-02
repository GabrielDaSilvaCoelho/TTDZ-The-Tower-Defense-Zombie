extends Node2D
## Roof-anchored sources. Distant plumes are smaller, slower and lighter.
## Each puff gets a new random route every time it respawns at the source,
## so the smoke wanders instead of repeating the same path.
var elapsed := 0.0
const SOURCES: Array[Vector2] = [Vector2(552, 260), Vector2(780, 214), Vector2(1390, 270), Vector2(1790, 213)]
const HEIGHTS: Array[float] = [225.0, 160.0, 135.0, 290.0]
const DRIFTS: Array[float] = [72.0, 38.0, 30.0, 85.0]
const RADII: Array[float] = [30.0, 19.0, 15.0, 43.0]
const LIFETIMES: Array[float] = [10.0, 13.0, 15.0, 9.0]
const OPACITIES: Array[float] = [0.48, 0.32, 0.26, 0.58]
const SHADES: Array[float] = [0.39, 0.44, 0.46, 0.36]
const PUFFS := 40
const BASE_RADII: Array[float] = [7.0, 4.0, 3.5, 7.5]

# Deterministic pseudo-random value in [0, 1) from three numbers.
func rnd(a: float, b: float, c: float) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453, 1.0)

func _draw() -> void:
	for column in range(SOURCES.size()):
		var origin: Vector2 = SOURCES[column]
		var lifetime: float = LIFETIMES[column]
		var shade: float = SHADES[column]
		# A small persistent root connects the moving puffs to the rooftop.
		draw_pixel_puff(origin, BASE_RADII[column], Color(shade, shade + 0.02, shade, OPACITIES[column]), column, origin.y)
		for index in range(PUFFS):
			var raw := (elapsed + float(index) * lifetime / PUFFS + column * 1.31) / lifetime
			var cycle := floorf(raw)            # increments each time the puff respawns
			var age := fposmod(raw, 1.0)
			# New random route for this life cycle (changes at respawn, when the puff is at the source).
			var r1 := rnd(float(column), float(index), cycle)
			var r2 := rnd(float(column) + 5.0, float(index), cycle)
			var r3 := rnd(float(column) + 9.0, float(index), cycle)
			var side := 1.0 if r2 > 0.25 else -1.0      # sometimes drifts the other way
			var drift := DRIFTS[column] * lerpf(0.35, 1.5, r1) * side
			var rise := HEIGHTS[column] * lerpf(0.8, 1.15, r3)
			var point := origin + Vector2(drift * pow(age, 1.3), -rise * age)
			# Per-cycle wobble plus a slow global sway, so the path bends over time.
			point.x += sin(age * lerpf(4.0, 11.0, r3) + r1 * TAU) * lerpf(2.0, 7.0, r2) * age
			point.x += sin(elapsed * 0.4 + column * 2.1 + index * 0.3) * 4.0 * age
			var radius := lerpf(BASE_RADII[column], RADII[column], age)
			# Dense from birth: fading in near the source caused a floating gap.
			var opacity: float = (1.0 - smoothstep(0.40, 1.0, age)) * OPACITIES[column]
			var tint := shade + float(index % 3) * 0.009
			draw_pixel_puff(point, radius, Color(tint, tint + 0.02, tint, opacity), index, origin.y)

func draw_pixel_puff(point: Vector2, radius: float, color: Color, seed_value: int, roof_y: float) -> void:
	var step_size := 2.0
	point = (point / step_size).floor() * step_size
	var rows := ceili(radius / step_size)
	for row in range(-rows, rows + 1):
		var y := float(row) * step_size
		if point.y + y + step_size > roof_y:
			continue
		var fraction := y / radius
		if absf(fraction) > 1.0:
			continue
		var half_width := sqrt(maxf(0.0, 1.0 - fraction * fraction)) * radius
		half_width += sin(float(row) * 0.9 + seed_value) * 1.5
		half_width = maxf(step_size, floorf(half_width / step_size) * step_size)
		draw_rect(Rect2(point + Vector2(-half_width, y), Vector2(half_width * 2.0, step_size)), color)
