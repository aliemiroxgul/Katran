extends Control
class_name BolumKarti
## Seçili bölümün çizgi roman kartı: karesi, adı, toplanan damlaları. Bölüm listesi ve duraklatma menüsü kullanır.
## Kareler arka planda yüklenir, menü takılmaz.

const KARE := {"level_00": "g3_ak_lab", "level_01": "g8_yola_cik", "level_02": "a2_metro", "level_03": "a3_dokum",
	"level_04": "a4_firtina", "level_05": "a5_fener", "level_06": "k06", "level_07": "k07", "level_08": "k08", "level_09": "k09", "level_10": "k10",
	"level_11": "k11", "level_12": "k12", "level_13": "k13", "level_14": "k14", "level_15": "k15",
	"level_16": "k16", "level_17": "k17", "level_18": "k18", "level_19": "k19", "level_20": "k20", "level_21": "b1_boss",
	"ek_01": "e1_tahliye", "ek_02": "e2_kapilar", "ek_03": "e3_buhar", "ek_04": "e4_kale"}
const ALT := {"level_00": "Ak ile oynanır", "level_01": "Kanalizasyon", "level_02": "Metro", "level_03": "Dökümhane",
	"level_04": "Çatılar", "level_05": "Deniz Feneri", "level_06": "Cüruf Yolu", "level_07": "Pres Hattı", "level_08": "Taşkın Tüneli", "level_09": "Karanlık Depo", "level_10": "Büyük Ocak",
	"level_11": "Hurda Mıknatısı", "level_12": "Vakum Hattı", "level_13": "Buzhane", "level_14": "Çark Kulesi", "level_15": "Mancınık Avlusu",
	"level_16": "Türbin Dairesi", "level_17": "Bıçkıhane", "level_18": "Yıldırım Santrali", "level_19": "Aynalı Salon", "level_20": "Haddehane", "level_21": "Renk Makinesi",
	"ek_01": "Kayıp Damlalar  1", "ek_02": "Kayıp Damlalar  2", "ek_03": "Kayıp Damlalar  3", "ek_04": "Kayıp Damlalar  4"}

var _t := 0.0
var _a := 0.0              # kartın görünürlüğü
var _gecis := 1.0          # yeni karenin belirmesi
var _yol := ""
var _eski := ""
var _kilitli := false
var _eski_kilitli := false
var _durum := ""
var _acik := false
var _doku := {}            # kare adı -> Texture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # büyük çizim küçülürken titremesin

static func _dosya(yol: String) -> String:
	return "res://sanat/hikaye/panel/%s.jpg" % KARE.get(yol.get_file().get_basename(), "")

## Kareleri önceden istemek için (sayfa açılırken).
func hazirla(yollar: Array) -> void:
	for y: String in yollar:
		var d := _dosya(y)
		if not _doku.has(d) and ResourceLoader.exists(d):
			_doku[d] = null
			ResourceLoader.load_threaded_request(d)

func goster(yol: String, kilitli := false) -> void:
	_acik = true
	if yol == _yol:
		return
	_eski = _yol
	_eski_kilitli = _kilitli
	_yol = yol
	_kilitli = kilitli
	_durum = Oyun.damla_durumu(yol)
	_gecis = 0.0
	hazirla([yol])

func gizle() -> void:
	_acik = false

func gorunurluk() -> float:
	return _a

func _process(delta: float) -> void:
	_t += delta
	_a = move_toward(_a, 1.0 if _acik else 0.0, delta * 5.0)
	if _a <= 0.0 and not _acik:
		_yol = ""
		visible = false
		return
	visible = true
	for d: String in _doku:
		if _doku[d] == null and ResourceLoader.load_threaded_get_status(d) == ResourceLoader.THREAD_LOAD_LOADED:
			_doku[d] = ResourceLoader.load_threaded_get(d)
	if _doku.get(_dosya(_yol)) != null:
		_gecis = move_toward(_gecis, 1.0, delta * 4.0)
	queue_redraw()

func _kare(r: Rect2, yol: String, kilitli: bool, a: float) -> void:
	var t: Texture2D = _doku.get(_dosya(yol))
	if t == null or a <= 0.0:
		return
	# kareyi bozmadan doldur: taşan kenar kırpılır; seçili kare çok yavaş yaklaşır
	var ts := t.get_size()
	var k := maxf(r.size.x / ts.x, r.size.y / ts.y) * (1.02 + 0.015 * sin(_t * 0.4))
	var kes := r.size / k
	draw_texture_rect_region(t, r, Rect2((ts - kes) * 0.5, kes), Pal.g(0.1 if kilitli else 1.0, a))

func _draw() -> void:
	if _yol == "":
		return
	var u := 1.0 - pow(1.0 - _a, 3.0)
	var w := size.x
	var r := Rect2(0, 0, w, w * 2.0 / 3.0)
	draw_set_transform(Vector2(40.0 * (1.0 - u), 0), 0.012 * u, Vector2.ONE)
	# gölge, kâğıt kenarı, kare
	draw_rect(Rect2(r.position + Vector2(10, 12), r.size).grow(7.0), Color(0, 0, 0, 0.55 * u))
	draw_rect(r.grow(7.0), Pal.g(0.8, u))
	draw_rect(r, Pal.g(0.01, u))
	if _gecis < 1.0 and _eski != "":
		_kare(r, _eski, _eski_kilitli, u)
	_kare(r, _yol, _kilitli, u * _gecis)
	if _kilitli:
		Arayuz.kilit(self, r.get_center() + Vector2(0, 4), 54.0, Pal.g(0.75, u))
	# kartın altı: ad, yer, damlalar
	var y := r.end.y + 40.0
	var ad := _yol.get_file().get_basename()
	draw_string(Pal.font(700, 1), Vector2(0, y), Oyun.bolum_adi(_yol), HORIZONTAL_ALIGNMENT_LEFT, w, 22, Pal.g(1.15, u))
	var alt: String = "Önceki bölümü bitirince açılır" if _kilitli else ALT.get(ad, "")
	draw_string(Pal.font(400), Vector2(0, y + 25), alt, HORIZONTAL_ALIGNMENT_LEFT, w, 16, Pal.g(0.75, u))
	if not _kilitli and _durum != "":
		var top := int(_durum.get_slice("/", 1))
		var gen := top * 5.5 * 3.4
		Arayuz.damlalar(self, Vector2(w - gen + 4.0, y - 6.0), _durum, _t, u)
		draw_string(Pal.font(500), Vector2(0, y + 25), "%s damla" % _durum, HORIZONTAL_ALIGNMENT_RIGHT, w, 15, Pal.g(0.75, u))
	draw_set_transform(Vector2.ZERO)
