@tool
extends Node2D
class_name Fog
## Hareketli sis / pus katmanı (shaders/fog.gdshader). Çarpışma yok, sadece hava.

@export var size := Vector2(1000, 200):
	set(v):
		size = v
		_sync()
@export_range(0.0, 1.0) var density := 0.3:
	set(v):
		density = v
		_sync()
@export var value := 0.6:
	set(v):
		value = v
		_sync()
@export var noise_scale := 0.004:
	set(v):
		noise_scale = v
		_sync()
@export var drift := Vector2(14, 0):
	set(v):
		drift = v
		_sync()
## Üstten kaçta kaçlık kısım yumuşakça kaybolur (0..1).
@export_range(0.0, 1.0) var fade_top := 0.7:
	set(v):
		fade_top = v
		_sync()
@export_range(0.0, 1.0) var fade_bottom := 0.1:
	set(v):
		fade_bottom = v
		_sync()
## Şimşek çakınca aydınlansın mı.
@export var react_to_lightning := false

var _mat: ShaderMaterial

## Tüm sis katmanlarının paylaştığı dikişsiz gürültü dokusu (bir kez üretilir).
static var _noise: NoiseTexture2D

static func _noise_tex() -> NoiseTexture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.012
		n.fractal_octaves = 4
		_noise = NoiseTexture2D.new()
		_noise.width = 256
		_noise.height = 256
		_noise.seamless = true
		_noise.noise = n
	return _noise

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/fog.gdshader")
	_mat.set_shader_parameter("noise_tex", _noise_tex())
	material = _mat
	_sync()

func _sync() -> void:
	if _mat:
		_mat.set_shader_parameter("size", size)
		_mat.set_shader_parameter("density", density)
		_mat.set_shader_parameter("value", value)
		_mat.set_shader_parameter("scale", noise_scale)
		_mat.set_shader_parameter("drift", drift)
		_mat.set_shader_parameter("fade_top", fade_top)
		_mat.set_shader_parameter("fade_bottom", fade_bottom)
	queue_redraw()

func _process(_delta: float) -> void:
	if react_to_lightning and _mat and not Engine.is_editor_hint():
		_mat.set_shader_parameter("flash", City.parlak())

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
