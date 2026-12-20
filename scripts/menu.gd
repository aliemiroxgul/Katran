extends Control
## Ana menü: neon gibi tutuşup eriyen başlık, sayfalar (ana / bölümler / kayıp damlalar / ayarlar / yeni oyun onayı).
## Bölüm sayfalarında sağda seçili bölümün çizgi roman kartı açılır (bolum_karti.gd).
## Oyun bir kez bitirildiyse başlığın altında renkli bir damla süzülür.

var _t := 0.0
var _liste: MenuListe
var _sayfa := "ana"
var _harf_ac: Array[float] = []    # her harfin tutuşma zamanı
var _harf_kiv: Array[float] = []
var _menu_a := 0.0
var _cam: Camera2D
var _katran: Node
var _kart: BolumKarti
var _ust := 0.0       # 0 ana sayfa, 1 alt sayfa
var _bitti := false

const BASLIK := "K A T R A N"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kart = BolumKarti.new()
	add_child(_kart)
	_liste = MenuListe.new()
	add_child(_liste)
	_bitti = Oyun.bitti()
	_liste.renkli = _bitti
	_liste.secildi.connect(_sec)
	_liste.ayarlandi.connect(_ayar)
	_liste.geri.connect(_geri)
	_liste.aktif = false
	for i in BASLIK.length():
		_harf_ac.append(0.5 + i * 0.09 + randf_range(0.0, 0.25))
		_harf_kiv.append(0.0)
	_ana()
	_cam = get_tree().current_scene.get_node_or_null("Kamera")
	_katran = get_tree().current_scene.get_node_or_null("Dunya/Katran")
	if _katran:
		_katran.set("finished", true)   # menüde kontrol yok, sadece bekler
	if _bitti:
		_renklendir(get_tree().current_scene)

## Hikâye bitti, renkler geri döndü: şehir sabaha renkli uyanır. Yağmur diner, şimşek çakmaz.
func _renklendir(s: Node) -> void:
	for ad in ["RainFar", "Yagmur"]:
		var y := s.get_node_or_null(ad)
		if y:
			y.queue_free()
	var uzak := s.get_node_or_null("FarCity") as City
	if uzak:
		uzak.lightning = false
	City.flash = 0.0
	City.warn = 0.0
	var sehir := s.get_node_or_null("NearCity") as City
	if sehir:
		sehir.doku = "doku/sehir_renkli"
		sehir.queue_redraw()
	for o: Array in [["Haze", Color(1.0, 0.72, 0.5, 0.4)], ["SokakSisi", Color(1.0, 0.8, 0.62, 0.5)], ["Buhar", Color(1.0, 0.9, 0.78)],
			["Otel", Color(1.0, 0.62, 0.3)], ["Dunya/Sokak", Color(1.0, 0.82, 0.62)], ["Dunya/SokakAlti", Color(0.8, 0.55, 0.42)],
			["Dunya/Lamba", Color(1.0, 0.76, 0.42)]]:
		var n := s.get_node_or_null(o[0]) as CanvasItem
		if n:
			n.modulate = o[1]

func _ana(ilk := "") -> void:
	_sayfa = "ana"
	var l: Array = []
	var son := Oyun.son_yol()
	if son != "":
		l.append({"yazi": "DEVAM ET", "id": "devam", "ek": Oyun.bolum_adi(son)})
	l.append({"yazi": "YENİ OYUN", "id": "yeni"})
	l.append({"yazi": "BÖLÜMLER", "id": "bolum"})
	if not Oyun.ekler().is_empty():
		l.append({"yazi": "KAYIP DAMLALAR", "id": "ek"})
	l.append({"yazi": "AYARLAR", "id": "ayar"})
	l.append({"yazi": "JENERİK", "id": "jenerik"})
	l.append({"yazi": "ÇIKIŞ", "id": "cik"})
	var sec := 0
	for i in l.size():
		if l[i]["id"] == ilk:
			sec = i
	_liste.kur(l, sec)

func _bolumler_sayfa() -> void:
	_sayfa = "bolum"
	var l: Array = []
	var bl := Oyun.bolumler()
	for i in bl.size():
		# önsöz hikâyeden bağımsız bir başlangıç: hep açık
		l.append({"yazi": Oyun.bolum_adi(bl[i]), "kilitli": i > maxi(Oyun.en_son(), 1), "yol": bl[i], "ek": Oyun.damla_durumu(bl[i])})
	l.append({"yazi": "GERİ", "id": "geri"})
	_kart.hazirla(Array(bl))
	_liste.kur(l, clampi(Oyun.son_oynanan(), 0, l.size() - 1))

func _ekler_sayfa() -> void:
	_sayfa = "ek"
	var l: Array = []
	for y in Oyun.ekler():
		l.append({"yazi": Oyun.bolum_adi(y), "yol": y, "ek": Oyun.damla_durumu(y)})
	l.append({"yazi": "GERİ", "id": "geri"})
	_kart.hazirla(Array(Oyun.ekler()))
	_liste.kur(l)

func _sec(i: int) -> void:
	var o: Dictionary = _liste.ogeler[i]
	match _sayfa:
		"ana":
			match o.get("id"):
				"devam":
					_liste.aktif = false
					Oyun.devam_et()
				"yeni":
					if Oyun.son_yol() != "":
						_sayfa = "onay"   # sürmekte olan oyun var: yanlışlıkla silinmesin
						_liste.kur([{"yazi": "VAZGEÇ", "id": "geri"}, {"yazi": "BAŞTAN BAŞLA", "id": "evet"}])
					else:
						_yeni_oyun()
				"bolum":
					_bolumler_sayfa()
				"ek":
					_ekler_sayfa()
				"jenerik":
					_basla(Oyun.JENERIK)
				"ayar":
					_sayfa = "ayar"
					_liste.kur(Oyun.ayar_ogeleri())
				"cik":
					get_tree().quit()
		"bolum":
			if o.has("yol"):
				_basla(o["yol"])
			else:
				_geri()
		"ek":
			if o.has("yol"):
				_basla(o["yol"], true)   # ek bölümlerin öyküsü buradan başlar: panel oynasın
			else:
				_geri()
		"onay":
			if o.get("id") == "evet":
				_yeni_oyun()
			else:
				_geri()
		"ayar":
			if o.get("id") == "geri":
				_geri()

func _yeni_oyun() -> void:
	Oyun.damlalari_sifirla()
	_basla(Oyun.ilk_bolum(), true)

func _ayar(i: int, yon: int) -> void:
	Oyun.ayar_degistir(i, yon)
	_liste.kur(Oyun.ayar_ogeleri(), i)

func _geri() -> void:
	if _sayfa != "ana":
		_ana({"onay": "yeni"}.get(_sayfa, _sayfa))

func _basla(yol: String, hikaye := false) -> void:
	_liste.aktif = false
	Oyun.git(yol, 1.4, hikaye)

func _process(delta: float) -> void:
	_t += delta
	for i in _harf_ac.size():
		# tutuşurken kısa kısa çakar
		var d := _t - _harf_ac[i]
		if d > 0.0 and d < 0.35 and randf() < delta * 30.0:
			_harf_kiv[i] = randf_range(0.1, 1.0)
			if randf() < 0.25 and BASLIK[i] != " ":
				Ses.cal("kivilcim", null, -10.0, 0.2)
		elif d >= 0.35:
			_harf_kiv[i] = 1.0
		# arada bir tek harf kekeler
		if d > 3.0 and randf() < delta * 0.05:
			_harf_ac[i] = _t
	if _t > 1.6:
		_menu_a = move_toward(_menu_a, 1.0, delta * 1.5)
		_liste.aktif = _menu_a > 0.6 and not Oyun.gecis_var()
	# alt sayfalarda başlık küçülüp yukarı çekilir, listeye yer açılır
	_ust = move_toward(_ust, 0.0 if _sayfa == "ana" else 1.0, delta * 4.0)
	var sz := size
	var bas_y := lerpf(0.5, 0.355, _yumusak())
	_liste.sigdir(_liste.ogeler.size(), sz.y * (0.9 - bas_y))
	_liste.deger_x = 270.0
	_liste.size = Vector2(minf(560.0, sz.x * 0.46), sz.y * (0.9 - bas_y))
	_liste.position = Vector2(sz.x * 0.09 + 22, sz.y * bas_y)
	_liste.modulate.a = _menu_a
	_kart.size = Vector2(sz.x * 0.33, sz.y * 0.6)
	_kart.position = Vector2(sz.x * 0.585, sz.y * 0.2)
	var o: Dictionary = _liste.ogeler[_liste.secili] if _liste.secili < _liste.ogeler.size() else {}
	if o.has("yol"):
		_kart.goster(o["yol"], o.get("kilitli", false))
	elif _sayfa not in ["bolum", "ek"]:
		_kart.gizle()
	if _cam:
		_cam.offset = Vector2(sin(_t * 0.13) * 14.0, sin(_t * 0.09 + 1.0) * 6.0)
	queue_redraw()

func _yumusak() -> float:
	return smoothstep(0.0, 1.0, _ust)

func _draw() -> void:
	var ince := Pal.font(400)
	var sz := size
	var x0 := sz.x * 0.09
	var u := _yumusak()
	# sol taraf: yazılar okunsun diye yumuşak karartma; kart açıkken sağ taraf da kararır
	Arayuz.perde(self, Rect2(0, 0, sz.x * 0.62, sz.y), Color(0, 0, 0, 0.72 + 0.12 * u))
	var ka := _kart.gorunurluk()
	if ka > 0.0:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.5 * ka))
	var y0 := lerpf(sz.y * 0.36, sz.y * 0.165, u)
	_baslik_ciz(Vector2(x0, y0), lerpf(1.0, 0.55, u))
	var sa := clampf((_t - 1.4) / 1.0, 0.0, 1.0)
	var alt: String = {"bolum": "Bölümler", "ayar": "Ayarlar", "ek": "Kayıp Damlalar  ·  yan hikâye", "onay": "Yeni oyun"}.get(_sayfa, "")
	var ana_a := sa * (1.0 - u)
	if ana_a > 0.01:
		draw_string(ince, Vector2(x0 + 4, y0 + 48), "Renkler geri döndü." if _bitti else "Işıkta eriyen bir şey.", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Pal.g(1.05, ana_a))
		if _bitti:
			RenkDamlasi.ciz_damla(self, Vector2(x0 + 206, y0 + 40 + sin(_t * 2.0) * 2.5), 8.0, _t, ana_a)
	if alt != "":
		draw_string(Pal.font(600, 1), Vector2(x0 + 3, sz.y * 0.165 + 44), alt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Pal.g(1.1, _menu_a * u))
		draw_rect(Rect2(x0 + 3, sz.y * 0.165 + 62, 260.0 * u, 1), Pal.g(0.4, u))
	# seçili satırın açıklaması
	var ack := ""
	if _sayfa == "onay":
		ack = "Topladığın damlalar sıfırlanır, açılan bölümler açık kalır."
	elif _sayfa == "ayar" and _liste.secili < _liste.ogeler.size():
		ack = _liste.ogeler[_liste.secili].get("not", "")
	if ack != "":
		draw_string(ince, Vector2(x0 + 4, sz.y - 66), ack, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.g(0.85, _menu_a * u))
	Arayuz.ipuclari(self, Vector2(x0 + 4, sz.y - 30), Oyun.MENU_IPUCU if _sayfa == "ayar" else IPUCU, 0.8 * _menu_a, 13)
	draw_string(ince, Vector2(0, sz.y - 30), "sesler: CC0 kayıtlar", HORIZONTAL_ALIGNMENT_RIGHT, sz.x - 30, 13, Pal.g(0.55, _menu_a))

const IPUCU := [["↑ ↓", "seç"], ["Enter", "onayla"], ["Esc", "geri"]]
## Harflerin eriyen ayakları: [harf sırası, harf genişliğinde yeri, hız, kalınlık]
const AKINTI := [[0, 0.16, 0.11, 2.6], [2, 0.12, 0.16, 2.0], [2, 0.9, 0.09, 3.0], [4, 0.5, 0.13, 3.2], [6, 0.17, 0.1, 2.4],
	[8, 0.9, 0.14, 2.6], [10, 0.16, 0.12, 3.0], [10, 0.86, 0.08, 2.0]]

## Başlık: harf harf tutuşan neon. Ayaklarından katran gibi akıp damlar (oyunun konusu: ışıkta eriyen bir şey).
func _baslik_ciz(p: Vector2, olcek: float) -> void:
	var font := Pal.font(700)
	draw_set_transform(p, 0.0, Vector2.ONE * olcek)
	var x := 0.0
	for i in BASLIK.length():
		var ch := BASLIK[i]
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 78).x
		var k := _harf_kiv[i] if _t >= _harf_ac[i] else 0.0
		var c := Pal.g(0.08 + 1.5 * k if k > 0.0 else 0.06)
		draw_string(font, Vector2(x, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 78, c)
		for a: Array in AKINTI:
			if a[0] == i and _t > 2.0:
				_akinti(Vector2(x + w * a[1], -2.0), fposmod((_t - 2.0) * a[2] + a[1] * 3.0, 1.0), a[3], c)
		x += w
	draw_set_transform(Vector2.ZERO)

## Bir akıntı: u 0..0.72 uzar, sonra damla kopup düşer ve iplik geri çekilir.
func _akinti(p: Vector2, u: float, kal: float, c: Color) -> void:
	var b := smoothstep(0.0, 0.72, u) * 20.0 if u < 0.72 else 20.0 * (1.0 - smoothstep(0.72, 0.86, u))
	if b > 0.5:
		draw_rect(Rect2(p.x - kal * 0.5, p.y, kal, b), c)
		Ciz.daire(self, p + Vector2(0, b), kal * 0.75, c)
	if u >= 0.72:
		var d := (u - 0.72) / 0.28
		Ciz.daire(self, p + Vector2(0, 20.0 + 130.0 * d * d), kal * 0.8, Color(c, 1.0 - smoothstep(0.2, 0.55, d)))
