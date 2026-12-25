extends StaticBody2D
class_name Kutle
## Bulmaca odasının duvar kütlesi: karo haritasından çarpışma ve çizim. Boşluğa bakan yüzler aydınlık,
## içeri doğru karanlığa gömülür; böylece göz yalnız oynanan alanı görür. Motif her bölümde başka malzeme.

const K := 40.0

@export var harita := PackedStringArray()
@export_enum("Beton", "Celik", "Tugla", "Tas", "Kalas", "Buz", "Petek", "Bakir") var motif := 0
@export var tohum := 1
## Tambur: harita dışı boş sayılır (kenarlar da aydınlık çizilir).
var kabuk := false

var _der := {}
var _r := RandomNumberGenerator.new()

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	z_index = 0
	for d in dortgenler(harita, "#"):
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = d.size * K
		c.shape = s
		c.position = (d.position + d.size * 0.5) * K
		add_child(c)
	for y in harita.size():
		for x in harita[y].length():
			if dolu(x, y):
				_der[Vector2i(x, y)] = _derinlik(x, y)

func dolu(x: int, y: int) -> bool:
	if y < 0 or y >= harita.size() or x < 0 or x >= harita[y].length():
		return not kabuk
	return harita[y][x] == "#"

func _derinlik(x: int, y: int) -> int:
	for d in range(1, 4):
		for i in range(-d, d + 1):
			for j in [-d, d]:
				if not dolu(x + i, y + j) or not dolu(x + j, y + i):
					return d
	return 4

static func dortgenler(h: PackedStringArray, k: String) -> Array[Rect2]:
	var son: Array[Rect2] = []
	var acik := {}
	for y in h.size() + 1:
		var ser := {}
		if y < h.size():
			var x := 0
			while x < h[y].length():
				if h[y][x] == k:
					var b := x
					while x < h[y].length() and h[y][x] == k:
						x += 1
					ser[Vector2i(b, x - b)] = true
				else:
					x += 1
		for a in acik.keys():
			if not ser.has(a):
				son.append(Rect2(a.x, acik[a], a.y, y - acik[a]))
				acik.erase(a)
		for a in ser:
			if not acik.has(a):
				acik[a] = y
	return son

func _draw() -> void:
	_r.seed = tohum
	var ton := [0.0, 0.30, 0.17, 0.085, 0.035]
	for k in _der:
		var d: int = _der[k]
		var r := Rect2(Vector2(k) * K, Vector2(K, K))
		draw_rect(r.grow(0.5), Pal.g(0.0 + ton[d] * 0.62))
		if d < 3:
			_doku(r, k, ton[d])
	# içeri doğru yumuşak kararma ve kenar çizgileri
	for k in _der:
		if _der[k] != 1:
			continue
		var x: int = k.x
		var y: int = k.y
		var p := Vector2(k) * K
		if not dolu(x, y - 1):   # basılan yüz
			draw_rect(Rect2(p, Vector2(K, 7)), Pal.g(0.3))
			draw_rect(Rect2(p, Vector2(K, 2.5)), Pal.g(0.86))
			draw_rect(Rect2(p + Vector2(0, 7), Vector2(K, 4)), Pal.g(0.0, 0.5))
		if not dolu(x, y + 1):
			draw_rect(Rect2(p + Vector2(0, K - 4), Vector2(K, 4)), Pal.g(0.22))
			draw_line(p + Vector2(0, K), p + Vector2(K, K), Pal.g(0.4), 1.5)
		if not dolu(x - 1, y):
			draw_rect(Rect2(p, Vector2(4, K)), Pal.g(0.25))
			draw_line(p, p + Vector2(0, K), Pal.g(0.5), 1.5)
		if not dolu(x + 1, y):
			draw_rect(Rect2(p + Vector2(K - 4, 0), Vector2(4, K)), Pal.g(0.25))
			draw_line(p + Vector2(K, 0), p + Vector2(K, K), Pal.g(0.5), 1.5)

func _doku(r: Rect2, k: Vector2i, t: float) -> void:
	var ac := Pal.g(t * 1.75)
	var ko := Pal.g(t * 0.2)
	var p := r.position
	match motif:
		0:   # beton: kalıp dikişleri, delikler, çatlak
			if k.x % 3 == 0:
				draw_line(p, p + Vector2(0, K), ko, 2.0)
			if k.y % 3 == 0:
				draw_line(p, p + Vector2(K, 0), ko, 2.0)
			if k.x % 3 == 1 and k.y % 3 == 1:
				Ciz.daire(self, p + Vector2(20, 20), 3.0, ko)
			if _r.randf() < 0.16:
				var a := p + Vector2(_r.randf() * K, _r.randf() * K)
				for i in 3:
					var b := a + Vector2(_r.randf_range(-12, 12), _r.randf_range(4, 14))
					draw_line(a, b, ko, 1.2)
					a = b
		1:   # çelik levha: çift karoluk plaka, perçin
			if k.x % 2 == 0:
				draw_line(p, p + Vector2(0, K), ko, 2.5)
				draw_line(p + Vector2(2, 0), p + Vector2(2, K), ac, 1.0)
			if k.y % 2 == 0:
				draw_line(p, p + Vector2(K, 0), ko, 2.5)
				draw_line(p + Vector2(0, 2), p + Vector2(K, 2), ac, 1.0)
			var q := p + Vector2(8 if k.x % 2 == 0 else 32, 8 if k.y % 2 == 0 else 32)
			Ciz.daire(self, q, 2.6, ac)
			Ciz.daire(self, q + Vector2(0.6, 0.8), 1.6, ko)
		2:   # tuğla
			for i in 3:
				var y := p.y + i * K / 3.0
				draw_line(Vector2(p.x, y), Vector2(p.x + K, y), ko, 2.0)
				var o := 10.0 if (i + k.y) % 2 == 0 else 30.0
				draw_line(Vector2(p.x + o, y), Vector2(p.x + o, y + K / 3.0), ko, 2.0)
				if _r.randf() < 0.3:
					draw_rect(Rect2(p.x + o + 2, y + 2, 16, K / 3.0 - 3), Pal.g(t * _r.randf_range(0.8, 1.5)))
		3:   # moloz taş
			var c := p + Vector2(20, 20)
			var pts := PackedVector2Array()
			for i in 7:
				pts.append(c + Vector2.from_angle(TAU * i / 7.0 + _r.randf() * 0.5) * _r.randf_range(15, 22))
			draw_colored_polygon(pts, Pal.g(t * _r.randf_range(0.75, 1.15)))
			pts.append(pts[0])
			Ciz.egri(self, pts, ko, 2.0)
		4:   # kalaslar
			for i in 2:
				var y := p.y + i * 20.0
				draw_line(Vector2(p.x, y), Vector2(p.x + K, y), ko, 2.0)
				draw_line(Vector2(p.x, y + 6 + _r.randf() * 8), Vector2(p.x + K, y + 6 + _r.randf() * 8), Pal.g(t * 0.45), 1.0)
				if (k.x + i * 2) % 4 == 0:
					draw_line(Vector2(p.x, y), Vector2(p.x, y + 20), ko, 2.0)
					Ciz.daire(self, Vector2(p.x + 5, y + 10), 1.7, ac)
		5:   # buz: çapraz yarıklar
			draw_line(p + Vector2(0, _r.randf() * K), p + Vector2(K, _r.randf() * K), Pal.g(t * 2.2, 0.6), 1.0)
			draw_line(p + Vector2(_r.randf() * K, 0), p + Vector2(_r.randf() * K, K), ko, 1.0)
			if _r.randf() < 0.4:
				Ciz.daire(self, p + Vector2(_r.randf() * K, _r.randf() * K), 2.0, Pal.g(t * 3.0, 0.6))
		6:   # petek yalıtım
			var c := p + Vector2(20, 20 if k.x % 2 == 0 else 0)
			var pts := PackedVector2Array()
			for i in 7:
				pts.append(c + Vector2.from_angle(TAU * i / 6.0) * 17.0)
			Ciz.egri(self, pts, ac, 1.4)
			Ciz.daire(self, c, 5.0, ko)
		7:   # bakır boru demeti
			for i in 3:
				var x := p.x + 7 + i * 13.0
				draw_rect(Rect2(x - 5, p.y, 10, K), Pal.g(t * 0.8))
				draw_line(Vector2(x - 2, p.y), Vector2(x - 2, p.y + K), ac, 1.5)
			if k.y % 4 == 0:
				draw_rect(Rect2(p.x, p.y + 14, K, 9), Pal.g(t * 1.3))
				draw_line(p + Vector2(0, 23), p + Vector2(K, 23), ko, 2.0)
