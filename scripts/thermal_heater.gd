@tool
extends Area2D
class_name ThermalHeater
## Termal ısıtıcı plaka. Katı oyuncuyu hızla sıvıya, sıvı oyuncuyu ise kaynatarak GAZ formuna çevirir.
## Gaz halindeyken üstünde süzülmek gaz süresini taze tutar.

@export var size := Vector2(110, 26):
	set(v):
		size = v
		_sync()

var _col: CollisionShape2D
var _t := 0.0
var _bubbles: Array[Dictionary] = []

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	_sync()

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = Vector2(size.x, size.y + 24.0)
		_col.position = Vector2(0.0, -(size.y + 24.0) * 0.5)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_t += delta
	if not Engine.is_editor_hint():
		for b in get_overlapping_bodies():
			if b is Creature:
				b.in_heater = true
		if randf() < 9.0 * delta:
			_bubbles.append({
				"x": randf_range(-size.x * 0.42, size.x * 0.42),
				"y": -6.0,
				"vy": randf_range(-45.0, -22.0),
				"r": randf_range(1.5, 3.5),
				"life": randf_range(0.5, 1.0)
			})
		for bb in _bubbles:
			bb["y"] += bb["vy"] * delta
			bb["life"] -= delta
		_bubbles = _bubbles.filter(func(bb): return bb["life"] > 0.0)
	queue_redraw()

func _draw() -> void:
	var r := Rect2(-size.x * 0.5, -size.y, size.x, size.y)
	draw_rect(r, Pal.g(0.1))
	draw_rect(r, Pal.g(0.35), false, 1.5, true)
	# Parlayan ısıtıcı rezistans çubuğu
	var pulse := 0.85 + 0.25 * sin(_t * 5.0)
	var bar := Rect2(-size.x * 0.44, -size.y + 4.0, size.x * 0.88, 6.0)
	draw_rect(bar, Pal.g(Pal.NEON * pulse))
	# Alt bobin halkaları
	var step := 18.0
	var x := -size.x * 0.38
	while x <= size.x * 0.38:
		draw_arc(Vector2(x, -6.0), 5.0, 0.0, PI, 10, Pal.g(0.45), 1.5, true)
		x += step
	# Yükselen kabarcık / buhar
	for bb in _bubbles:
		draw_circle(Vector2(bb["x"], bb["y"]), bb["r"], Pal.g(Pal.NEON, bb["life"] * 0.65), false, 1.0, true)
