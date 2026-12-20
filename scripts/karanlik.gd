@tool
extends Node2D
class_name Karanlik
## Zifiri karanlık bölge: alanı kapkara örter, yalnız Katran'ın çevresinde küçük bir görüş halkası
## bırakır. Bölgedeki ışıklar (kıvılcım kabloları vb.) çaktığında karanlık bir an aralanır.
## Düğüm konumu = alanın sol üst köşesi.

@export var size := Vector2(1100, 460)
@export var gorus := 70.0
@export var kenar := 75.0

var _pl: Creature
static var _delik: Texture2D

static func _delik_doku() -> Texture2D:
	if _delik == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		gr.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.35), Color(0, 0, 0, 1)])
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_delik = t
	return _delik

func _ready() -> void:
	z_index = 40

const HUCRE := 20.0

var _isiklar: Array = []   # [yerel konum, iç yarıçap, dış yarıçap, güç]

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player")
	var alan := Rect2(global_position, size)
	if not alan.intersects(Pal.view_rect(self)):
		return
	# görüş: Katran'ın çevresi; çakan kıvılcımlar kendi çevresini aydınlatır
	_isiklar.clear()
	if _pl:
		_isiklar.append([to_local(_pl.global_position + Vector2(0, -20)), gorus * 0.55, gorus + kenar, 1.0])
	for l in get_tree().get_nodes_in_group("yakicilar"):
		if l is KivilcimKablo and alan.grow(200.0).has_point(l.global_position):
			var k: float = l.parlaklik()
			if k > 0.01:
				_isiklar.append([to_local(l.global_position + l.uc()), l.yaricap * 0.5, l.yaricap * 1.7, k])
	queue_redraw()

func _karanlik(p: Vector2) -> float:
	var a := 1.0
	for L in _isiklar:
		var d: float = p.distance_to(L[0])
		var k := clampf((d - L[1]) / (L[2] - L[1]), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		a = minf(a, lerpf(1.0, k, L[3]))
	# uçlarda yumuşak giriş
	var uc := clampf(minf(p.x + 30.0, size.x + 30.0 - p.x) / 70.0, 0.0, 1.0)
	return 0.96 * a * uc

func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
		return
	var x0 := -60.0
	var nx := int(ceil((size.x + 120.0) / HUCRE))
	var ny := int(ceil(size.y / HUCRE))
	var hy := size.y / ny
	var sat: Array = []
	for j in ny + 1:
		var row := PackedFloat32Array()
		row.resize(nx + 1)
		for i in nx + 1:
			row[i] = _karanlik(Vector2(x0 + i * HUCRE, j * hy))
		sat.append(row)
	for j in ny:
		for i in nx:
			var a00: float = sat[j][i]
			var a10: float = sat[j][i + 1]
			var a01: float = sat[j + 1][i]
			var a11: float = sat[j + 1][i + 1]
			if a00 + a10 + a01 + a11 < 0.02:
				continue
			var x := x0 + i * HUCRE
			var y := j * hy
			draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + HUCRE, y), Vector2(x + HUCRE, y + hy), Vector2(x, y + hy)]),
				PackedColorArray([Color(0, 0, 0, a00), Color(0, 0, 0, a10), Color(0, 0, 0, a11), Color(0, 0, 0, a01)]))
	# karanlıkta parlayan sıçan gözleri
	var r := Rect2(Vector2.ZERO, size)
	for r2 in get_tree().get_nodes_in_group("sican"):
		var e := to_local(r2.goz())
		if r.has_point(e):
			var a := _karanlik(e)
			var kirp := 0.15 if fmod(Time.get_ticks_msec() * 0.001 + e.x * 0.01, 3.1) < 0.12 else 1.0
			Ciz.daire(self, e, 1.6 * kirp + 0.4, Pal.g(1.6, 0.9 * a))
			Ciz.daire(self, e + Vector2(-3.0 * signf(r2._yon), 0.3), 1.3 * kirp + 0.3, Pal.g(1.3, 0.7 * a))
