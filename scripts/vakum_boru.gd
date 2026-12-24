@tool
extends Node2D
class_name VakumBoru
## Vakum borusu (Bölüm 12): pompa çalışırken ağzına gelen SIVI (ya da gaz) Katran'ı emer, boru boyunca
## taşır ve öbür uçtan püskürtür. Katı sığmaz. `yol_b` varsa bir kol (set_power) hattı ikinci yola çevirir.
## Düğüm konumu = ağız (zemin). Yol noktaları yereldir; ilk nokta ağızdır.

@export var yol := PackedVector2Array([Vector2(0, -10), Vector2(0, -200), Vector2(300, -200), Vector2(300, -60)])
@export var yol_b := PackedVector2Array()
@export var hiz := 620.0
## Çıkışta verilen hız.
@export var cikis := Vector2(0, 60)
## Çıktıktan sonra sıvı kalma süresi (sn).
@export var kalan := 1.2
## Pompa vardiyası (0: sürekli çalışır).
@export var cek_sure := 0.0
@export var dur_sure := 0.0
@export var faz := 0.0
@export var kalin := 40.0

var _t := 0.0
var _b := false            # ikinci yol seçili
var _pl: Creature
var _tasi := false
var _yol := 0.0
var _parca: Array = []
var _on: Node2D

func _ready() -> void:
	_t = faz
	set_meta("ses_dongu", "buhar")
	_on = Node2D.new()
	_on.z_index = 4            # boru oyuncunun önünde
	_on.draw.connect(_boru_ciz)
	add_child(_on)

func set_power(_a: bool) -> void:
	_b = not _b
	Ses.cal("kapi", global_position, -4.0)

func aktif_yol() -> PackedVector2Array:
	return yol_b if _b and yol_b.size() > 1 else yol

func cekiyor() -> bool:
	return cek_sure <= 0.0 or fmod(_t, cek_sure + dur_sure) < cek_sure

static func _nokta(y: PackedVector2Array, d: float) -> Vector2:
	for i in y.size() - 1:
		var l := y[i].distance_to(y[i + 1])
		if d <= l:
			return y[i].lerp(y[i + 1], d / maxf(l, 0.01))
		d -= l
	return y[y.size() - 1]

static func _boyu(y: PackedVector2Array) -> float:
	var s := 0.0
	for i in y.size() - 1:
		s += y[i].distance_to(y[i + 1])
	return s

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		_on.queue_redraw()
		return
	_pl = Mak.oyuncu(self, _pl)
	if _pl == null:
		return
	var y := aktif_yol()
	if _tasi:
		if not _pl.in_pipe:   # R ile geri döndü
			_tasi = false
			_pl.modulate.a = 1.0
		else:
			_yol += hiz * delta
			var bit := _boyu(y)
			_pl.global_position = to_global(_nokta(y, minf(_yol, bit)))
			_pl.velocity = Vector2.ZERO
			if _yol >= bit:
				_tasi = false
				_pl.in_pipe = false
				_pl.modulate.a = 1.0
				_pl.liquid_left = kalan
				_pl.vapor = 0.0
				_pl.velocity = cikis
				_pl.reset_physics_interpolation()
				Ses.cal("inis_sivi", _pl.global_position, 0.0)
				for i in 14:
					_parca.append([y[y.size() - 1], cikis * randf_range(0.4, 1.2) + Vector2(randf_range(-90, 90), randf_range(-30, 90)), 0.0, 0.6])
	elif not _pl.in_pipe and not _pl.finished and not _pl.kilitli and _pl.form != Creature.Form.SOLID and cekiyor():
		var lp := to_local(_pl.global_position) - y[0]
		if absf(lp.x) < 36.0 and lp.y > -34.0 and lp.y < 30.0:
			if _pl.form == Creature.Form.GAS:
				_pl.form = Creature.Form.LIQUID
				_pl.collision_mask = Creature.MASK_LIQUID
				_pl._apply_shape(Creature.LIQUID_SIZE)
				_pl.form_changed.emit(true)
			_tasi = true
			_yol = 0.0
			_pl.in_pipe = true
			_pl.modulate.a = 0.0
			Ses.cal("gaz", global_position, 2.0, 0.2)
	if cekiyor() and randf() < 22.0 * delta and not _tasi:
		_parca.append([y[0] + Vector2(randf_range(-80, 80), randf_range(-10, 6)), Vector2.ZERO, 0.0, 0.5])
	for p in _parca:
		p[2] += delta
		if p[1] == Vector2.ZERO:
			p[0] = p[0].lerp(y[0], delta * 6.0)
		else:
			p[1].y += 500.0 * delta
			p[0] += p[1] * delta
	_parca = _parca.filter(func(p): return p[2] < p[3])
	var r := Rect2(global_position + y[0], Vector2.ZERO)
	for v in y:
		r = r.expand(global_position + v)
	if r.grow(80).intersects(Pal.view_rect(self)):
		_on.queue_redraw()

func _hat(y: PackedVector2Array, etkin: bool) -> void:
	var a := 1.0 if etkin else 0.45
	Ciz.egri(_on, y, Pal.g(0.02), kalin + 5.0)
	Ciz.egri(_on, y, Pal.g(0.3 * a), kalin)
	var ust := PackedVector2Array()
	for v in y:
		ust.append(v + Vector2(-kalin * 0.24, -kalin * 0.24))
	Ciz.egri(_on, ust, Pal.g(0.85 * a, 0.6), 5.0)
	for i in range(1, y.size() - 1):   # dirsek kelepçeleri
		Ciz.daire(_on, y[i], kalin * 0.62, Pal.g(0.36 * a))
		Ciz.yay(_on, y[i], kalin * 0.62, 0.0, TAU, 20, Pal.g(0.8 * a), 2.0)
		Ciz.daire(_on, y[i], 4.0, Pal.g(0.4 * a))
	var bit := _boyu(y)
	var d := 60.0
	while d < bit - 30.0:   # lombarlar: içeriden akan ışıltı
		var p := _nokta(y, d)
		var v := 0.0
		if etkin and cekiyor():
			v = pow(maxf(0.0, sin(d * 0.02 - _t * 7.0)), 6.0)
		if _tasi and etkin and absf(d - _yol) < 60.0:
			Ciz.daire(_on, p, 11.0, Pal.g(0.005))
			Ciz.daire(_on, p + Vector2(3, -2), 2.0, Pal.g(1.6))
		else:
			Ciz.daire(_on, p, 9.0, Pal.g(0.05 + 0.25 * v))
		Ciz.yay(_on, p, 10.0, 0.0, TAU, 16, Pal.g(0.7 * a), 2.0)
		d += 90.0

func _agiz(p: Vector2, yon: Vector2, v: float) -> void:
	var dik := yon.orthogonal()
	var k := kalin * 0.5
	_on.draw_colored_polygon(PackedVector2Array([p + dik * (k + 14) , p + dik * k + yon * 26, p - dik * k + yon * 26, p - dik * (k + 14)]), Pal.g(0.36))
	_on.draw_line(p + dik * (k + 14), p - dik * (k + 14), Pal.g(0.4 + 1.2 * v), 3.0)

func _boru_ciz() -> void:
	if yol_b.size() > 1:
		_hat(yol if _b else yol_b, false)
	var y := aktif_yol()
	_hat(y, true)
	var c := cekiyor()
	_agiz(y[0], (y[1] - y[0]).normalized(), 1.0 if c else 0.0)
	var n := y.size()
	_agiz(y[n - 1], (y[n - 2] - y[n - 1]).normalized(), 0.2)
	Mak.lamba(_on, y[0] + (y[1] - y[0]).normalized() * 46.0, 5.0, 1.0 if c else 0.0)
	for p in _parca:
		Ciz.daire(_on, p[0], 2.6, Pal.g(0.02 if p[1] != Vector2.ZERO else 0.8, 0.8 * (1.0 - p[2] / p[3])))
