extends Control
## Ana menü: neon gibi tutuşan başlık, sayfalar (ana / bölümler / kayıp damlalar / ayarlar / yeni oyun onayı).
## Oyun bir kez bitirildiyse başlığın altında renkli bir damla süzülür.

var _t := 0.0
var _liste: MenuListe
var _sayfa := "ana"
var _harf_ac: Array[float] = []    # her harfin tutuşma zamanı
var _harf_kiv: Array[float] = []
var _menu_a := 0.0
var _cam: Camera2D
var _katran: Node

const BASLIK := "K A T R A N"

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_liste = MenuListe.new()
	add_child(_liste)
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
	_liste.kur(l, clampi(Oyun.son_oynanan(), 0, l.size() - 1))

func _ekler_sayfa() -> void:
	_sayfa = "ek"
	var l: Array = []
	for y in Oyun.ekler():
		l.append({"yazi": Oyun.bolum_adi(y), "yol": y, "ek": Oyun.damla_durumu(y)})
	l.append({"yazi": "GERİ", "id": "geri"})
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
	var sz := size
	var bas_y := 0.53 if _sayfa != "ana" else 0.5
	_liste.sigdir(_liste.ogeler.size(), sz.y * (0.92 - bas_y))
	_liste.deger_x = 260.0
	_liste.size = Vector2(minf(560.0, sz.x * 0.48), sz.y * (0.92 - bas_y))
	_liste.position = Vector2(sz.x * 0.09 + 40, sz.y * bas_y)
	_liste.modulate.a = _menu_a
	if _cam:
		_cam.offset = Vector2(sin(_t * 0.13) * 14.0, sin(_t * 0.09 + 1.0) * 6.0)
	queue_redraw()

func _draw() -> void:
	var font := Pal.font(700)
	var ince := Pal.font(400)
	var sz := size
	var x0 := sz.x * 0.09
	var y0 := sz.y * 0.36
	# sol taraf: yazılar okunsun diye yumuşak karartma
	var kar := Color(0, 0, 0, 0.62)
	var yok := Color(0, 0, 0, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(sz.x * 0.52, 0), Vector2(sz.x * 0.52, sz.y), Vector2(0, sz.y)]),
		PackedColorArray([kar, yok, yok, kar]))
	# başlık: harf harf tutuşan neon
	var x := x0
	for i in BASLIK.length():
		var ch := BASLIK[i]
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 78).x
		var k := _harf_kiv[i] if _t >= _harf_ac[i] else 0.0
		if k > 0.0:
			draw_string(font, Vector2(x, y0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 78, Pal.g(0.08 + 1.5 * k))
		else:
			draw_string(font, Vector2(x, y0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 78, Pal.g(0.06))
		x += w
	var sa := clampf((_t - 1.4) / 1.0, 0.0, 1.0)
	draw_string(ince, Vector2(x0 + 4, y0 + 40), "Renkler geri döndü." if Oyun.bitti() else "Işıkta eriyen bir şey.", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Pal.g(1.05, sa))
	if Oyun.bitti():
		RenkDamlasi.ciz_damla(self, Vector2(x0 + 206, y0 + 32 + sin(_t * 2.0) * 2.5), 8.0, _t, sa)
	draw_line(Vector2(x0 + 4, y0 + 62), Vector2(x0 + 4 + 260.0 * sa, y0 + 62), Pal.g(0.35, sa), 1.0)
	var baslik: String = {"bolum": "BÖLÜMLER", "ayar": "AYARLAR", "ek": "KAYIP DAMLALAR  ·  yan hikâye",
		"onay": "YENİ OYUN  ·  topladığın damlalar sıfırlanır, açılan bölümler açık kalır"}.get(_sayfa, "")
	if baslik != "":
		draw_string(Pal.font(600, 1), Vector2(x0 + 40, sz.y * 0.53 - 30), baslik, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.g(0.85, _menu_a))
	draw_string(ince, Vector2(x0 + 4, sz.y - 34), "↑ ↓  seç     Enter  onayla     ← →  ayarla     Esc  geri", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Pal.g(0.85, _menu_a))
	draw_string(ince, Vector2(0, sz.y - 34), "sesler: CC0 kayıtlar", HORIZONTAL_ALIGNMENT_RIGHT, sz.x - 30, 13, Pal.g(0.6, _menu_a))
