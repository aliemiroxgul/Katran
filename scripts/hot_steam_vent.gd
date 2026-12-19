@tool
extends Area2D
class_name HotSteamVent
## Sıcak buhar menfezi. Temas eden oyuncuyu anında GAZ (Form.GAS) haline geçirir.

@export var size := Vector2(88, 36):
	set(v):
		size = v
		_sync()

var _col: CollisionShape2D
var _t := 0.0
var _puffs: Array[Dictionary] = []

func _ready() -> void:
	set_meta("ses_dongu", "buhar")
	collision_layer = 0
	collision_mask = 4
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	_sync()

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = size
		_col.position = Vector2(0.0, -size.y * 0.5)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_t += delta
	if not Engine.is_editor_hint():
		for b in get_overlapping_bodies():
			if b is Creature:
				b.in_heater = true
				b.force_gas()
		if randf() < 26.0 * delta:
			_puffs.append({
				"x": randf_range(-size.x * 0.4, size.x * 0.4),
				"y": -6.0,
				"vy": randf_range(-130.0, -60.0),
				"r": randf_range(5.0, 10.0),
				"life": randf_range(0.7, 1.4)
			})
		for p in _puffs:
			p["y"] += p["vy"] * delta
			p["r"] += delta * 6.0
			p["life"] -= delta
		_puffs = _puffs.filter(func(p): return p["life"] > 0.0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-size.x * 0.5, -10.0, size.x, 10.0), Pal.g(0.16))
	draw_rect(Rect2(-size.x * 0.5, -10.0, size.x, 10.0), Pal.g(0.45), false, 1.5, true)
	draw_line(Vector2(-size.x * 0.42, -9.0), Vector2(size.x * 0.42, -9.0), Pal.g(Pal.NEON * 0.9), 2.0, true)
	for p in _puffs:
		draw_circle(Vector2(p["x"], p["y"]), p["r"], Pal.g(0.8, clampf(p["life"], 0.0, 1.0) * 0.16), true, -1.0, true)
