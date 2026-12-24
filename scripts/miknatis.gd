@tool
extends Node2D
class_name Miknatis
## Mıknatıslı vinç (Bölüm 11): raydaki dev elektromıknatıs, altındaki KATI Katran'ı (içi demir tozu dolu)
## havaya kapar ve raydan sağa taşır; uçta akım kesilir ve bırakır, boş döner. Sıvıyı ve gazı tutamaz:
## yolda erirsen düşersin. Zıplama tuşu tutuşu bırakır. `mesafe` 0 ise yerinde durur, akımı açılıp kapanır.
## Düğüm konumu = raydaki sol uç. Doku (varsa): kare/miknatis.

@export var mesafe := 420.0
@export var hiz := 130.0
@export var bekle := 1.2
## Mıknatısın alt yüzünün raya uzaklığı.
@export var asim := 70.0
## Çekim sütununun boyu (mıknatısın altından aşağı).
@export var boy := 300.0
## Yerinde duran mıknatıs: açık / kapalı süreleri.
@export var acik := 2.4
@export var kapali := 1.6
@export var faz := 0.0
const YARI := 46.0

var _t := 0.0
var _x := 0.0
var _on := true
var _guc := 0.0
var _tuttu := false
var _pl: Creature
var _toz: Array = []

func _ready() -> void:
	z_index = 1
	_t = faz
	set_meta("ses_dongu", "trafo")
	_konum()

func periyot() -> float:
	return acik + kapali if mesafe <= 0.0 else 1.5 * mesafe / hiz + 2.0 * bekle   # boş dönüş iki kat hızlı

func _konum() -> void:
	var e := fmod(_t, periyot())
	if mesafe <= 0.0:
		_x = 0.0
		_on = e < acik
		return
	var yol := mesafe / hiz
	var u := 0.0
	if e < bekle:
		u = 0.0
	elif e < bekle + yol:
		u = (e - bekle) / yol
	elif e < 2.0 * bekle + yol:
		u = 1.0
	else:
		u = 1.0 - (e - 2.0 * bekle - yol) / (yol * 0.5)
	_on = e < bekle + yol + 0.05
	_x = u * u * (3.0 - 2.0 * u) * mesafe

func _physics_process(delta: float) -> void:
	_t += delta
	var once := _on
	_konum()
	_guc = move_toward(_guc, 1.0 if _on else 0.0, delta * 5.0)
	var gor := Rect2(global_position + Vector2(-80, -20), Vector2(mesafe + 160, asim + boy + 40)).intersects(Pal.view_rect(self))
	if Engine.is_editor_hint():
		queue_redraw()
		return
	_pl = Mak.oyuncu(self, _pl)
	var tut := false
	if _on and _pl and _pl.form == Creature.Form.SOLID and _pl.asili_yasak <= 0.0 and not _pl.kilitli and not _pl.in_pipe:
		var lp := to_local(_pl.global_position)
		var dy := lp.y - asim
		if absf(lp.x - _x) < (YARI if not _tuttu else YARI * 2.0) and dy > 30.0 and dy < boy:
			_pl.asili = true
			_pl.asili_hedef = to_global(Vector2(_x, asim + 56.0))
			tut = true
			if dy > 80.0:   # yukarı çekilirken tavanı delmesin: önce hizalan
				_pl.asili_hedef.x = lerpf(_pl.global_position.x, _pl.asili_hedef.x, 0.6)
	if tut and not _tuttu:
		Ses.cal("kepenk", global_position + Vector2(_x, asim), -8.0)
	_tuttu = tut
	if gor and once != _on:
		Ses.cal("salter", global_position + Vector2(_x, asim), -10.0)
	if gor:
		if _on and randf() < 30.0 * delta:
			_toz.append([Vector2(_x + randf_range(-YARI, YARI), asim + randf_range(80, boy)), 0.0, randf_range(0.5, 0.9)])
		for k in _toz:
			k[1] += delta
			k[0] = k[0].lerp(Vector2(_x + (k[0].x - _x) * 0.7, asim + 4.0), delta * 4.0 * (0.4 + k[1]))
		_toz = _toz.filter(func(k): return k[1] < k[2])
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-60, -10, mesafe + 120, 10), Pal.g(0.09))
	draw_line(Vector2(-60, -10), Vector2(mesafe + 60, -10), Pal.g(0.4), 1.5)
	draw_line(Vector2(-60, 0), Vector2(mesafe + 60, 0), Pal.g(0.25), 1.0)
	var x := -50.0
	while x < mesafe + 60.0:
		Ciz.daire(self, Vector2(x, -5), 1.6, Pal.g(0.35))
		x += 34.0
	# çekim sütunu
	if _guc > 0.01:
		draw_colored_polygon(PackedVector2Array([Vector2(_x - YARI, asim), Vector2(_x + YARI, asim), Vector2(_x + YARI * 1.15, asim + boy), Vector2(_x - YARI * 1.15, asim + boy)]), Pal.g(1.0, 0.035 * _guc))
		for i in 5:
			var u := fposmod(1.0 - _t * 0.9 + i * 0.2, 1.0)
			var yy := asim + 14.0 + u * (boy - 20.0)
			Ciz.yay(self, Vector2(_x, yy - 40.0), 46.0 + 10.0 * u, PI * 0.28, PI * 0.72, 12, Pal.g(1.0, 0.32 * _guc * (1.0 - u)), 1.6)
	for k in _toz:
		draw_line(k[0], k[0] + Vector2(0, 5), Pal.g(0.8, 0.7 * (1.0 - k[1] / k[2])), 1.5)
	# araba, kol, mıknatıs
	Mak.celik(self, Rect2(_x - 24, -6, 48, 20))
	for s in [-1.0, 1.0]:
		Ciz.daire(self, Vector2(_x + 14.0 * s, -6), 5.0, Pal.g(0.3))
		draw_line(Vector2(_x + 9.0 * s, 14), Vector2(_x + 15.0 * s, asim - 30), Pal.g(0.3), 2.0)
	if not Pal.kare(self, "kare/miknatis", Rect2(_x - 50, asim - 36, 100, 38)):
		Mak.celik(self, Rect2(_x - 34, asim - 34, 68, 18))
		Mak.celik(self, Rect2(_x - YARI, asim - 17, YARI * 2.0, 17), 0.8)
		for i in 6:
			draw_line(Vector2(_x - 28 + i * 11.0, asim - 33), Vector2(_x - 24 + i * 11.0, asim - 18), Pal.g(0.55, 0.7), 2.0)
	draw_line(Vector2(_x - YARI + 3, asim), Vector2(_x + YARI - 3, asim), Pal.g(0.3 + 1.5 * _guc), 2.5)
	Mak.lamba(self, Vector2(_x, asim - 25), 4.0, _guc)
