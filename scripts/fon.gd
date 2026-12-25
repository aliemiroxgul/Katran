extends Node2D
class_name Fon
## Bulmaca odalarının arka duvarı: her bölümün kendi mekânı. Durağan kısım bir kez çizilir; dönen ve
## parlayan kısım ayrı küçük katmandadır.

@export var size := Vector2(960, 560)
@export_enum("Saat", "Depo", "Ocak", "Tersane", "Boruhane", "Buzhane", "Mil", "Atis", "Pano", "Plak", "Trafo", "Mercek", "Fener") var tur := 0
@export var tohum := 1

const DOKU := ["doku/celik", "doku/tahta", "doku/tugla", "doku/fabrika_duvar", "doku/tugla", "doku/tugla", "doku/celik", "doku/fabrika_duvar",
	"doku/celik", "doku/tahta", "doku/tugla", "doku/tunel", "doku/fener_tas"]
const TON := [0.5, 0.85, 0.95, 0.6, 0.6, 0.85, 0.42, 0.6, 0.5, 1.0, 1.1, 0.55, 0.36]
var _t := 0.0
var _r := RandomNumberGenerator.new()
var _hareket: Node2D
var _cark: Array = []     # [merkez, yarıçap, hız, faz]
var _agiz: Array = []     # ocak ağızları

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_r.seed = tohum
	modulate = Color(2.1, 2.1, 2.1)   # kara Katran arkasından seçilsin
	match tur:
		0:
			var p := Vector2(size.x * _r.randf_range(0.2, 0.4), size.y * _r.randf_range(0.35, 0.5))
			var q := 190.0
			var yon := 1.0
			for i in 5:   # birbirine değen dişliler
				_cark.append([p, q, yon * 24.0 / q, _r.randf()])
				var q2 := _r.randf_range(80, 210)
				p += Vector2.from_angle(_r.randf_range(-0.7, 0.7)) * (q + q2) * 0.96
				q = q2
				yon = -yon
		2:
			var x := _r.randf_range(110, 200)
			while x < size.x - 100.0:
				_agiz.append(Vector2(x, size.y * _r.randf_range(0.42, 0.62)))
				x += _r.randf_range(300, 420)
	_hareket = Node2D.new()
	add_child(_hareket)
	_hareket.draw.connect(_ciz_hareket)

func _process(delta: float) -> void:
	_t += delta
	if Rect2(global_position, size).intersects(Pal.view_rect(self)):
		_hareket.queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Pal.g(0.03))
	var t := Pal.tex(DOKU[tur])
	if t:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
		draw_texture_rect(t, Rect2(Vector2.ZERO, size * 2.0), true, Pal.g(TON[tur]))
		draw_set_transform(Vector2.ZERO)
	for i in 10:   # yukarı doğru kararma
		draw_rect(Rect2(0, size.y * i / 10.0, size.x, size.y / 10.0 + 1.0), Pal.g(0.0, 0.5 * (1.0 - i / 10.0)))
	match tur:
		0: _saat()
		1: _depo()
		2: _ocak()
		3: _tersane()
		4: _boruhane()
		5: _buzhane()
		6: _mil()
		7: _atis()
		8: _pano()
		9: _plak()
		10: _trafo()
		11: _mercek()
		12: _fener()

func _kiris(a: Vector2, b: Vector2, w: float) -> void:   # kafes kiriş
	var v := (b - a).normalized()
	var n := v.orthogonal() * w * 0.5
	draw_line(a - n, b - n, Pal.g(0.3), 3.0)
	draw_line(a + n, b + n, Pal.g(0.3), 3.0)
	var k := int(a.distance_to(b) / w)
	for i in k:
		var p := a + v * w * i
		draw_line(p - n, p + v * w + n, Pal.g(0.18), 2.0)
		draw_line(p + n, p + v * w - n, Pal.g(0.18), 2.0)

func _tersane() -> void:
	# yarım kalmış gemi gövdesi, iskele ve sarkan zincirler
	var m := Vector2(size.x * _r.randf_range(0.42, 0.6), size.y * 0.86)
	var w := size.x * 0.36
	for i in 9:
		var u := (i - 4) / 4.0
		var pts := PackedVector2Array()
		for k in 13:
			var a := PI * k / 12.0
			pts.append(m + Vector2(u * w + cos(a) * 34.0, -size.y * 0.52 + sin(a) * size.y * (0.44 - 0.14 * u * u)))
		Ciz.egri(self, pts, Pal.g(0.3 - 0.1 * absf(u)), 6.0)
	for j in 4:
		var y := m.y - size.y * (0.5 - j * 0.11)
		draw_line(Vector2(m.x - w * (1.05 - j * 0.09), y), Vector2(m.x + w * (1.05 - j * 0.09), y), Pal.g(0.2), 5.0)
	_kiris(Vector2(0, size.y * 0.2), Vector2(size.x, size.y * 0.2), 34.0)
	for i in int(size.x / 260.0) + 1:
		var x := i * 260.0 + _r.randf_range(20, 180)
		var y := 0.0
		var b := size.y * _r.randf_range(0.25, 0.55)
		while y < b:
			Ciz.yay(self, Vector2(x, y), 5.0, 0.0, TAU, 10, Pal.g(0.34), 2.0)
			y += 11.0
		Ciz.yay(self, Vector2(x, y + 12.0), 13.0, -PI * 0.4, PI * 0.9, 16, Pal.g(0.4), 5.0)

func _boruhane() -> void:
	# üst üste borular ve göstergeler
	for i in int(size.x / 74.0) + 1:
		var x := i * 74.0 + _r.randf_range(-12, 12)
		var w := _r.randf_range(18, 46)
		draw_rect(Rect2(x, 0, w, size.y), Pal.g(0.10))
		draw_line(Vector2(x + w * 0.3, 0), Vector2(x + w * 0.3, size.y), Pal.g(0.27), 3.0)
		draw_line(Vector2(x + w, 0), Vector2(x + w, size.y), Pal.g(0.02), 3.0)
		var y := _r.randf_range(30, 160)
		while y < size.y:
			draw_rect(Rect2(x - 5, y, w + 10, 12), Pal.g(0.19))
			draw_line(Vector2(x - 5, y), Vector2(x + w + 5, y), Pal.g(0.36), 1.5)
			y += _r.randf_range(120, 260)
	for i in 4:
		var p := Vector2(size.x * (0.14 + 0.24 * i), size.y * _r.randf_range(0.2, 0.6))
		_cark.append([p, 30.0, 0.0, _r.randf()])
		Ciz.daire(self, p, 34.0, Pal.g(0.02))
		Ciz.yay(self, p, 34.0, 0.0, TAU, 32, Pal.g(0.42), 4.0)
		for k in 9:
			var v := Vector2.from_angle(PI * 0.75 + PI * 1.5 * k / 8.0)
			draw_line(p + v * 23.0, p + v * 29.0, Pal.g(0.4), 2.0)

func _buzhane() -> void:
	# kırağılı serpantinler ve sarkıtlar
	for i in int(size.x / 300.0) + 1:
		var x := i * 300.0 + 30.0
		var y := size.y * 0.16
		for k in 6:
			draw_line(Vector2(x, y), Vector2(x + 210, y), Pal.g(0.1), 15.0)
			draw_line(Vector2(x, y - 5), Vector2(x + 210, y - 5), Pal.g(0.2), 2.0)
			if k < 5:
				Ciz.yay(self, Vector2(x + (210 if k % 2 == 0 else 0), y + 17), 17.0, -PI * 0.5 if k % 2 == 0 else PI * 0.5, PI * 0.5 if k % 2 == 0 else PI * 1.5, 12, Pal.g(0.1), 13.0)
			y += 34.0
	var x := 0.0
	while x < size.x:
		var b := _r.randf_range(18, 120)
		var w := _r.randf_range(7, 20)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + w, 0), Vector2(x + w * 0.5, b)]), Pal.g(0.3))
		draw_line(Vector2(x + w * 0.3, 0), Vector2(x + w * 0.5, b), Pal.g(0.55), 1.4)
		x += w + _r.randf_range(0, 26)
	for i in 60:
		var p := Vector2(_r.randf() * size.x, _r.randf() * size.y)
		for k in 3:
			var v := Vector2.from_angle(k * PI / 3.0) * _r.randf_range(2, 6)
			draw_line(p - v, p + v, Pal.g(0.34), 1.0)

func _mil() -> void:
	# tamburu taşıyan dev mil: iç içe halkalar, sade
	var m := size * 0.5
	for i in 7:
		Ciz.yay(self, m, 90.0 + i * 74.0, 0.0, TAU, 96, Pal.g(0.2 - i * 0.015), 10.0 if i % 2 else 3.0)
	for i in 12:
		var v := Vector2.from_angle(TAU * i / 12.0)
		draw_line(m + v * 90.0, m + v * 560.0, Pal.g(0.1), 9.0)

func _atis() -> void:
	# kareli ölçü duvarı, hedef tahtaları, tebeşirle çizilmiş eski atışlar
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Pal.g(0.17 if int(x / 40.0) % 5 else 0.3), 1.0)
		x += 40.0
	var y := size.y
	while y > 0.0:
		draw_line(Vector2(0, y), Vector2(size.x, y), Pal.g(0.17 if int((size.y - y) / 40.0) % 5 else 0.3), 1.0)
		y -= 40.0
	for i in 4:
		var o := Vector2(size.x * _r.randf_range(0.0, 0.3), size.y * 0.85)
		var v := Vector2.from_angle(-_r.randf_range(0.6, 1.2)) * _r.randf_range(620, 860)
		for k in 34:
			var t := k * 0.03
			var p := o + v * t + Vector2(0, 520.0 * t * t)
			if k % 2 == 0 and p.y < size.y:
				draw_line(p, p + (v + Vector2(0, 1040.0 * t)) * 0.02, Pal.g(0.36, 0.6), 2.0)
	for i in 2:
		var m := Vector2(size.x * (0.45 + 0.38 * i), size.y * _r.randf_range(0.3, 0.45))
		for k in 5:
			Ciz.daire(self, m, 74.0 - k * 15.0, Pal.g(0.24 if k % 2 else 0.07))
		for k in 6:
			Ciz.daire(self, m + Vector2(_r.randf_range(-60, 60), _r.randf_range(-60, 60)), 4.0, Pal.g(0.0))

func _pano() -> void:
	# duvar boyu elektrik panoları ve kablo demetleri
	var x := 20.0
	while x < size.x:
		var w := _r.randf_range(110, 190)
		var h := _r.randf_range(0.42, 0.7) * size.y
		var y := size.y * _r.randf_range(0.12, 0.24)
		draw_rect(Rect2(x, y, w, h), Pal.g(0.07))
		draw_rect(Rect2(x, y, w, h), Pal.g(0.15), false, 2.5)
		for i in int(w / 26.0) - 1:
			for j in int(h / 40.0) - 1:
				var p := Vector2(x + 18 + i * 26, y + 18 + j * 40)
				draw_rect(Rect2(p, Vector2(14, 24)), Pal.g(0.1))
				draw_rect(Rect2(p + Vector2(4, 4 if _r.randf() < 0.6 else 13), Vector2(6, 7)), Pal.g(0.2))
		for i in 5:
			var pts := PackedVector2Array()
			var ex := x + w * (0.2 + 0.15 * i)
			for k in 9:
				pts.append(Vector2(ex + sin(k * 0.8 + i) * 7.0, y * (1.0 - k / 8.0)))
			Ciz.egri(self, pts, Pal.g(0.24), 3.0)
		x += w + _r.randf_range(24, 60)

func _plak() -> void:
	# ses yalıtım kamaları ve dev huniler
	var y := 0.0
	var j := 0
	while y < size.y:
		var x := 0.0 if j % 2 == 0 else -30.0
		while x < size.x:
			draw_colored_polygon(PackedVector2Array([Vector2(x + 3, y + 57), Vector2(x + 30, y + 6), Vector2(x + 57, y + 57)]), Pal.g(0.10))
			draw_line(Vector2(x + 30, y + 6), Vector2(x + 57, y + 57), Pal.g(0.2), 1.5)
			x += 60.0
		y += 60.0
		j += 1
	for i in 2:
		var m := Vector2(size.x * (0.27 + 0.46 * i), size.y * _r.randf_range(0.34, 0.5))
		_cark.append([m, 96.0, 0.5, _r.randf() * TAU])
		Ciz.daire(self, m, 118.0, Pal.g(0.03))

func _trafo() -> void:
	# izolatör kuleleri ve gergin hatlar
	var uc: Array[Vector2] = []
	var x := _r.randf_range(50, 110)
	while x < size.x:
		var h := size.y * _r.randf_range(0.45, 0.75)
		var y0 := size.y - h
		draw_rect(Rect2(x - 7, y0, 14, h), Pal.g(0.14))
		for k in int(h / 26.0):
			var w := 34.0 - 10.0 * float(k % 2) + 20.0 * k * 26.0 / h
			draw_rect(Rect2(x - w * 0.5, y0 + 10 + k * 26, w, 11), Pal.g(0.19))
			draw_line(Vector2(x - w * 0.5, y0 + 10 + k * 26), Vector2(x + w * 0.5, y0 + 10 + k * 26), Pal.g(0.22), 2.0)
		Ciz.daire(self, Vector2(x, y0 - 8), 17.0, Pal.g(0.16))
		uc.append(Vector2(x, y0 - 8))
		x += _r.randf_range(170, 250)
	for i in uc.size() - 1:
		var pts := PackedVector2Array()
		for k in 17:
			var u := k / 16.0
			pts.append(uc[i].lerp(uc[i + 1], u) + Vector2(0, sin(PI * u) * 34.0))
		Ciz.egri(self, pts, Pal.g(0.2), 2.0)
		_agiz.append(uc[i])
	_agiz.append(uc[-1])

func _mercek() -> void:
	# raflarda mercekler ve asılı prizmalar
	for i in int(size.x / 190.0) + 1:
		var c := Vector2(i * 190.0 + _r.randf_range(20, 120), size.y * _r.randf_range(0.2, 0.75))
		var w := _r.randf_range(12, 26)
		var h := _r.randf_range(60, 120)
		var pts := PackedVector2Array()
		for k in 25:
			var a := TAU * k / 24.0
			pts.append(c + Vector2(cos(a) * w, sin(a) * h))
		draw_colored_polygon(pts, Pal.g(0.11, 0.6))
		Ciz.egri(self, pts, Pal.g(0.19), 2.0)
		draw_line(c + Vector2(-w * 0.3, -h * 0.6), c + Vector2(-w * 0.4, h * 0.5), Pal.g(0.26, 0.5), 2.0)
		draw_line(Vector2(c.x, 0), c - Vector2(0, h), Pal.g(0.12), 2.0)
	for i in 5:
		var p := Vector2(_r.randf() * size.x, _r.randf_range(0.1, 0.5) * size.y)
		var b := _r.randf_range(24, 44)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -b), p + Vector2(b, b * 0.7), p + Vector2(-b, b * 0.7)]), Pal.g(0.09))
		Ciz.egri(self, PackedVector2Array([p + Vector2(0, -b), p + Vector2(b, b * 0.7), p + Vector2(-b, b * 0.7), p + Vector2(0, -b)]), Pal.g(0.17), 1.6)

func _fener() -> void:
	# fenerin kökü: kuyu duvarına oyulmuş, yukarı kıvrılan ince merdiven izi
	var m := size.x * 0.5
	for f in [0.0, PI]:
		var pts := PackedVector2Array()
		for k in 61:
			pts.append(Vector2(m + sin(k * 0.21 + f) * size.x * 0.36, size.y * (1.0 - k / 60.0)))
		Ciz.egri(self, pts, Pal.g(0.12), 5.0)
		for k in 61:
			draw_line(pts[k], pts[k] + Vector2(0, -26), Pal.g(0.09), 1.6)
	for s in [-1.0, 1.0]:
		draw_line(Vector2(m + s * size.x * 0.44, 0), Vector2(m + s * size.x * 0.44, size.y), Pal.g(0.26), 5.0)

func _saat() -> void:
	# dikey kirişler ve arkadaki büyük kadran
	for i in int(size.x / 320.0) + 1:
		var x := 90.0 + i * 320.0
		draw_rect(Rect2(x, 0, 22, size.y), Pal.g(0.085))
		draw_line(Vector2(x, 0), Vector2(x, size.y), Pal.g(0.2), 1.5)
	var m := Vector2(size.x * 0.72, size.y * 0.4)
	Ciz.daire(self, m, 178.0, Pal.g(0.05))
	Ciz.yay(self, m, 178.0, 0.0, TAU, 64, Pal.g(0.26), 6.0)
	Ciz.yay(self, m, 160.0, 0.0, TAU, 64, Pal.g(0.16), 1.5)
	for i in 60:
		var v := Vector2.from_angle(TAU * i / 60.0)
		draw_line(m + v * (150.0 if i % 5 else 136.0), m + v * 160.0, Pal.g(0.3 if i % 5 == 0 else 0.16), 4.0 if i % 5 == 0 else 1.5)

func _depo() -> void:
	# yüksek raflar: kasalar, variller, boş gözler
	var ad := ["kare/kasa", "kare/varil", "kare/kasa", "kare/cop", "", "kare/kalip"]
	var x := _r.randf_range(-60, 30)
	while x < size.x:
		var w := _r.randf_range(190, 260)
		var y := size.y - 24.0
		while y > 40.0:
			draw_rect(Rect2(x, y, w, 9), Pal.g(0.15))
			draw_line(Vector2(x, y), Vector2(x + w, y), Pal.g(0.32), 1.5)
			var cx := x + 14.0
			while cx < x + w - 50.0:
				var a: String = ad[_r.randi() % ad.size()]
				var b := _r.randf_range(34, 62)
				var tx := Pal.tex(a) if a != "" else null
				if tx:
					var h := b * tx.get_height() / tx.get_width()
					h = minf(h, 84.0)
					draw_texture_rect(tx, Rect2(cx, y - h, b, h), false, Pal.g(_r.randf_range(0.22, 0.42)))
				cx += b + _r.randf_range(4, 26)
			y -= 112.0
		for s in [x, x + w - 8.0]:
			draw_rect(Rect2(s, 0, 8, size.y), Pal.g(0.13))
			draw_line(Vector2(s, 0), Vector2(s, size.y), Pal.g(0.3), 1.2)
		x += w + _r.randf_range(40, 110)

func _ocak() -> void:
	# tavandan inen baca boruları ve kemerli ocak ağızları
	for p: Vector2 in _agiz:
		draw_rect(Rect2(p.x - 26, 0, 52, p.y - 60), Pal.g(0.09))
		for k in 3:
			draw_line(Vector2(p.x - 26 + k * 6, 0), Vector2(p.x - 26 + k * 6, p.y - 60), Pal.g(0.24 - k * 0.07), 2.0)
		var y := 40.0
		while y < p.y - 80.0:
			draw_rect(Rect2(p.x - 31, y, 62, 10), Pal.g(0.17))
			y += 96.0
		var pts := PackedVector2Array([p + Vector2(-92, 96)])
		for i in 17:
			pts.append(p + Vector2(cos(PI + PI * i / 16.0) * 92.0, sin(PI + PI * i / 16.0) * 78.0))
		pts.append(p + Vector2(92, 96))
		draw_colored_polygon(pts, Pal.g(0.11))
		Ciz.egri(self, pts, Pal.g(0.36), 3.0)
		for i in 9:
			var v := Vector2(cos(PI + PI * i / 8.0) * 80.0, sin(PI + PI * i / 8.0) * 66.0)
			Ciz.daire(self, p + v, 3.0, Pal.g(0.42))

func _ciz_hareket() -> void:
	var h := _hareket
	match tur:
		0:
			var t := Pal.tex("kare/disli")
			for c in _cark:
				var a: float = _t * c[2] + c[3]
				if t:
					h.draw_set_transform(c[0], a, Vector2.ONE)
					h.draw_texture_rect(t, Rect2(-Vector2.ONE * c[1], Vector2.ONE * c[1] * 2.0), false, Pal.g(0.3))
				else:
					h.draw_set_transform(Vector2.ZERO)
					Mak.disli(h, c[0], c[1], 18, a, 0.1)
			h.draw_set_transform(Vector2.ZERO)
			var m := Vector2(size.x * 0.72, size.y * 0.4)
			h.draw_line(m, m + Vector2.from_angle(_t * 0.1) * 92.0, Pal.g(0.5), 7.0)
			h.draw_line(m, m + Vector2.from_angle(floorf(_t) * TAU / 60.0) * 140.0, Pal.g(0.55), 3.0)
			Ciz.daire(h, m, 9.0, Pal.g(0.5))
		1:   # sallanan çıplak ampul gölgeleri: uzak sönük ışık
			for i in 3:
				var p := Vector2(size.x * (0.2 + 0.3 * i) + sin(_t * 0.7 + i * 2.0) * 14.0, 70.0)
				h.draw_line(Vector2(size.x * (0.2 + 0.3 * i), 0), p, Pal.g(0.2), 1.5)
				Ciz.daire(h, p, 4.0, Pal.g(0.7))
				Ciz.daire(h, p, 60.0, Pal.g(0.5, 0.05 + 0.01 * sin(_t * 5.0 + i)))
		2:
			for i in _agiz.size():
				var p: Vector2 = _agiz[i]
				var n := 0.75 + 0.2 * sin(_t * 7.0 + i) * sin(_t * 3.1) + 0.05 * sin(_t * 19.0)
				var pts := PackedVector2Array()
				for k in 13:
					pts.append(p + Vector2(cos(PI + PI * k / 12.0) * 66.0, sin(PI + PI * k / 12.0) * 52.0 + 8.0))
				pts.append(p + Vector2(66, 90))
				pts.append(p + Vector2(-66, 90))
				h.draw_colored_polygon(pts, Pal.g(0.24 * n))
				for k in 9:   # kor yığını ve üstünde soluk alev
					var x := -52.0 + k * 13.0
					var b := (30.0 + 16.0 * sin(_t * (2.2 + k % 3 * 0.7) + k * 1.7)) * n
					Ciz.daire(h, p + Vector2(x, 84.0 - b * 0.5), 13.0 + b * 0.35, Pal.g(0.5, 0.16))
					Ciz.daire(h, p + Vector2(x, 86.0), 9.0, Pal.g(0.34 + 0.12 * sin(_t * 3.0 + k * 2.0)))
				for k in 7:
					h.draw_line(p + Vector2(-60 + k * 20, -40), p + Vector2(-60 + k * 20, 90), Pal.g(0.07), 5.0)
		3:   # uzak kaynak ışığı
			var k := fmod(_t * 0.6 + tohum, 5.0)
			if k < 1.6:
				var p := Vector2(size.x * (0.3 + 0.4 * fposmod(floorf(_t * 0.12) * 0.37, 1.0)), size.y * 0.55)
				Ciz.daire(h, p, 30.0 + 12.0 * sin(_t * 47.0), Pal.g(0.9, 0.10))
				Ciz.daire(h, p, 3.0, Pal.g(1.2 + 0.4 * sin(_t * 61.0)))
		4:
			for c in _cark:
				var a: float = PI * 0.75 + PI * 1.5 * (0.5 + 0.3 * sin(_t * 0.8 + c[3] * 9.0) + 0.04 * sin(_t * 11.0 + c[3]))
				h.draw_line(c[0], c[0] + Vector2.from_angle(a) * 25.0, Pal.g(0.75), 3.0)
		5:   # yere çöken soğuk buhar
			for i in 9:
				var u := fmod(_t * 0.09 + i / 9.0, 1.0)
				Ciz.daire(h, Vector2(fmod(i * 263.0 + _t * 9.0, size.x), size.y * (0.35 + 0.6 * u)), 70.0 + 70.0 * u, Pal.g(0.6, 0.02 * sin(PI * u)))
		9:   # ağır dönen plaklar
			for c in _cark:
				for i in 7:
					Ciz.yay(h, c[0], 110.0 - i * 13.0, 0.0, TAU, 48, Pal.g(0.2 - i * 0.012), 2.0)
				var a: float = _t * c[2] + c[3]
				Ciz.daire(h, c[0], 22.0, Pal.g(0.13))
				for i in 2:
					Ciz.yay(h, c[0], 70.0, a + i * PI, a + i * PI + 0.5, 10, Pal.g(0.14), 26.0)
		10:
			if fmod(_t + tohum * 0.3, 4.3) < 0.18 and _agiz.size() > 1:
				var i := int(_t / 4.3) % (_agiz.size() - 1)
				Mak.ark(h, _agiz[i], _agiz[i + 1], 26.0, Pal.g(1.1, 0.8), 2.0)
		11:   # merceklerden süzülen soluk ışıklar
			for i in 3:
				var x := size.x * (0.2 + 0.3 * i) + sin(_t * 0.2 + i * 2.0) * 50.0
				h.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 26, 0), Vector2(x + 190, size.y), Vector2(x + 90, size.y)]), Pal.g(0.5, 0.022))
		12:   # tepeden dönerek inen fener ışığı
			var a := sin(_t * 0.35) * 0.55
			var o := Vector2(size.x * 0.5, -60.0)
			var v := Vector2(sin(a), cos(a)) * size.y * 1.5
			h.draw_colored_polygon(PackedVector2Array([o, o + v + v.orthogonal() * 0.16, o + v - v.orthogonal() * 0.16]), Pal.g(0.6, 0.04))
