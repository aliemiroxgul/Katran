extends Node2D
class_name Yanki
## Yankı plağı: E ile kayıt başlar, Katran ne yaparsa plağa kazınır. E'ye yeniden basınca (ya da süre
## dolunca) Katran plağa döner ve YANKISI aynı hareketi yapar, sonunda kaldığı yerde bekler. Yankı
## plakalara basar (ağırlık 1) ama dokunulmaz. `adet`: aynı anda kaç yankı. Düğüm konumu = plağın zemini.

@export var adet := 1
@export var azami := 12.0

var _iz: Array = []          # her biri: Array[[konum, biçim, yön]]
var _kayit: Array = []
var _yaz := false
var _ot := 0                 # oynatma karesi
var _pl: Creature
var _t := 0.0
var _yakin := false
var _ogret := false
var _don := 0.0

func _ready() -> void:
	add_to_group("bulmaca")
	add_to_group("yankilar")
	z_index = 2

func sifirla() -> void:
	_iz.clear()
	_kayit = []
	_yaz = false

func iptal() -> void:
	sifirla()

func yaziyor() -> bool:
	return _yaz

func _kare(iz: Array) -> Array:
	return iz[mini(_ot, iz.size() - 1)]

## Devre.agirlik çağırır: alandaki katı yankılar.
func agirlik_alanda(r: Rect2) -> int:
	var n := 0
	for iz in _iz:
		var k := _kare(iz)
		if k[1] == Creature.Form.SOLID and r.intersects(Rect2(k[0] + Vector2(-14, -50), Vector2(28, 50.5))):
			n += 1
	return n

func _physics_process(delta: float) -> void:
	_t += delta
	_don = maxf(0.0, _don - delta * 1.6)
	_ot += 1
	_pl = Mak.oyuncu(self, _pl)
	if _pl == null:
		return
	var d := _pl.global_position - global_position
	var y := absf(d.x) < 34.0 and absf(d.y) < 30.0
	if y and not _yakin:
		_ogret = Oyun.ogret_izin("yanki", Oyun.ogret_kaynak(self))
	_yakin = y
	if _yaz:
		_kayit.append([_pl.global_position, _pl.form, _pl.facing])
		if (_kayit.size() > 24 and Oyun.tus("interact")) or _kayit.size() * delta >= azami:
			_yaz = false
			_iz.append(_kayit)
			_kayit = []
			_ot = 0
			_don = 1.0
			_pl.global_position = global_position
			_pl.velocity = Vector2.ZERO
			_pl.reset_physics_interpolation()
			Ses.cal("yogus", global_position, 4.0)
			Pal.add_shake(1.5)
	elif y and _pl.form == Creature.Form.SOLID and _pl.is_on_floor() and Oyun.tus("interact"):
		if _iz.size() >= adet:
			_iz.pop_front()
		_yaz = true
		_ot = 0
		_kayit = []
		Ses.cal("salter", global_position, 2.0)
	queue_redraw()

func _draw() -> void:
	# plak ve iğne
	Mak.celik(self, Rect2(-34, -8, 68, 8), 1.9, false)
	var hz := 3.0 if _yaz else (1.2 if not _iz.is_empty() else 0.2)
	draw_set_transform(Vector2(0, -10), 0.0, Vector2(1.0, 0.26))
	Ciz.daire(self, Vector2.ZERO, 32.0, Pal.g(0.03))
	for i in 4:
		Ciz.yay(self, Vector2.ZERO, 31.0 - i * 7.0, 0.0, TAU, 32, Pal.g(1.0 - i * 0.18), 1.6)
	draw_line(Vector2.ZERO, Vector2.from_angle(_t * hz * 2.0) * 30.0, Pal.g(1.3), 3.0)
	draw_set_transform(Vector2.ZERO)
	for i in adet:   # kaç yankı hakkı var
		var p := Vector2((i - (adet - 1) * 0.5) * 16.0, 10.0)
		Ciz.daire(self, p, 4.0, Pal.g(1.4 if i < adet - _iz.size() else 0.25))
	if _yaz:   # kalan süre halkası Katran'ın çevresinde
		var u := 1.0 - _kayit.size() / 60.0 / azami
		var p := to_local(_pl.global_position) + Vector2(0, -25)
		Ciz.yay(self, p, 42.0, -PI * 0.5, -PI * 0.5 + TAU * u, 40, Pal.g(1.6), 2.5)
		Ciz.daire(self, p + Vector2(0, -56), 4.0 + sin(_t * 8.0), Pal.g(1.8))
		var j := 0
		while j < _kayit.size():   # bırakılan iz
			Ciz.daire(self, to_local(_kayit[j][0]) + Vector2(0, -25), 1.8, Pal.g(1.0, 0.6))
			j += 14
	if _don > 0.0:
		Ciz.yay(self, Vector2(0, -25), 90.0 * (1.0 - _don) + 10.0, 0.0, TAU, 40, Pal.g(1.4, _don), 2.0)
	for iz in _iz:
		_golge(iz)
	if _yakin and _ogret and not _yaz:
		Mak.e_ipucu(self, Vector2(0, -74), "kaydet   sonra E ile bitir")

func _golge(iz: Array) -> void:
	var k := _kare(iz)
	var p := to_local(k[0])
	var sivi: bool = k[1] != Creature.Form.SOLID
	var w := 27.0 if sivi else 13.0
	var h := 12.0 if sivi else 50.0
	var yuruyor: bool = _ot < iz.size() - 1 and iz[mini(_ot + 2, iz.size() - 1)][0].distance_to(k[0]) > 1.0
	var sal := sin(_t * 16.0) * 5.0 if yuruyor else 0.0
	var pts := PackedVector2Array()
	for i in 25:
		var a := PI + PI * i / 24.0
		pts.append(p + Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.6) * w + (k[2] * 4.0 if i > 6 and i < 18 else sal * (1.0 if i < 12 else -1.0) * 0.4), -pow(absf(sin(a)), 0.6) * h))
	draw_colored_polygon(pts, Pal.g(1.0, 0.13))
	Ciz.egri(self, pts, Pal.g(1.5, 0.85), 1.6)
	if not sivi:
		for x in [0.0, 7.0]:
			Ciz.daire(self, p + Vector2(k[2] * (2.0 + x), -38), 2.0, Pal.g(2.0))
	var y := fmod(_t * 60.0, 10.0)
	while y < h:   # tarama çizgileri
		draw_line(p + Vector2(-w * 0.8, -y), p + Vector2(w * 0.8, -y), Pal.g(1.2, 0.22), 1.0)
		y += 10.0
