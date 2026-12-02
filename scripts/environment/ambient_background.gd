extends Sprite2D
## Static artwork with an independent layer of rising, dissipating smoke.
var elapsed := 0.0
var smoke_layer
var wind_material: ShaderMaterial

func _ready() -> void:
	texture = preload("res://assets/environment/mapa_sem_fumaca.png")
	centered = false
	scale = Vector2(1860.0, 846.0) / texture.get_size()
	z_index = -100
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wind_material = ShaderMaterial.new()
	wind_material.shader = preload("res://shaders/environment/vegetation_wind.gdshader")
	material = wind_material
	smoke_layer = preload("res://scripts/environment/rising_smoke.gd").new()
	add_child(smoke_layer)

func _process(delta: float) -> void:
	elapsed += delta
	wind_material.set_shader_parameter("wind_time", elapsed)
	smoke_layer.elapsed = elapsed
	smoke_layer.queue_redraw()
