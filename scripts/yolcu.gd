@tool
extends StaticBody2D
class_name Yolcu
## Peronda dolaşan yolcu silüeti. Işık ışınlarını keser (katman 1): arkasında gölge cebi oluşur.
## Katran'la çarpışmaz (içinden geçer); yalnız gölgesi işe yarar. Uçlarda durup saatine bakar, döner.
## Düğüm konumu = başlangıçta ayaklarının bastığı yer; sınırlar yerel x.

@export var sinir := Vector2(-200, 200)
@export var hiz := 40.0
@export var yon := 1.0
@export_enum("Paltolu", "Semsiyeli", "Cantali", "Sapkali") var tip := 0
@export var baslangic := 0.0

const BOY := 124.0

var _x := 0.0
var _t := 0.0
var _bekle := 0.0
var _adim := 0.0
var _taban := Vector2.ZERO
var _istisna := false

func _ready() -> void:
	_taban = position
	_x = baslangic
	_t = randf() * 5.0
	collision_layer = 1
	collision_mask = 0
	# insan biçimli gövde: ışığı silüet şeklinde keser (gölgesi de insan şeklinde düşer)
	var c := CollisionPolygon2D.new()
	c.polygon = PackedVector2Array([Vector2(-8, -124), Vector2(9, -124), Vector2(10, -108), Vector2(13, -101),
		Vector2(16, -36), Vector2(8, -36), Vector2(8, 0), Vector2(-8, 0), Vector2(-8, -36), Vector2(-15, -36),
		Vector2(-12, -101), Vector2(-9, -108)])
	add_child(c)
	z_index = 1
	position = _taban + Vector2(_x, 0)

func _physics_process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if not _istisna:
		var pl := get_tree().get_first_node_in_group("player") as PhysicsBody2D
		if pl:
			pl.add_collision_exception_with(self)
			_istisna = true
	var v := 0.0
	if _bekle > 0.0:
		_bekle -= delta
	else:
		v = hiz
		_x += yon * hiz * delta
		if _x > sinir.y or _x < sinir.x:
			_x = clampf(_x, sinir.x, sinir.y)
			yon = -yon
			_bekle = randf_range(1.0, 2.4)
		elif randf() < 0.08 * delta:
			_bekle = randf_range(0.6, 1.3)
	_adim += v * delta * 0.045
	position = _taban + Vector2(_x, 0)
	if Rect2(global_position - Vector2(40, BOY + 20), Vector2(80, BOY + 30)).intersects(Pal.view_rect(self)):
		queue_redraw()

## Çizilmiş kare varsa (sanat/kare/yolcu<tip>_<0..5>.png yürüyüş, yolcu<tip>_dur.png bekleme) onu kullanır.
func _doku() -> Texture2D:
	if _bekle > 0.0:
		var d := Pal.tex("kare/yolcu%d_dur" % tip)
		if d:
			return d
	var k := Pal.tex("kare/" + Pal.ak("yolcu%d" % tip, fposmod(_adim, 1.0) * 6.0))
	return k if k else Pal.tex("kare/yolcu%d" % tip)

## Konik uzuv: a'dan b'ye, kalınlık w1'den w2'ye.
func _uzuv(a: Vector2, b: Vector2, w1: float, w2: float, c: Color) -> void:
	var n := (b - a).orthogonal().normalized()
	draw_colored_polygon(PackedVector2Array([a + n * w1 * 0.5, b + n * w2 * 0.5, b - n * w2 * 0.5, a - n * w1 * 0.5]), c)
	Ciz.daire(self, b, w2 * 0.5, c)

func _draw() -> void:
	var s := signf(yon) if yon != 0.0 else 1.0
	var yuru := _bekle <= 0.0
	var faz := _adim * TAU
	var b := sin(faz) if yuru else 0.0
	var bob := absf(cos(faz)) * 2.5 if yuru else sin(_t * 1.6) * 0.6   # beklerken hafif nefes
	# ayak altı gölge
	draw_colored_polygon(PackedVector2Array([Vector2(-20, 0), Vector2(20, 0), Vector2(15, 3), Vector2(-15, 3)]), Pal.g(0.0, 0.55))
	var t := _doku()
	if t:
		var h := BOY + 10.0
		var w := h * t.get_width() / float(t.get_height())
		draw_set_transform(Vector2(0, -bob), 0.0, Vector2(s, 1.0))
		draw_texture_rect(t, Rect2(-w * 0.5, -h, w, h), false)
		draw_set_transform(Vector2.ZERO)
		return
	var koyu := Pal.g(0.27)
	var arka := Pal.g(0.19)      # uzak kol / bacak biraz daha koyu: derinlik
	var isik := Pal.g(0.85, 0.8)  # tavan lambasından üst kenar payı
	draw_set_transform(Vector2(0, -bob), 0.0, Vector2(s, 1.0))
	var kalca := Vector2(0, -46)
	# bacaklar: dizden kırılan iki parça, adımda ileri/geri
	for k in 2:
		var on := k == 0
		var a := (b if on else -b) * 0.42
		var diz := kalca + Vector2(sin(a) * 23.0, 23.0 * cos(a))
		var ka := a - (0.35 * maxf(0.0, -a) if yuru else 0.0)
		var bilek := diz + Vector2(sin(ka) * 21.0, 21.0 * cos(ka))
		bilek.y = minf(bilek.y, -2.0 + bob)
		var c := koyu if on else arka
		_uzuv(kalca + Vector2(2 if on else -2, 0), diz, 9.0, 7.0, c)
		_uzuv(diz, bilek, 7.0, 5.5, c)
		# ayakkabı: burnu öne
		draw_colored_polygon(PackedVector2Array([bilek + Vector2(-4, -3), bilek + Vector2(9, -1), bilek + Vector2(10, 3), bilek + Vector2(-5, 3)]), c)
	# arka kol (gövdenin arkasında)
	var omuz := Vector2(1, -97)
	var kola := -b * 0.45 if yuru else 0.05
	var dirsek := omuz + Vector2(sin(kola) * 17.0, 17.0 * cos(kola))
	_uzuv(omuz + Vector2(-3, 0), dirsek, 8.0, 6.5, arka)
	_uzuv(dirsek, dirsek + Vector2(sin(kola * 1.3) * 16.0, 16.0), 6.5, 5.0, arka)
	# palto: omuzdan etek ucuna, belde hafif içe, etek adımla salınır
	var etek := 38.0 if tip != 1 else 28.0
	var sal := b * 3.0
	var govde := PackedVector2Array([Vector2(-10, -101), Vector2(-3, -104), Vector2(6, -104), Vector2(13, -100),
		Vector2(14, -86), Vector2(11, -70), Vector2(15 + sal, -etek), Vector2(-14 + sal * 0.6, -etek), Vector2(-11, -70), Vector2(-13, -88)])
	draw_colored_polygon(govde, koyu)
	var kontur := govde.duplicate()
	kontur.append(govde[0])
	draw_polyline(kontur, Pal.g(0.5, 0.8), 1.0, true)
	# düğmeler ve kemer: paltoya biçim
	for k in 3:
		Ciz.daire(self, Vector2(8.5, -92 + k * 12), 1.1, Pal.g(0.35))
	draw_line(Vector2(-11, -70), Vector2(11, -70), Pal.g(0.09), 2.0)
	# yaka kalkık ve önde ince yaka çizgisi
	draw_line(Vector2(6, -103), Vector2(9, -80), Pal.g(0.13), 1.5)
	draw_line(Vector2(9, -80), Vector2(10 + sal * 0.8, -etek - 1), Pal.g(0.1), 1.0)
	# boyun ve baş: yüz öne dönük, burun ve çene çıkıntısı
	draw_rect(Rect2(-2, -110, 7, 8), koyu)
	Ciz.daire(self, Vector2(1, -116), 8.0, koyu)
	Ciz.yay(self, Vector2(1, -116), 8.0, -PI * 0.4, PI * 0.5, 8, Pal.g(0.32, 0.7), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(7, -119), Vector2(11, -114), Vector2(7, -112)]), koyu)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, -110), Vector2(6, -110), Vector2(4, -107)]), koyu)
	# saç / şapka
	if tip == 0 or tip == 3:
		# fötr: geniş kenar, ortası çökük tepe
		draw_colored_polygon(PackedVector2Array([Vector2(-13, -121), Vector2(15, -121), Vector2(13, -118), Vector2(-11, -118)]), koyu)
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -121), Vector2(-6, -131), Vector2(0, -129), Vector2(7, -132), Vector2(9, -121)]), koyu)
		draw_line(Vector2(-6, -131), Vector2(0, -129), isik, 1.2)
		draw_line(Vector2(0, -129), Vector2(7, -132), isik, 1.2)
		draw_line(Vector2(-13, -121), Vector2(15, -121), Pal.g(0.3, 0.6), 1.0)
	else:
		Ciz.yay(self, Vector2(1, -116), 8.6, PI * 1.05, PI * 1.95, 10, Pal.g(0.03), 3.0)
		Ciz.yay(self, Vector2(1, -116), 9.0, PI * 1.15, PI * 1.75, 8, isik, 1.0)
	# ön kol ve eldeki eşya
	var kolb := b * 0.45 if yuru else 0.0
	var dir2 := omuz + Vector2(sin(kolb) * 17.0, 17.0 * cos(kolb))
	var el := dir2 + Vector2(sin(kolb * 1.3) * 16.0, 16.0)
	if not yuru and tip != 1:
		# bekliyor: kolunu kaldırıp bileğindeki saate bakar
		dir2 = omuz + Vector2(10, 12)
		el = omuz + Vector2(12, -2)
		_uzuv(omuz, dir2, 8.0, 6.5, koyu)
		_uzuv(dir2, el, 6.5, 5.0, koyu)
		Ciz.daire(self, el + Vector2(-2, 3), 1.6, Pal.g(0.9, 0.9 if fmod(_t, 1.0) < 0.5 else 0.35))
	else:
		if tip == 1:
			el = omuz + Vector2(12, 30)
			dir2 = omuz + Vector2(9, 15)
		_uzuv(omuz, dir2, 8.0, 6.5, koyu)
		_uzuv(dir2, el, 6.5, 5.0, koyu)
	match tip:
		1:
			# kapalı şemsiye baston gibi: ucu yere değer, sapı elde kıvrık
			var uc := Vector2(el.x + 10.0, -2.0 + bob)
			draw_line(el, uc, Pal.g(0.04), 2.5)
			draw_colored_polygon(PackedVector2Array([el + Vector2(1, 4), el + Vector2(5, 4), uc + Vector2(1, -8), uc + Vector2(-1, -8)]), Pal.g(0.05))
			Ciz.yay(self, el + Vector2(-3, 0), 4.0, PI, TAU, 6, Pal.g(0.05), 2.0)
		2:
			# omuz çantası: kayış çapraz, çanta kalçada
			draw_line(Vector2(-8, -100), Vector2(10, -60), Pal.g(0.12), 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(4, -64), Vector2(20, -64), Vector2(21, -46), Vector2(3, -46)]), Pal.g(0.07))
			draw_line(Vector2(4, -64), Vector2(20, -64), isik, 1.0)
		3:
			# evrak çantası elde
			draw_colored_polygon(PackedVector2Array([el + Vector2(-9, 2), el + Vector2(11, 2), el + Vector2(11, 17), el + Vector2(-9, 17)]), Pal.g(0.07))
			draw_rect(Rect2(el.x - 3, el.y - 2, 6, 4), Pal.g(0.07), false, 1.2)
	# üst kenar ışığı: yalnız omuz hattında, yumuşak
	draw_line(Vector2(-10, -101), Vector2(-3, -104), isik, 1.2)
	draw_line(Vector2(6, -104), Vector2(13, -100), isik, 1.2)
	draw_set_transform(Vector2.ZERO)
