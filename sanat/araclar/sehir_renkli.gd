extends SceneTree
## Siyah beyaz şehir dokusunu elle seçilmiş renklerle boyar: doku/sehir.png -> doku/sehir_renkli.png
## Çizim, gölge ve fırça izi aynı kalır; yalnız renk gelir. Çalıştır:
##   godot --headless --path . --script res://sanat/araclar/sehir_renkli.gd

# [sol, sağ, üst, duvar rengi]
const BINA := [
	[0, 137, 383, Color(0.86, 0.60, 0.34)],
	[130, 442, 288, Color(0.80, 0.34, 0.25)],
	[436, 736, 512, Color(0.93, 0.70, 0.38)],
	[726, 1027, 277, Color(0.76, 0.40, 0.30)],
	[1021, 1223, 457, Color(0.42, 0.64, 0.62)],
	[1218, 1352, 416, Color(0.88, 0.50, 0.44)],
]
# çatıdaki depo ve bacalar: [dikdörtgen, renk]
const CATI := [
	[Rect2(194, 234, 106, 56), Color(0.66, 0.33, 0.26)],
	[Rect2(322, 262, 90, 28), Color(0.66, 0.33, 0.26)],
	[Rect2(796, 200, 108, 78), Color(0.62, 0.31, 0.25)],
	[Rect2(922, 236, 86, 42), Color(0.62, 0.31, 0.25)],
	[Rect2(1020, 350, 94, 108), Color(0.40, 0.52, 0.52)],
	[Rect2(1110, 412, 92, 46), Color(0.40, 0.52, 0.52)],
	[Rect2(1228, 384, 124, 34), Color(0.70, 0.40, 0.36)],
]

# arkasında silüet olanlar: kendi sınırıyla [çokgen, renk]
var CATI_P := [
	[PackedVector2Array([Vector2(626, 342), Vector2(673, 379), Vector2(667, 384), Vector2(667, 447), Vector2(650, 458), Vector2(604, 458), Vector2(586, 447), Vector2(586, 384), Vector2(581, 379)]), Color(0.74, 0.46, 0.28)],
	[PackedVector2Array([Vector2(94, 262), Vector2(131, 294), Vector2(131, 372), Vector2(56, 372), Vector2(56, 298), Vector2(51, 294)]), Color(0.66, 0.42, 0.28)],
	[PackedVector2Array([Vector2(466, 512), Vector2(469, 474), Vector2(503, 473), Vector2(505, 441), Vector2(520, 441), Vector2(522, 472), Vector2(527, 472), Vector2(528, 446), Vector2(544, 446), Vector2(545, 472), Vector2(581, 473), Vector2(581, 512)]), Color(0.70, 0.40, 0.28)],
	[PackedVector2Array([Vector2(679, 512), Vector2(679, 477), Vector2(690, 476), Vector2(691, 464), Vector2(704, 464), Vector2(705, 476), Vector2(728, 477), Vector2(728, 512)]), Color(0.70, 0.40, 0.28)],
]
const AYAK := [Rect2(588, 456, 80, 56), Rect2(54, 370, 84, 46)]   # depo ayakları: yalnız koyu çizgiler

func _initialize() -> void:
	var im := Image.load_from_file("res://sanat/doku/sehir.png")
	im.convert(Image.FORMAT_RGBA8)
	var gen := im.get_width()
	var boy := im.get_height()
	for y in boy:
		for x in gen:
			var l := im.get_pixel(x, y).get_luminance()
			im.set_pixel(x, y, _renk(x, y, l))
	im.save_png("res://sanat/doku/sehir_renkli.png")
	quit()

func _renk(x: int, y: int, l: float) -> Color:
	if y >= 907:
		return Color(l * 1.5, l * 1.1, l * 0.95)
	for b: Array in BINA:
		if x >= b[0] and x < b[1] and y >= b[2]:
			return _duvar(l, b[3])
	for c: Array in CATI_P:
		if Geometry2D.is_point_in_polygon(Vector2(x, y), c[0]):
			var r: Color = c[1]
			return Color(minf(r.r * (0.2 + l * 3.6), 1.0), minf(r.g * (0.2 + l * 3.6), 1.0), minf(r.b * (0.2 + l * 3.6), 1.0))
	var g := _gok(x, y, l)
	for a: Rect2 in AYAK:
		if a.has_point(Vector2(x, y)):
			g = g.lerp(Color(0.30, 0.18, 0.14), smoothstep(0.16, 0.12, l))
	for c: Array in CATI:
		if (c[0] as Rect2).has_point(Vector2(x, y)):
			# çatı eşyası gökten koyudur: aydınlık kalan yer göktür
			var k := smoothstep(0.215, 0.18, l) if (c[0] as Rect2).size.y < 110.0 else smoothstep(0.235, 0.2, l)
			return g.lerp(Color(c[1].r, c[1].g, c[1].b) * (0.25 + l * 4.0), k)
	return g

func _duvar(l: float, r: Color) -> Color:
	# koyu: pencere camı ve gölge (soğuk) · orta: tuğla · açık: taş söve · en açık: yanan pencere
	var golge := Color(0.10, 0.13, 0.20) * (0.45 + l * 5.0)
	var tugla := r * (0.18 + l * 3.0)
	var tas := Color(1.0, 0.90, 0.74) * (0.2 + l * 1.75)
	var isik := Color(1.0, 0.80, 0.42) * (0.55 + l * 0.75)
	var c := golge.lerp(tugla, smoothstep(0.11, 0.185, l))
	c = c.lerp(tas, smoothstep(0.31, 0.40, l))
	c = c.lerp(isik, smoothstep(0.47, 0.58, l))
	return Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0))

func _gok(_x: int, y: int, l: float) -> Color:
	var u := clampf(y / 460.0, 0.0, 1.0)
	var ust := Color(0.36, 0.58, 0.74)
	var orta := Color(0.95, 0.72, 0.60)
	var alt := Color(1.0, 0.78, 0.46)
	var c := ust.lerp(orta, smoothstep(0.0, 0.5, u)).lerp(alt, smoothstep(0.45, 1.0, u))
	c = c * (0.62 + l * 1.75)
	# uzaktaki silüetler: puslu mor
	var sil := Color(0.60, 0.43, 0.50).lerp(Color(0.80, 0.56, 0.48), u) * (0.5 + l * 2.4)
	c = c.lerp(sil, smoothstep(0.205, 0.175, l) * smoothstep(120.0, 190.0, y))
	return Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0))
