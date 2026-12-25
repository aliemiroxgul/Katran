extends Node2D
class_name Goz
## Işık gözü (devre kaynağı): üstüne ışık düştüğü sürece devrededir, kararınca kapanır.

var _dolu := 0.0
var _t := 0.0

func _ready() -> void:
	z_index = 3

func devrede() -> bool:
	return _dolu > 0.99

func _physics_process(delta: float) -> void:
	_t += delta
	var v := false
	for l in get_tree().get_nodes_in_group("lamps"):
		if l.illuminates(global_position):
			v = true
			break
	for h in get_tree().get_nodes_in_group("huzmeler"):
		v = v or h.degdi(global_position)
	var once := devrede()
	_dolu = clampf(_dolu + delta * (4.0 if v else -4.0), 0.0, 1.0)
	if devrede() != once:
		Ses.cal("salter", global_position, -4.0)
	queue_redraw()

func _draw() -> void:
	Ciz.daire(self, Vector2.ZERO, 19.0, Pal.g(0.03))
	Ciz.yay(self, Vector2.ZERO, 19.0, 0.0, TAU, 28, Pal.g(0.8), 2.5)
	# göz kapağı ışıkla açılır
	var h := 2.0 + 10.0 * _dolu
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(Vector2(-13.0 + 26.0 * i / 12.0, -sin(PI * i / 12.0) * h))
	for i in 13:
		pts.append(Vector2(13.0 - 26.0 * i / 12.0, sin(PI * i / 12.0) * h))
	draw_colored_polygon(pts, Pal.g(0.5 + 1.4 * _dolu))
	Ciz.daire(self, Vector2.ZERO, 2.0 + 4.0 * _dolu, Pal.g(0.0))
	if _dolu > 0.0:
		Ciz.daire(self, Vector2.ZERO, 34.0, Pal.g(1.0, 0.14 * _dolu))
