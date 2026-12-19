class_name Arayuz
## Arayüzün ortak çizim parçaları: fırça darbesi, yuvarlak köşeli kutu, tuş kapağı, kaydırma çubuğu, anahtar, kilit.
## Hepsi bir kez üretilen küçük dokulardan basılır (her karede yeni bellek açmaz, bkz. ciz.gd).

## Son girdi oyun kolundan mı geldi? Tuş ipuçları buna göre değişir (Oyun._input doldurur).
static var kol := false
const KOL_AD := {"A D": "Sol çubuk", "W S": "Yön tuşları", "↑ ↓": "Yön tuşları", "← →": "Sol / sağ", "Boşluk": "A", "Enter": "A",
	"E": "X", "R": "Back", "F": "B", "Esc": "B"}

static var _firca: Texture2D
static var _serit: Texture2D
static var _perde: Texture2D
static var _dolu: StyleBoxTexture
static var _bos: StyleBoxTexture

## Seçim ve vurgu rengi. Hikâye bitince renkler geri döner: yavaşça renk değiştirir.
static func vurgu(t: float, renkli: bool) -> Color:
	if not renkli:
		return Pal.g(0.9)
	var i := int(t * 0.25)
	var c := RenkDamlasi.renk(i).lerp(RenkDamlasi.renk(i + 1), smoothstep(0.0, 1.0, fmod(t * 0.25, 1.0)))
	return Color(minf(c.r * 0.62, 1.0), minf(c.g * 0.62, 1.0), minf(c.b * 0.62, 1.0))

## Kuru fırça darbesi: solu dolgun, sağ ucu tel tel dağılır.
static func firca(ci: CanvasItem, r: Rect2, c: Color) -> void:
	if _firca == null:
		var im := Image.create(384, 48, false, Image.FORMAT_RGBA8)
		var n := FastNoiseLite.new()
		n.seed = 11
		n.frequency = 1.0
		for y in 48:
			var ky := absf(y - 23.5) / 24.0
			var bas := 5.0 + 9.0 * ky * ky + 5.0 * n.get_noise_2d(y * 0.23, 3.0)
			var son := 372.0 - 60.0 * absf(n.get_noise_2d(y * 0.31, 40.0)) - 26.0 * ky
			for x in 384:
				var u := x / 384.0
				var tel := n.get_noise_2d(x * 0.012, y * 0.42) * 0.5 + 0.5          # uzun fırça kılları
				var kuru := smoothstep(0.62, 1.0, u) * 0.75 + smoothstep(0.7, 1.0, ky) * 0.45
				var a := smoothstep(kuru - 0.12, kuru + 0.12, tel + 0.12)
				a *= clampf((x - bas) / 2.5, 0.0, 1.0) * clampf((son - x) / 5.0, 0.0, 1.0) * clampf((1.0 - ky) * 9.0, 0.0, 1.0)
				im.set_pixel(x, y, Color(1, 1, 1, a))
		_firca = ImageTexture.create_from_image(im)
	ci.draw_texture_rect(_firca, r, false, c)

static func _gecisli(renkler: PackedColorArray, yerler: PackedFloat32Array) -> Texture2D:
	var g := Gradient.new()
	g.colors = renkler
	g.offsets = yerler
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 4
	return t

## Ortası dolu, iki ucu eriyen yatay şerit (uyarı bandı, görev satırı, ince çizgiler).
static func serit(ci: CanvasItem, r: Rect2, c: Color) -> void:
	if _serit == null:
		_serit = _gecisli(PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]), PackedFloat32Array([0.0, 0.32, 0.68, 1.0]))
	ci.draw_texture_rect(_serit, r, false, c)

## Soldan sağa açılan karartma: yazının arkası koyu, sahne görünür kalır.
static func perde(ci: CanvasItem, r: Rect2, c: Color) -> void:
	if _perde == null:
		_perde = _gecisli(PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)]), PackedFloat32Array([0.0, 0.5, 1.0]))
	ci.draw_texture_rect(_perde, r, false, c)

static func _sb(kalin: float) -> StyleBoxTexture:
	const B := 24
	const R := 7.0
	var im := Image.create(B, B, false, Image.FORMAT_RGBA8)
	for y in B:
		for x in B:
			var q := Vector2(absf(x + 0.5 - B * 0.5), absf(y + 0.5 - B * 0.5)) - Vector2.ONE * (B * 0.5 - 1.0 - R)
			var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - R
			var a := clampf(0.5 - d, 0.0, 1.0)
			if kalin > 0.0:
				a *= clampf(d + kalin + 0.5, 0.0, 1.0)
			im.set_pixel(x, y, Color(1, 1, 1, a))
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(im)
	s.set_texture_margin_all(9.0)
	return s

## Yuvarlak köşeli dolu kutu.
static func kutu(ci: CanvasItem, r: Rect2, c: Color) -> void:
	if _dolu == null:
		_dolu = _sb(0.0)
	_dolu.modulate_color = c
	ci.draw_style_box(_dolu, r)

## Yuvarlak köşeli ince çerçeve.
static func kenar(ci: CanvasItem, r: Rect2, c: Color) -> void:
	if _bos == null:
		_bos = _sb(1.1)
	_bos.modulate_color = c
	ci.draw_style_box(_bos, r)

## Tuş kapağı. p: sol ucu, yazı taban çizgisinde. Genişliğini döndürür.
static func tus(ci: CanvasItem, p: Vector2, ad: String, a: float, boy := 15) -> float:
	var f := Pal.font(600)
	var tw := f.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, boy - 1).x
	var h := boy + 9.0
	var w := maxf(tw + 14.0, h)
	var r := Rect2(p.x, p.y - boy * 0.36 - h * 0.5, w, h)
	kutu(ci, Rect2(r.position + Vector2(0, 2.5), r.size), Color(0, 0, 0, 0.7 * a))
	kutu(ci, r, Pal.g(0.05, 0.92 * a))
	kenar(ci, r, Pal.g(0.5, a))
	ci.draw_string(f, Vector2(r.position.x + (w - tw) * 0.5, p.y), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, boy - 1, Pal.g(1.05, a))
	return w

## Tuş ipuçları satırı: [["A D", "yürü"], ["Boşluk", "zıpla"]]. hiza: 0 sol, 0.5 orta, 1 sağ (p'ye göre).
static func ipuclari(ci: CanvasItem, p: Vector2, liste: Array, a: float, boy := 15, hiza := 0.0) -> void:
	if a <= 0.01:
		return
	var f := Pal.font(500)
	var x := p.x
	if hiza > 0.0:
		x -= _ipucu_boyu(liste, f, boy) * hiza
	for o: Array in liste:
		for k in _tuslar(o[0]):
			x += tus(ci, Vector2(x, p.y), k, a, boy) + 4.0
		x += 5.0
		ci.draw_string_outline(f, Vector2(x, p.y), o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 4, Color(0, 0, 0, 0.7 * a))
		ci.draw_string(f, Vector2(x, p.y), o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Pal.g(0.85, a))
		x += f.get_string_size(o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + 24.0

static func _tuslar(s: String) -> PackedStringArray:
	return PackedStringArray([KOL_AD.get(s, s)]) if kol else s.split(" ")

static func _ipucu_boyu(liste: Array, f: Font, boy: int) -> float:
	var w := -24.0
	for o: Array in liste:
		for k in _tuslar(o[0]):
			w += maxf(Pal.font(600).get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, boy - 1).x + 14.0, boy + 9.0) + 4.0
		w += 29.0 + f.get_string_size(o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	return w

## Kaydırma çubuğu (ses ayarları). oran 0..1.
static func cubuk(ci: CanvasItem, r: Rect2, oran: float, c: Color) -> void:
	ci.draw_rect(r, Pal.g(0.2, 0.9))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x * oran, r.size.y)), c)
	for i in 5:   # çeyrek çentikleri
		ci.draw_rect(Rect2(r.position.x + r.size.x * i * 0.25 - 0.5, r.end.y + 3.0, 1.0, 3.0), Pal.g(0.3, 0.9))
	Ciz.daire(ci, Vector2(r.position.x + r.size.x * oran, r.position.y + r.size.y * 0.5), r.size.y * 0.5 + 4.0, c)

## Açık / kapalı anahtarı. u: 0 kapalı, 1 açık (arası canlandırma).
static func anahtar(ci: CanvasItem, p: Vector2, u: float, c: Color) -> void:
	var r := Rect2(p.x, p.y - 9.0, 36.0, 18.0)
	kutu(ci, r, Pal.g(0.1).lerp(Color(c, 1.0) * Color(0.75, 0.75, 0.75, 1.0), u))
	kenar(ci, r, Pal.g(0.4 + 0.3 * u))
	Ciz.daire(ci, Vector2(r.position.x + lerpf(9.0, 27.0, u), p.y), 5.5, Pal.g(0.6).lerp(Pal.g(0.02), u))

static func kilit(ci: CanvasItem, p: Vector2, b: float, c: Color) -> void:
	Ciz.yay(ci, p + Vector2(0, -b * 0.28), b * 0.3, PI, TAU, 14, c, b * 0.13)
	ci.draw_rect(Rect2(p.x - b * 0.42, p.y - b * 0.28, b * 0.84, b * 0.66), c)
	ci.draw_rect(Rect2(p.x - b * 0.05, p.y - b * 0.08, b * 0.1, b * 0.24), Pal.g(0.02, c.a))

## Damla yuvaları: toplananlar renkli, kalanlar boş halka. "3/7" metnini alır, genişliği döndürür.
static func damlalar(ci: CanvasItem, p: Vector2, durum: String, t: float, a: float, r := 5.5) -> float:
	if durum == "":
		return 0.0
	var n := int(durum.get_slice("/", 0))
	var top := int(durum.get_slice("/", 1))
	var ara := r * 3.4
	for i in top:
		var c := p + Vector2(r + i * ara, 0)
		if i < n:
			RenkDamlasi.ciz_damla(ci, c, r, t, a, i, false)
		else:
			Ciz.yay(ci, c + Vector2(0, r * 0.25), r * 0.75, 0.0, TAU, 12, Pal.g(0.4, a), 1.2)
	return top * ara
