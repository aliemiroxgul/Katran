class_name Pal
## Tek renk paleti. Oyundaki her renk buradan gelir: sadece gri tonları.
## 1.0 üstü değerler HDR'dir ve WorldEnvironment'teki glow ile "neon" parlar.

const BG := 0.015
const BODY := 0.012        # yaratığın gövdesi: neredeyse saf siyah
const RIM := 0.85          # gövde kenar ışığı
const STONE := 0.11
const STONE_EDGE := 0.5
const BRICK := 0.07
const BRICK_LINE := 0.1
const METAL := 0.2
const METAL_HI := 0.55
const NEON := 1.6          # parlayan çizgiler, gözler, ampuller

static func g(v: float, a: float = 1.0) -> Color:
	return Color(v, v, v, a)

static var _cache := {}

## Kamera sarsıntısı (piksel). Tren, pres gibi kaynaklar yükseltir; yaratığın kamerası okur ve söndürür.
static var shake := 0.0
## Yalnız görüntü: yıldırım çarpması gibi kısa darbe. shakein aksine tavandan toz döktürmez.
static var darbe := 0.0
## Zıt kural (önsöz, Ak): ışık ısıtır/korur, karanlık dondurur. Sahne değişince kapanır (Oyun).
static var ters := false

## Ayarlar: ekran sarsıntısı açık mı (Oyun.ayarlari_uygula doldurur).
static var sarsinti_acik := true

static func add_shake(a: float) -> void:
	if sarsinti_acik:
		shake = maxf(shake, a)

## Codex'in ara kare çizdiği animasyon aileleri: [eski kare sayısı, döngü mü]. Ara kareli ailede eski k. kare
## artık 2k'dır, 2k+1 onunla bir sonraki arasındaki ara pozdur (döngü: 2n kare, döngü değil: 2n-1 kare).
## Kod eski indeksle konuşur; ak()/seri()/ara_px() yeni numaraya çevirir. Dosyalar eksikse eski düzene düşer.
const ARA := {
	"bekleme": [6, true], "yurumeb": [8, true], "surunmeb": [6, true], "gaz": [6, true],
	"inis": [4, false], "damla": [4, false], "cekme": [4, false], "irkilme": [4, false], "erime": [6, false],
	"firlat": [4, false], "firlaty": [4, false], "ziplamab": [6, false],
	"fenerci": [4, true], "fenerf": [2, false], "fenersil": [4, false], "fenerv": [3, false], "gardiyan": [4, true], "gardv": [3, false],
	"guve": [6, true], "ampul": [4, true], "ampuld": [4, false], "sican": [6, true],
	"yolcu0": [6, true], "yolcu1": [6, true], "yolcu2": [6, true], "yolcu3": [6, true],
}
static var _ara_var := {}

## Bu ailenin ara kareleri diskte mi?
static func ara_mi(aile: String) -> bool:
	if _ara_var.has(aile):
		return _ara_var[aile]
	var v := false
	if ARA.has(aile):
		var n: int = ARA[aile][0]
		v = tex("kare/%s_%d" % [aile, 2 * n - 1 if ARA[aile][1] else 2 * n - 2]) != null
	_ara_var[aile] = v
	return v

## Ailenin şu anki kare sayısı (n eski sayı).
static func sayi(aile: String, n: int) -> int:
	if not ara_mi(aile):
		return n
	return 2 * n if ARA[aile][1] else 2 * n - 1

## Eski indeks cinsinden (kesirli olabilir) kare adı: ara kare varsa yarım adım çözünürlüğü kullanır.
## Döngü ailelerinde sarar, diğerlerinde sınırda tutar.
static func ak(aile: String, k: float) -> String:
	var n: int = ARA[aile][0] if ARA.has(aile) else 1
	var dongu: bool = ARA[aile][1] if ARA.has(aile) else false
	var m := sayi(aile, n)
	var i := int(floorf(k * (2.0 if ara_mi(aile) else 1.0)))
	i = posmod(i, m) if dongu else clampi(i, 0, m - 1)
	return "%s_%d" % [aile, i]

## _play listeleri için: eski indeksli kare listesini ara karelerle doldurur. Komşu iki kare arasına ara poz,
## tekrar eden karenin arasına kendisi girer; liste iki kat uzar, çağıran fps'i kat() ile çarpar.
static func seri(kareler: Array[String]) -> Array[String]:
	if kareler.is_empty() or not ara_mi(kareler[0].get_slice("_", 0)):
		return kareler
	var out: Array[String] = []
	for j in kareler.size():
		var a := kareler[j]
		var aile := a.rsplit("_", true, 1)[0]
		var ka := int(a.rsplit("_", true, 1)[1])
		out.append("%s_%d" % [aile, 2 * ka])
		if j + 1 < kareler.size():
			var b := kareler[j + 1]
			var kb := int(b.rsplit("_", true, 1)[1])
			if b.rsplit("_", true, 1)[0] == aile and absi(ka - kb) == 1:
				out.append("%s_%d" % [aile, ka + kb])
			else:
				out.append("%s_%d" % [aile, 2 * ka])
		else:
			out.append("%s_%d" % [aile, 2 * ka])
	return out

static func kat(kareler: Array[String]) -> float:
	return 2.0 if not kareler.is_empty() and ara_mi(kareler[0].get_slice("_", 0)) else 1.0

## Kare başına nokta tablosu (fener ucu gibi) eski adlarla yazılır; ara karede iki komşunun ortası alınır.
static func ara_px(tablo: Dictionary, ad: String, yedek: Vector2) -> Vector2:
	var aile := ad.rsplit("_", true, 1)[0]
	if not ara_mi(aile):
		return tablo.get(ad, yedek)
	var i := int(ad.rsplit("_", true, 1)[1])
	var n: int = ARA[aile][0]
	if i % 2 == 0:
		return tablo.get("%s_%d" % [aile, i / 2], yedek)
	var a: Vector2 = tablo.get("%s_%d" % [aile, (i - 1) / 2], yedek)
	var b: Vector2 = tablo.get("%s_%d" % [aile, ((i + 1) / 2) % n], yedek)
	return (a + b) * 0.5

## Sanat dosyası yükler: "kare/kasa" -> res://sanat/kare/kasa.png. Yoksa null döner (çizim yedeğe düşer).
static func tex(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var full := "res://sanat/%s.png" % path
	var t: Texture2D = load(full) if ResourceLoader.exists(full) else null
	_cache[path] = t
	return t

## Çizilmiş kare varsa (sanat/<yol>.png) r dikdörtgenine çizer ve true döner; yoksa false döner,
## çağıran kendi prosedürel çizimine devam eder. r.size.x <= 0 ise genişlik dokunun oranından gelir
## (r.position.x orta nokta sayılır).
static func kare(ci: CanvasItem, yol: String, r: Rect2, renk := Color.WHITE) -> bool:
	var t := tex(yol)
	if t == null:
		return false
	if r.size.x <= 0.0:
		var w := r.size.y * t.get_width() / float(t.get_height())
		r = Rect2(r.position.x - w * 0.5, r.position.y, w, r.size.y)
	ci.draw_texture_rect(t, r, false, renk)
	return true

## Animasyonlu kare: <yol>_0 .. <yol>_<n-1>; faz 0..1 döngü. Hiç kare yoksa false.
static func kare_anim(ci: CanvasItem, yol: String, n: int, faz: float, r: Rect2, renk := Color.WHITE) -> bool:
	n = sayi(yol.get_file(), n)
	var k := int(fposmod(faz, 1.0) * n) % maxi(n, 1)
	if kare(ci, "%s_%d" % [yol, k], r, renk):
		return true
	return kare(ci, "%s_0" % yol, r, renk)

static var _view_frame := -1
static var _view := Rect2()

## Kameranın gördüğü dünya dikdörtgeni (karede bir kez hesaplanır). Ekran dışı çizimi atlamak için.
static func view_rect(n: CanvasItem) -> Rect2:
	var f := Engine.get_process_frames()
	if f == _view_frame:
		return _view
	_view_frame = f
	var vs := n.get_viewport_rect().size
	var cam := n.get_viewport().get_camera_2d()
	if cam:
		vs /= cam.zoom
		_view = Rect2(cam.get_screen_center_position() - vs * 0.5, vs)
	else:
		_view = Rect2(Vector2.ZERO, vs)
	return _view

# ------------------------------------------------------------------ yazı tipi
## Oyunun yazı tipi: SF Pro Display.
## Sırayla denenir:
##   1) res://sanat/font/SF-Pro-Display-<Kalınlık>.otf  (Apple lisansı yüzünden depoya konmaz; .gitignore'da)
##   2) bilgisayarda kurulu "SF Pro Display"
##   3) depodaki Inter (OFL lisanslı, SF Pro'ya en yakın açık yazı tipi; "Display" optik boyutuyla)
static var _fontlar := {}
const _SF_AD := {300: "Light", 400: "Regular", 500: "Medium", 600: "Semibold", 700: "Bold", 800: "Heavy"}

## Ara sahne anlatı kutusu için daktilo yazısı (noir foto-roman). Kurulu Courier New varsa o,
## yoksa oyunun yazı tipi.
static func daktilo(kalin := false) -> Font:
	var anahtar := "daktilo%d" % int(kalin)
	if _fontlar.has(anahtar):
		return _fontlar[anahtar]
	var f: Font = null
	var sis := OS.get_system_font_path("Courier New", 700 if kalin else 400)
	if sis != "":
		var ff := FontFile.new()
		if ff.load_dynamic_font(sis) == OK:
			f = ff
	if f == null:
		f = font(700 if kalin else 500)
	_fontlar[anahtar] = f
	return f

static func font(kalinlik := 500, aralik := 0) -> Font:
	var anahtar := kalinlik * 100 + aralik
	if _fontlar.has(anahtar):
		return _fontlar[anahtar]
	var w: int = clampi(snappedi(kalinlik, 100), 300, 800)
	var taban: Font = null
	var yol := "res://sanat/font/SF-Pro-Display-%s.otf" % _SF_AD[w]
	if ResourceLoader.exists(yol):
		taban = load(yol)
	if taban == null:
		var sis := OS.get_system_font_path("SF Pro Display", w)
		if sis != "":
			var ff := FontFile.new()
			if ff.load_dynamic_font(sis) == OK:
				taban = ff
	var fv := FontVariation.new()
	if taban == null:
		taban = load("res://sanat/font/Inter.ttf")
		var ts := TextServerManager.get_primary_interface()
		fv.variation_opentype = {ts.name_to_tag("wght"): w, ts.name_to_tag("opsz"): 32}
	fv.base_font = taban
	fv.spacing_glyph = aralik
	_fontlar[anahtar] = fv
	return fv
