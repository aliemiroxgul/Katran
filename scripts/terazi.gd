extends Node2D
class_name Terazi
## Terazi: zincirle birbirine bağlı iki kefe. Ağır kefe iner, öbürü çıkar; eşitse durur.
## Düğüm konumu = sol kefenin üst yüzünün ortası (başlangıç). `aralik`: sağ kefe (x, y farkı).

@export var aralik := Vector2(400, 0)
@export var gen := 100.0
@export var gen2 := 0.0
## Sol kefenin inebileceği / çıkabileceği yol (px). Sağ kefe tersini yapar.
@export var asagi := 160.0
@export var yukari := 0.0
@export var hiz := 80.0
## Sağ taraf kefe değil, bu ağırlıkta asılı bir kapı bloğuysa (0: kefe) ve bloğun boyu.
@export var yuk2 := 0
@export var blok2 := 0.0
## Makara kirişinin yüksekliği (düğüme göre, yukarı).
@export var makara := 400.0

var k := 0.0          # sol kefenin inişi (+ aşağı)
var a := 0
var b := 0
var _v := 0.0
var _sol: AnimatableBody2D
var _sag: AnimatableBody2D
var _ses := 0.0

func _ready() -> void:
	add_to_group("bulmaca")
	if gen2 <= 0.0:
		gen2 = gen
	_sol = _kefe(gen)
	_sag = _kefe(gen2)
	if blok2 > 0.0:
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = Vector2(gen2, blok2)
		c.shape = s
		c.position = Vector2(0, -blok2 * 0.5)
		_sag.add_child(c)
	_yaz()

func _kefe(g: float) -> AnimatableBody2D:
	var n := AnimatableBody2D.new()
	n.collision_layer = 1
	n.collision_mask = 0
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(g, 16)
	c.shape = s
	c.position = Vector2(0, 8)
	n.add_child(c)
	add_child(n)
	return n

func _yaz() -> void:
	_sol.position = Vector2(0, k)
	_sag.position = aralik + Vector2(0, -k)

func sifirla() -> void:
	k = 0.0
	_v = 0.0

func _physics_process(delta: float) -> void:
	a = Devre.agirlik(self, Rect2(_sol.global_position + Vector2(-gen * 0.5 + 6.0, -150), Vector2(gen - 12.0, 146)))
	b = Devre.agirlik(self, Rect2(_sag.global_position + Vector2(-gen2 * 0.5 + 6.0, -150), Vector2(gen2 - 12.0, 146)))
	b = yuk2 if yuk2 > 0 else b
	var h := (a - b) * hiz
	_v = move_toward(_v, h, 260.0 * delta)
	var once := k
	k = clampf(k + _v * delta, -yukari, asagi)
	if k == once:
		_v = 0.0
	else:
		_ses -= absf(k - once)
		if _ses <= 0.0:
			_ses = 34.0
			Ses.cal("adim", global_position + _sol.position, -8.0, 0.3)
	_yaz()
	queue_redraw()

func _tabak(p: Vector2, g: float, n: int) -> void:
	for s in [-1.0, 1.0]:
		draw_line(p + Vector2(s * (g * 0.5 - 6), 0), Vector2(p.x, p.y - 74), Pal.g(0.5), 1.6)
	Mak.celik(self, Rect2(p.x - g * 0.5, p.y, g, 16), 2.3)
	draw_line(p + Vector2(-g * 0.5, 1), p + Vector2(g * 0.5, 1), Pal.g(1.1), 2.0)
	for i in n:   # üstündeki ağırlık sayısı
		Ciz.daire(self, p + Vector2((i - (n - 1) * 0.5) * 11.0, 25), 3.4, Pal.g(1.7))

func _draw() -> void:
	var p := Vector2(0, k)
	var q := aralik + Vector2(0, -k)
	var ust := -makara
	for m in [p, q]:
		var y: float = m.y - (74.0 if m == p or blok2 <= 0.0 else blok2)
		draw_line(Vector2(m.x, ust), Vector2(m.x, y), Pal.g(0.4), 2.0)
		var u := fposmod(k * (1.0 if m == p else -1.0), 14.0)
		var yy := ust + 20.0 + u
		while yy < y:
			Ciz.daire(self, Vector2(m.x, yy), 2.6, Pal.g(0.6))
			yy += 14.0
	draw_line(Vector2(0, ust - 6), Vector2(aralik.x, ust - 6), Pal.g(0.3), 5.0)
	draw_line(Vector2(0, ust - 14), Vector2(aralik.x, ust - 14), Pal.g(0.55), 2.0)
	Mak.disli(self, Vector2(0, ust), 22.0, 10, k * 0.045, 0.3)
	Mak.disli(self, Vector2(aralik.x, ust), 22.0, 10, k * 0.045, 0.3)
	# ibre: hangi taraf ağır
	var o := Vector2(aralik.x * 0.5, ust - 6)
	var e := clampf(_v / maxf(hiz, 1.0), -1.0, 1.0) * 0.5
	Ciz.daire(self, o, 13.0, Pal.g(0.12))
	Ciz.yay(self, o, 13.0, 0.0, TAU, 20, Pal.g(0.7), 1.5)
	draw_line(o, o + Vector2.from_angle(-PI * 0.5 - e) * 24.0, Pal.g(1.5), 2.5)
	_tabak(p, gen, a)
	if blok2 > 0.0:
		var r := Rect2(q.x - gen2 * 0.5, q.y - blok2, gen2, blok2 + 16.0)
		Mak.celik(self, r, 2.2)
		Ciz.cerceve(self, r, Pal.g(0.8), 2.0)
		for i in yuk2:
			Ciz.daire(self, r.get_center() + Vector2((i - (yuk2 - 1) * 0.5) * 22.0, 0), 7.0, Pal.g(1.6))
	else:
		_tabak(q, gen2, b)
