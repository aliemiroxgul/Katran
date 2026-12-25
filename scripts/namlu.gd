extends Node2D
class_name Namlu
## Mancınık: beşiğine giren KATI yükü (Katran, parça, kütük) kurar ve atar. Açısı sürücü kumandasıyla (kol)
## ayarlanır; atış yolu duvarda noktalarla görünür. Parçanın üstünde Katran duruyorsa bekler.
## Düğüm konumu = zemin, beşiğin ortası.

@export var kol: NodePath
@export var aci := 60.0            # derece: 0 sağ, 90 yukarı, 180 sol
@export var en_az := 25.0
@export var en_cok := 85.0
@export var guc := 900.0
const G := 1500.0
const KUR := 0.9
const HIZ := 36.0

var _a := 0.0
var _k := 0.0          # kurulma 0..1
var _vur := 0.0
var _t := 0.0
var _pl: Creature
var _yol := PackedVector2Array()
var _yol_a := -1.0

func _ready() -> void:
	add_to_group("bulmaca")
	z_index = 0
	_a = aci

func sifirla() -> void:
	_a = aci
	_k = 0.0

func hiz() -> Vector2:
	var r := deg_to_rad(_a)
	return Vector2(cos(r), -sin(r)) * guc

func _yuk() -> Node2D:
	var y: Node2D = null
	for n: Node2D in get_tree().get_nodes_in_group("parcalar") + get_tree().get_nodes_in_group("sandiklar"):
		var d := n.global_position - global_position
		if absf(d.x) < 24.0 and absf(d.y) < 10.0 and n.is_on_floor() and not n.is_queued_for_deletion() and (n is Sandik or n.kati):
			y = n
	if _pl and _pl.form == Creature.Form.SOLID and not _pl.nisanda and not _pl.kilitli:
		var d := _pl.global_position - global_position
		if y == null and absf(d.x) < 16.0 and absf(d.y) < 10.0 and _pl.is_on_floor():
			return _pl
		if y and absf(d.x) < 40.0 and d.y > -110.0 and d.y < 10.0:
			return null   # Katran yükün üstünde ya da dibinde: bekle
	return y

func _physics_process(delta: float) -> void:
	_t += delta
	_pl = Mak.oyuncu(self, _pl)
	_vur = maxf(0.0, _vur - delta * 2.4)
	var s := get_node_or_null(kol) as Surucu
	var suren := s != null and s.basta
	if suren and s.eksen != 0.0:
		_a = clampf(_a - s.eksen * HIZ * delta, en_az, en_cok)
		if fmod(_t, 0.18) < delta:
			Ses.cal("adim", global_position, -8.0, 0.2)
	var y := _yuk()
	if y and not suren:
		if _k <= 0.0:
			Ses.cal("kol", global_position, -2.0)
		_k += delta / KUR
		if _k >= 1.0:
			_k = 0.0
			_vur = 1.0
			y.global_position = Vector2(global_position.x, y.global_position.y - 6.0)
			y.firlat(hiz())
			Ses.cal("pres", global_position, 1.0)
			Pal.add_shake(3.0)
	else:
		_k = maxf(0.0, _k - delta * 3.0)
	if absf(_a - _yol_a) > 0.2 or int(_t * 4.0) != int((_t - delta) * 4.0):
		_hesapla()
	queue_redraw()

func _hesapla() -> void:
	_yol_a = _a
	_yol.clear()
	var p := global_position + Vector2(0, -8)   # yükün tabanı
	var v := hiz()
	var h := 1.0 / 60.0
	for i in 150:
		v.y = minf(v.y + G * h, 1000.0)
		var q := PhysicsRayQueryParameters2D.create(p, p + v * h, 1)
		if i > 6 and not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			break
		p += v * h
		if i % 4 == 2:
			_yol.append(p - global_position)

func _draw() -> void:
	var s := get_node_or_null(kol) as Surucu
	var par := 1.8 if s and s.basta else 1.2
	for i in _yol.size():
		Ciz.daire(self, _yol[i], 3.0 if i % 3 == 0 else 2.0, Pal.g(par, 0.85 - 0.45 * i / maxf(_yol.size(), 1.0)))
	if _yol.size() > 2:   # düşeceği yer
		var u := _yol[_yol.size() - 1]
		Ciz.yay(self, u, 12.0, 0.0, TAU, 20, Pal.g(par), 1.6)
		draw_line(u - Vector2(18, 0), u + Vector2(18, 0), Pal.g(par, 0.7), 1.2)
	var r := deg_to_rad(_a)
	var v := Vector2(cos(r), -sin(r))
	var n := v.orthogonal()
	var geri := _k * 12.0 - _vur * 16.0
	var o := Vector2(0, -29) - v * geri
	draw_colored_polygon(PackedVector2Array([Vector2(-34, 0), Vector2(-20, -16), Vector2(20, -16), Vector2(34, 0)]), Pal.g(0.28))
	Ciz.egri(self, PackedVector2Array([Vector2(-34, 0), Vector2(-20, -16), Vector2(20, -16), Vector2(34, 0)]), Pal.g(0.9), 1.8)
	# beşik: iki kol, arkada yay
	for y in [-1.0, 1.0]:
		var b: Vector2 = o + n * 25.0 * y
		draw_line(b - v * 19.0, b + v * 40.0, Pal.g(0.0), 11.0)
		draw_line(b - v * 19.0, b + v * 40.0, Pal.g(0.55 + _vur * 0.6), 8.0)
		draw_line(b - v * 19.0 + n * 3.0, b + v * 40.0 + n * 3.0, Pal.g(1.2), 1.6)
	draw_line(o - v * 19.0 - n * 29.0, o - v * 19.0 + n * 29.0, Pal.g(0.95), 7.0)
	var z := PackedVector2Array()
	for i in 9:
		z.append(Vector2(0, -29) - v * (21.0 + geri * 0.4 + i * (2.6 - _k * 1.2)) + n * (9.0 if i % 2 else -9.0))
	Ciz.egri(self, z, Pal.g(0.8 + _k), 2.0)
	Ciz.daire(self, Vector2(0, -10), 7.0, Pal.g(0.15))
	Ciz.yay(self, Vector2(0, -10), 7.0, -PI * 0.5, -PI * 0.5 + TAU * maxf(_k, 0.001), 20, Pal.g(1.7), 3.0)
