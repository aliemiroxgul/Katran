@tool
extends Area2D
class_name ElectricSpark
## Yüksek voltaj kıvılcım tuzağı.
## Katı Katran yalıtkandır (zarar görmez), GAZ üstünden süzülür; SIVI temas ederse son noktaya döner.

@export var size := Vector2(76, 20):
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
			if b is Creature and b.form == Creature.Form.LIQUID:
				b.trigger_electric_shock()
	queue_redraw()

func _draw() -> void:
	var hw := size.x * 0.5
	# İki elektrot ucu
	draw_rect(Rect2(-hw, -8.0, 8.0, 8.0), Pal.g(0.28))
	draw_rect(Rect2(hw - 8.0, -8.0, 8.0, 8.0), Pal.g(0.28))
	# Çatırdayan elektrik arkı
	var pts := PackedVector2Array()
	var segs := 8
	for i in segs + 1:
		var f := float(i) / float(segs)
		var px := lerpf(-hw + 6.0, hw - 6.0, f)
		var jitter := 0.0 if (i == 0 or i == segs) else sin(_t * 36.0 + float(i) * 2.7) * (size.y * 0.45)
		var py := minf(-size.y * 0.45 + jitter, -1.0)   # ark zeminin içine girmesin
		pts.append(Vector2(px, py))
	draw_polyline(pts, Pal.g(Pal.NEON * 1.45), 1.8, true)
