@tool
extends Node2D
class_name IsikGozu
## Işık gözü (Bölüm 19): üstüne yeterince ışık düşünce açılır ve bağlı kapıyı açar. Kalıcıdır.

@export var kapi_path: NodePath
@export var sure := 0.6

var _dolu := 0.0
var _acik := false
var _t := 0.0

func _ready() -> void:
	z_index = 3
	add_to_group("kalici")

func acik() -> bool:
	return _acik

func kayitta_mi() -> bool:
	return _acik

func kayittan() -> void:
	_ac(true)

func _ac(sessiz := false) -> void:
	if _acik:
		return
	_acik = true
	_dolu = 1.0
	if not sessiz:
		Ses.cal("kontrol", global_position)
		Pal.add_shake(1.5)
	var k := get_node_or_null(kapi_path)
	if k and k.has_method("open"):
		k.open()

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if not Rect2(global_position, Vector2.ZERO).grow(900).intersects(Pal.view_rect(self)):
		return
	if not _acik:
		var v := false
		for l in get_tree().get_nodes_in_group("lamps"):
			if l.illuminates(global_position):
				v = true
				break
		_dolu = clampf(_dolu + delta / sure * (1.0 if v else -1.5), 0.0, 1.0)
		if _dolu >= 1.0:
			_ac()
	queue_redraw()

func _draw() -> void:
	Mak.celik(self, Rect2(-24, -24, 48, 48))
	Ciz.daire(self, Vector2.ZERO, 18.0, Pal.g(0.02))
	# diyafram: ışık doldukça açılır
	var a := 4.0 + 11.0 * _dolu
	for i in 6:
		var v := Vector2.from_angle(TAU * i / 6.0 + _dolu)
		draw_line(v * 17.0, v.rotated(0.9) * a, Pal.g(0.4), 2.0)
	Ciz.daire(self, Vector2.ZERO, a * 0.8, Pal.g(0.15 + 1.6 * _dolu))
	Ciz.yay(self, Vector2.ZERO, 18.0, -PI * 0.5, -PI * 0.5 + TAU * maxf(_dolu, 0.01), 26, Pal.g(1.5), 2.5)
	if not _acik:
		Ciz.yay(self, Vector2.ZERO, 26.0 + 4.0 * sin(_t * 3.0), 0.0, TAU, 28, Pal.g(0.7, 0.25), 1.5)
