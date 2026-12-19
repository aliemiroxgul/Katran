@tool
extends Area2D
class_name HeatLaser
## Aşırı ısı lazeri. KATI ve SIVI oyuncuyu anında yok eder; GAZ formu üzerinden süzülerek geçebilir.

@export var size := Vector2(140, 14):
	set(v):
		size = v
		_sync()

var _col: CollisionShape2D
var _t := 0.0

func _ready() -> void:
	set_meta("ses_dongu", "trafo")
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
			if b is Creature and b.form != Creature.Form.GAS:
				b.trigger_laser_kill()
	queue_redraw()

func _draw() -> void:
	var hw := size.x * 0.5
	var cy := -size.y * 0.5
	draw_rect(Rect2(-hw, -size.y, 6.0, size.y), Pal.g(0.35))
	draw_rect(Rect2(hw - 6.0, -size.y, 6.0, size.y), Pal.g(0.35))
	var pulse := 1.2 + 0.35 * sin(_t * 14.0)
	for k in 3:   # ısı halesi
		draw_line(Vector2(-hw + 6.0, cy), Vector2(hw - 6.0, cy), Pal.g(1.0, 0.06), 16.0 + k * 10.0, true)
	draw_line(Vector2(-hw + 6.0, cy), Vector2(hw - 6.0, cy), Pal.g(Pal.NEON * pulse), 4.0, true)
	draw_line(Vector2(-hw + 6.0, cy), Vector2(hw - 6.0, cy), Pal.g(1.0, 0.9), 1.4, true)
