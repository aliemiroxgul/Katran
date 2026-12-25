extends Node2D
class_name Boru
## Vakum borusu: ağzına gelen SIVI bedeni (Katran ya da parça) emer, içinden taşır, öbür uçtan bırakır.
## Makas devresi varsa yol ikiye ayrılır: devre sönükken `a`, yanıkken `b` ucu. Düğüm konumu = ağız.

@export var yol := PackedVector2Array()      # ağızdan makasa (yerel, ilki 0,0)
@export var a := PackedVector2Array()        # makastan çıkışa
@export var b := PackedVector2Array()
@export var makas := PackedStringArray()
@export var hiz := 460.0
const CEKIM := 48.0

var _ic: Array = []       # {n, yol: PackedVector2Array, d}
var _t := 0.0
var _m := 0.0             # makas dilinin yeri
var _puf: Array = []      # [nokta, yaş]

func _ready() -> void:
	z_index = 2

func b_yonu() -> bool:
	return not b.is_empty() and Devre.acik(self, makas)

func _tam(bmi: bool) -> PackedVector2Array:
	var p := yol.duplicate()
	p.append_array(b if bmi else a)
	return p

static func boyu(p: PackedVector2Array) -> float:
	var t := 0.0
	for i in p.size() - 1:
		t += p[i].distance_to(p[i + 1])
	return t

static func nokta(p: PackedVector2Array, d: float) -> Vector2:
	for i in p.size() - 1:
		var l := p[i].distance_to(p[i + 1])
		if d <= l:
			return p[i].lerp(p[i + 1], d / maxf(l, 0.01))
		d -= l
	return p[p.size() - 1]

func _physics_process(delta: float) -> void:
	_t += delta
	_m = move_toward(_m, 1.0 if b_yonu() else 0.0, delta * 6.0)
	for n: Node2D in get_tree().get_nodes_in_group("parcalar") + [get_tree().get_first_node_in_group("player")]:
		if n == null or n.in_pipe or n.is_queued_for_deletion():
			continue
		var sivi: bool = (n.form == Creature.Form.LIQUID and not n.kilitli and not n.finished) if n is Creature else not n.kati
		var d: Vector2 = n.global_position + Vector2(0, -6) - global_position
		if sivi and d.length() < CEKIM:
			n.in_pipe = true
			if n is Creature:
				n.modulate.a = 0.0
			_ic.append({"n": n, "yol": _tam(b_yonu()), "d": 0.0})
			Ses.cal("gaz", global_position, 2.0)
	var kalan: Array = []
	for i in _ic:
		if not is_instance_valid(i["n"]) or i["n"].is_queued_for_deletion():
			continue
		var n: Node2D = i["n"]
		if not n.in_pipe:   # R ile geri döndü
			continue
		i["d"] += hiz * delta
		var p: PackedVector2Array = i["yol"]
		n.global_position = global_position + nokta(p, i["d"]) + Vector2(0, 6)
		if i["d"] >= boyu(p):
			var v := (p[p.size() - 1] - p[p.size() - 2]).normalized()
			n.in_pipe = false
			n.velocity = v * 180.0
			if n is Parca:
				n.ucuyor = true
			if n is Creature:
				n.modulate.a = 1.0
				n.liquid_left = minf(n.liquid_left, 1.6)
			n.reset_physics_interpolation()
			_puf.append([p[p.size() - 1], 0.0])
			Ses.cal("inis_sivi", n.global_position, 2.0)
		else:
			kalan.append(i)
	_ic = kalan
	for q in _puf:
		q[1] += delta
	_puf = _puf.filter(func(q): return q[1] < 0.5)
	queue_redraw()

func _hat(p: PackedVector2Array, v: float) -> void:
	Ciz.egri(self, p, Pal.g(0.0, 0.9), 34.0)
	Ciz.egri(self, p, Pal.g(0.5 * v), 30.0)
	Ciz.egri(self, p, Pal.g(0.05), 23.0)
	for q in p:
		Ciz.daire(self, q, 11.5, Pal.g(0.05))
	for i in p.size() - 1:   # camda uzun yansıma
		var y := (p[i + 1] - p[i]).normalized().orthogonal() * -6.0
		draw_line(p[i] + y, p[i + 1] + y, Pal.g(0.55 * v, 0.7), 1.6)

func _akim(p: PackedVector2Array) -> void:
	var l := boyu(p)
	var d := fmod(_t * 240.0, 64.0)
	while d < l:
		var q := nokta(p, d)
		var r := nokta(p, minf(d + 13.0, l))
		draw_line(q, r, Pal.g(1.0, 0.5), 1.6)
		d += 64.0

func _agiz(q: Vector2, v: Vector2) -> void:
	var y := v.orthogonal()
	draw_line(q - y * 21.0, q + y * 21.0, Pal.g(0.95), 7.0)
	draw_line(q - y * 21.0 - v * 6.0, q + y * 21.0 - v * 6.0, Pal.g(0.3), 5.0)

func _draw() -> void:
	var on := b_yonu()
	if not b.is_empty():
		var pb := PackedVector2Array([yol[yol.size() - 1]])
		pb.append_array(b)
		var pa := PackedVector2Array([yol[yol.size() - 1]])
		pa.append_array(a)
		_hat(pa if on else pb, 0.6)
		_hat(pb if on else pa, 1.0)
		_agiz(b[b.size() - 1], (pb[pb.size() - 1] - pb[pb.size() - 2]).normalized())
		_hat(yol, 1.0)
	else:
		_hat(_tam(false), 1.0)
	_agiz(a[a.size() - 1], (_tam(false)[-1] - _tam(false)[-2]).normalized())
	_akim(_tam(on))
	var ilk := (yol[1] - yol[0]).normalized()
	_agiz(Vector2.ZERO, ilk)
	for i in 3:   # ağızda emiş halkaları
		var u := 1.0 - fmod(_t * 1.5 + i / 3.0, 1.0)
		Ciz.yay(self, -ilk * u * 30.0, 6.0 + u * 14.0, 0.0, TAU, 18, Pal.g(1.0, 0.35 * (1.0 - u)), 1.3)
	if not b.is_empty():   # makas kutusu ve dili
		var m := yol[yol.size() - 1]
		var ka := (a[0] - m).angle()
		var kb := (b[0] - m).angle()
		Ciz.daire(self, m, 24.0, Pal.g(0.1))
		Ciz.yay(self, m, 24.0, 0.0, TAU, 28, Pal.g(0.9), 2.5)
		var v := Vector2.from_angle(lerp_angle(ka, kb, _m))
		draw_line(m - v * 8.0, m + v * 15.0, Pal.g(1.7), 5.0)
		draw_colored_polygon(PackedVector2Array([m + v * 21.0, m + v * 11.0 + v.orthogonal() * 8.0, m + v * 11.0 - v.orthogonal() * 8.0]), Pal.g(1.7))
	for i in _ic:
		var p: PackedVector2Array = i["yol"]
		for k in 5:
			Ciz.daire(self, nokta(p, maxf(i["d"] - k * 9.0, 0.0)), 11.0 - k * 1.6, Pal.g(0.0))
		Ciz.daire(self, nokta(p, i["d"]) + Vector2(-3, -3), 2.5, Pal.g(1.5))
	for q in _puf:
		Ciz.yay(self, q[0], 10.0 + q[1] * 70.0, 0.0, TAU, 20, Pal.g(1.0, 0.6 - q[1] * 1.2), 1.6)
