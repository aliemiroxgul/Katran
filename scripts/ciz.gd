@tool
class_name Ciz
## Hızlı şekil çizimi: daire, halka, yay, eğri.
##
## Godot'un draw_circle / draw_arc / draw_polyline çağrıları her karede, her şekil için ekran kartında yeni
## bir bellek tamponu açar; yüzlercesi bir araya gelince oyun donuyordu (900 daire ~22 ms). Buradakiler tek
## ortak dokudan dörtgen basar: tampon açılmaz, hepsi toplu çizilir (900 daire ~0.2 ms).
## Yeni çizim kodunda da draw_circle / draw_arc / draw_polyline yerine bunları kullan. draw_line ucuzdur.

const BOYLAR := [8, 16, 32, 64, 128, 256]   # dolu daire dokuları (kenar yumuşaklığı boya uysun)
const HALKA := 12                            # halka dokuları: kalınlık / yarıçap = (i + 1) * 0.06
const H := 64

static var _tx: ImageTexture
static var _yer := {}                        # boy -> dokudaki dikdörtgen

static func _doku() -> ImageTexture:
	if _tx:
		return _tx
	var im := Image.create(1024, 384, false, Image.FORMAT_RGBA8)
	im.fill(Color(1, 1, 1, 0))
	var x := 0
	for s: int in BOYLAR:
		var yr := s * 0.5 - 1.0
		for py in s:
			for px in s:
				var d := Vector2(px + 0.5 - s * 0.5, py + 0.5 - s * 0.5).length()
				im.set_pixel(x + px, py, Color(1, 1, 1, clampf(yr - d + 0.5, 0.0, 1.0)))
		_yer[s] = Rect2(x, 0, s, s)
		x += s + 4
	for i in HALKA:
		var yr := H * 0.5 - 2.0                # dış yarıçap
		var kal := yr * (i + 1) * 0.06 / (1.0 + (i + 1) * 0.03)
		for py in H:
			for px in H:
				var d := Vector2(px + 0.5 - H * 0.5, py + 0.5 - H * 0.5).length()
				var a := clampf(yr - d + 0.5, 0.0, 1.0) * clampf(d - (yr - kal) + 0.5, 0.0, 1.0)
				im.set_pixel(i * (H + 4) + px, 260 + py, Color(1, 1, 1, a))
	# şerit kesitleri: sütun i, kenar yumuşaması toplam genişliğin (i + 1) / 32'si
	for i in 16:
		var f := (i + 1) / 32.0
		for py in 32:
			var v := (py + 0.5) / 32.0
			var a := clampf(minf(v, 1.0 - v) / f, 0.0, 1.0)
			for px in 4:
				im.set_pixel(520 + i * 4 + px, 4 + py, Color(1, 1, 1, a))
	_tx = ImageTexture.create_from_image(im)
	return _tx

## Dolu daire (kenarı yumuşak).
static func daire(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	if r <= 0.0 or c.a <= 0.0:
		return
	var t := _doku()
	var s := 256
	for b: int in BOYLAR:
		if b >= r * 3.0:
			s = b
			break
	var y := r * s / (s - 2.0)
	ci.draw_texture_rect_region(t, Rect2(p.x - y, p.y - y, y * 2.0, y * 2.0), _yer[s], c)

## draw_arc karşılığı. Küçük tam halkalar tek dörtgendir.
static func yay(ci: CanvasItem, p: Vector2, r: float, a0: float, a1: float, n: int, c: Color, w := 1.0) -> void:
	if r <= 0.0 or c.a <= 0.0:
		return
	var oran := w / r
	if absf(a1 - a0) >= TAU - 0.001 and r <= 48.0 and oran <= HALKA * 0.06:
		var t := _doku()
		var i := clampi(roundi(oran / 0.06) - 1, 0, HALKA - 1)
		var y := (r + w * 0.5) * (H * 0.5) / (H * 0.5 - 2.0)
		# çok ince halka dokuda kalın görünür: alfa ile dengele
		if oran < 0.06:
			c.a *= oran / 0.06
		ci.draw_texture_rect_region(t, Rect2(p.x - y, p.y - y, y * 2.0, y * 2.0), Rect2(i * (H + 4), 260, H, H), c)
		return
	var pts := PackedVector2Array()
	pts.resize(n)
	for i in n:
		pts[i] = p + Vector2.from_angle(lerpf(a0, a1, float(i) / (n - 1))) * r
	egri(ci, pts, c, w)

## draw_polyline karşılığı: birleşim yerlerinde üst üste binmeyen yumuşak kenarlı şerit.
static func egri(ci: CanvasItem, pts: PackedVector2Array, c: Color, w := 1.0) -> void:
	var n := pts.size()
	if n < 2 or c.a <= 0.0:
		return
	if w <= 0.0:
		w = 1.0
	var t := _doku()
	var yari := w * 0.5 + 0.6
	var sut := clampi(roundi(1.2 / (yari * 2.0) * 32.0) - 1, 0, 15)
	var u := (520.0 + sut * 4 + 2.0) / 1024.0
	var v0 := 4.5 / 384.0
	var v1 := 35.5 / 384.0
	var uv := PackedVector2Array([Vector2(u, v0), Vector2(u, v0), Vector2(u, v1), Vector2(u, v1)])
	var renk := PackedColorArray([c])
	var kapali := n > 2 and pts[0].distance_squared_to(pts[n - 1]) < 0.01
	var once := Vector2.ZERO
	for i in n:
		var g := (pts[i] - pts[i - 1]) if i > 0 else ((pts[n - 1] - pts[n - 2]) if kapali else pts[1] - pts[0])
		var s := (pts[i + 1] - pts[i]) if i < n - 1 else ((pts[1] - pts[0]) if kapali else g)
		var n1 := g.normalized().orthogonal()
		var n2 := s.normalized().orthogonal()
		var m := n1 + n2
		var l := m.length_squared()
		# gönye: keskin köşede sivrilip uzamasın
		var k := m * (2.0 * yari / maxf(l, 1.0)) if l > 0.001 else n1 * yari
		if i > 0:
			ci.draw_primitive(PackedVector2Array([pts[i - 1] + once, pts[i] + k, pts[i] - k, pts[i - 1] - once]), renk, uv, t)
		once = k

## İçi boş, yumuşak kenarlı dikdörtgen: draw_rect(r, c, false, w, true) karşılığı.
static func cerceve(ci: CanvasItem, r: Rect2, c: Color, w := 1.0) -> void:
	var a := r.position
	var b := r.end
	egri(ci, PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a]), c, w)
