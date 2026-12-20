@tool
extends Area2D
class_name ColdAirJet
## Soğuk hava akımı. GAZ (Form.GAS) formundaki oyuncuyu anında KATI (Form.SOLID) hale soğutur.

@export var size := Vector2(180, 32):
	set(v):
		size = v
		_sync()

var _col: CollisionShape2D
var _t := 0.0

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
			if b is Creature and b.form == Creature.Form.GAS:
				b.force_solid()
	queue_redraw()

func _draw() -> void:
	var hw := size.x * 0.5
	var cy := -size.y * 0.5
	# soğuk pus + akım çizgileri (alan yüksekse satır da çoğalır)
	draw_rect(Rect2(-hw, -size.y, size.x, size.y), Pal.g(0.8, 0.05))
	var satir := maxi(4, int(size.y / 12.0))
	for i in satir:
		var y := cy + (float(i) - (satir - 1) * 0.5) * (size.y * 0.8 / satir)
		var off := fposmod(_t * 140.0 + float(i) * 40.0, size.x) - hw
		var x1 := clampf(off, -hw, hw)
		var x2 := clampf(off + 36.0, -hw, hw)
		if x2 > x1:
			draw_line(Vector2(x1, y), Vector2(x2, y), Pal.g(0.75, 0.55), 1.5, true)
	draw_rect(Rect2(-hw, -size.y, 8.0, size.y), Pal.g(0.32))
