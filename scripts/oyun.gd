extends CanvasLayer
class_name Oyun
## Oyun genel durumu (autoload "OyunSistemi"): ilerleme, ayarlar, sahne geçişi (kararma), Esc duraklatma menüsü.
## Bölümler otomatik bulunur: res://scenes/level_NN.tscn. Yeni bölüm için sahne dosyası eklemek yeter.
## Ek bölümler (Kayıp Damlalar): res://scenes/ek_NN.tscn. Ana hikâyenin sırasına ve kilidine karışmaz.
## Kontrol noktaları kayda yazılır: menüdeki "Devam et" oyunu son noktadan açar.

const AYAR := "user://ayar.cfg"
const MENU := "res://scenes/menu.tscn"
const JENERIK := "res://scenes/jenerik.tscn"

## Bölüm başına renk damlası sayısı (menüde "3/7" gösterimi; test sahneleri sayıp karşılaştırır).
const DAMLA := {"level_01": 5, "level_02": 7, "level_03": 7, "level_04": 6, "level_05": 10,
	"level_06": 5, "level_07": 4, "level_08": 4, "level_09": 4, "level_10": 4, "level_11": 4, "level_12": 4, "level_13": 4,
	"level_14": 4, "level_15": 4, "level_16": 4, "level_17": 4, "level_18": 4, "level_19": 4, "level_20": 5,
	"ek_01": 3, "ek_02": 3, "ek_03": 3, "ek_04": 4}
const EK_ADLAR := {"ek_01": "AĞIR GÖLGE", "ek_02": "ÜÇ KAPININ YALANI", "ek_03": "BUHAR KUYUSU", "ek_04": "ZITLIK KALESİ"}

static var _i: Oyun

var _kara := 0.0
var _gecis := false
var _duraklat: Control
var _liste: MenuListe
var _sayfa := ""
var _sahne: Node
var _kart: BolumKarti
var _t := 0.0

func _ready() -> void:
	_i = self
	_kayit_tasi()
	ThemeDB.fallback_font = Pal.font(500)
	ThemeDB.fallback_font_size = 16
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_duraklat = Control.new()
	_duraklat.set_anchors_preset(Control.PRESET_FULL_RECT)
	_duraklat.mouse_filter = Control.MOUSE_FILTER_STOP
	_duraklat.visible = false
	_duraklat.draw.connect(_ciz_duraklat)
	add_child(_duraklat)
	_liste = MenuListe.new()
	_duraklat.add_child(_liste)
	_kart = BolumKarti.new()
	_duraklat.add_child(_kart)
	_liste.secildi.connect(_duraklat_sec)
	_liste.ayarlandi.connect(_ayar_degis)
	_liste.geri.connect(_duraklat_geri)
	var ort := Control.new()   # kararma perdesi en üstte
	ort.set_anchors_preset(Control.PRESET_FULL_RECT)
	ort.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ort.draw.connect(_ciz_perde.bind(ort))
	ort.name = "Perde"
	add_child(ort)

func _exit_tree() -> void:
	_i = null

## Tuş ipuçları son kullanılan aygıta göre yazılır.
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		Arayuz.kol = true
	elif e is InputEventKey or e is InputEventMouseButton:
		Arayuz.kol = false

func _process(delta: float) -> void:
	_t += delta
	var s := get_tree().current_scene
	if s != _sahne and s != null:
		_sahne = s
		City.flash = 0.0   # şimşek parlaması/uyarısı statik: şimşeksiz sahneye taşınmasın
		City.warn = 0.0
		Pal.ters = bool(s.get_meta("ters_baslar", false))   # zıt kural (Ak) yalnız onu açan sahnede
		cephane = damla_sayisi()
		var i := bolumler().find(s.scene_file_path)
		if i >= 0:
			_ayar_yaz("ilerleme", "en_son", maxi(int(_ayar_oku("ilerleme", "en_son", 0)), i))
			_ayar_yaz("ilerleme", "son_oynanan", i)
		if i >= 0 or ekler().has(s.scene_file_path):
			_ayar_yaz("ilerleme", "son_yol", s.scene_file_path)
			if _devam:
				_noktaya_koy(s)
			else:
				nokta_sil()   # bölüme baştan girildi: eski nokta geçersiz
		_devam = false
	get_node("Perde").queue_redraw()
	if _duraklat.visible:
		var sz := get_viewport().get_visible_rect().size
		_liste.sigdir(_liste.ogeler.size(), sz.y * 0.5)
		_liste.deger_x = 260.0
		_liste.size = Vector2(minf(560.0, sz.x * 0.48), sz.y * 0.5)
		_liste.position = Vector2(sz.x * 0.09 + 22.0, sz.y * 0.37)
		_kart.size = Vector2(sz.x * 0.32, sz.y * 0.5)
		_kart.position = Vector2(sz.x * 0.59, sz.y * 0.24)
		_duraklat.queue_redraw()

func _notification(ne: int) -> void:
	# pencere odağı kaybolunca (Alt+Tab) oyun kendiliğinden durur
	if ne == NOTIFICATION_APPLICATION_FOCUS_OUT and _duraklat and not _duraklat.visible and _oyunda():
		if OS.get_cmdline_user_args().is_empty():   # hata ayıklama / test çalışmaları durmasın
			_ac_duraklat()

func _unhandled_input(e: InputEvent) -> void:
	var kol: bool = e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START
	if kol or (e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_ESCAPE or e.keycode == KEY_P)):
		if not _duraklat.visible and _oyunda():
			_ac_duraklat()
			get_viewport().set_input_as_handled()

func _oyunda() -> bool:
	var s := get_tree().current_scene
	if s == null or _gecis or not (s.scene_file_path.get_file().begins_with("level_") or s.scene_file_path.get_file().begins_with("ek_")):
		return false
	# bölüm sonu yükselişinde, final şalterinde ve bölüm sonu kartında da duraklatma açılır
	# (sayaçlar duraklatmada işlemez; oyuncu kilitliyken "son noktaya dön" zaten bir şey yapmaz)
	return true

# ------------------------------------------------------------------ statik arayüz

## Bölüm sahneleri, sıralı.
static func bolumler() -> PackedStringArray:
	var r := PackedStringArray()
	for f in ResourceLoader.list_directory("res://scenes"):
		if f.begins_with("level_") and f.ends_with(".tscn"):
			r.append("res://scenes/" + f)
	r.sort()
	return r

## Ek bölümler (Kayıp Damlalar), sıralı.
static func ekler() -> PackedStringArray:
	var r := PackedStringArray()
	for f in ResourceLoader.list_directory("res://scenes"):
		if f.begins_with("ek_") and f.ends_with(".tscn"):
			r.append("res://scenes/" + f)
	r.sort()
	return r

# ------------------------------------------------------------------ kontrol noktası kaydı

static var _devam := false

## Kaldığı yer: son oynanan bölüm (yoksa "").
static func son_yol() -> String:
	var y := String(_ayar_oku("ilerleme", "son_yol", ""))
	if y != "" and ResourceLoader.exists(y):
		return y
	var bl := bolumler()   # eski kayıt: yalnız bölüm sırası vardı
	var i := int(_ayar_oku("ilerleme", "son_oynanan", 0))
	return bl[clampi(i, 0, bl.size() - 1)] if i > 0 and not bl.is_empty() else ""

## Menüdeki "Devam et": son bölümü kayıtlı kontrol noktasından açar.
static func devam_et() -> void:
	_devam = true
	git(son_yol(), 1.4, false)

## Oyuncu bir kontrol noktasına vardı (zones.gd). Çekilmiş kollar ve basılı plakalar da yazılır.
static func nokta_kaydet(p: Vector2) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var s := tree.current_scene if tree else null
	if s == null or s.has_meta("ters_baslar") or s.scene_file_path == "":
		return   # önsözde kural yol boyunca değişir: baştan oynanır
	var k := PackedStringArray()
	for n in tree.get_nodes_in_group("kalici"):
		if n.kayitta_mi():
			k.append(String(s.get_path_to(n)))
	var c := _cfg()
	c.set_value("nokta", "yol", s.scene_file_path)
	c.set_value("nokta", "yer", p)
	c.set_value("nokta", "acik", k)
	c.save(AYAR)

static func nokta_sil() -> void:
	var c := _cfg()
	if c.has_section("nokta"):
		c.erase_section("nokta")
		c.save(AYAR)

func _noktaya_koy(s: Node) -> void:
	var c := _cfg()
	if String(c.get_value("nokta", "yol", "")) != s.scene_file_path:
		return
	var p := get_tree().get_first_node_in_group("player") as Creature
	if p == null:
		return
	for y in c.get_value("nokta", "acik", PackedStringArray()):
		var n := s.get_node_or_null(NodePath(y))
		if n and n.has_method("kayittan"):
			n.kayittan()
	var yer: Vector2 = c.get_value("nokta", "yer", p.global_position)
	# bölüm sonradan değiştiyse kayıtlı yer duvarın içinde kalabilir: o noktada fener yoksa baştan başla
	var var_mi := false
	for z in s.find_children("*", "Area2D", true, false):
		if z is Zone and z.kind == 0 and z.global_position.distance_to(yer) < 6.0:
			var_mi = true
			break
	if not var_mi:
		return
	p.respawn_point = yer
	p.global_position = yer
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.reset_smoothing()

## Hikâye bitti mi (jenerik görüldü)?
static func bitti() -> bool:
	return bool(_ayar_oku("ilerleme", "bitti", false))

static func bitir() -> void:
	_ayar_yaz("ilerleme", "bitti", true)
	nokta_sil()
	_ayar_yaz("ilerleme", "son_yol", "")
	_ayar_yaz("ilerleme", "son_oynanan", 0)

static func gecis_var() -> bool:
	return _i != null and _i._gecis

static func en_son() -> int:
	return int(_ayar_oku("ilerleme", "en_son", 0))

static func son_oynanan() -> int:
	return int(_ayar_oku("ilerleme", "son_oynanan", 0))

## Kararıp sahne değiştirir. hikaye = true ise ve hedef bölümün önünde bir ara sahne varsa önce o oynar
## (aynı bölümü yeniden başlatmak oynatmaz). Menüden "Devam" / "Bölümler" girişi hikaye = false verir.
static func git(yol: String, sure := 0.6, hikaye := true) -> void:
	if hikaye:
		var id := Hikaye.once(yol)
		var tree := Engine.get_main_loop() as SceneTree
		var simdi := tree.current_scene.scene_file_path if tree and tree.current_scene else ""
		if id != "" and simdi != yol and Hikaye.hazir(id):
			Hikaye.bekleyen = id
			Hikaye.sonra = yol
			yol = Hikaye.SAHNE
	if _i == null:
		Engine.get_main_loop().change_scene_to_file(yol)
		return
	_i._git(yol, sure)

static func ses_seviye(bus: String) -> float:
	return float(_ayar_oku("ses", bus, {"Muzik": 0.75, "Ortam": 0.85, "Efekt": 0.9}.get(bus, 1.0)))

static func ses_ayarla(bus: String, v: float) -> void:
	v = clampf(snappedf(v, 0.05), 0.0, 1.0)
	_ayar_yaz("ses", bus, v)
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001)

static func tam_ekran() -> bool:
	return bool(_ayar_oku("ekran", "tam", false))

static func tam_ekran_ayarla(on: bool) -> void:
	_ayar_yaz("ekran", "tam", on)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)

static func dikey_es() -> bool:
	return bool(_ayar_oku("ekran", "dikey_es", true))

static func dikey_es_ayarla(on: bool) -> void:
	_ayar_yaz("ekran", "dikey_es", on)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED)

static func sarsinti_ayarla(on: bool) -> void:
	_ayar_yaz("erisim", "sarsinti", on)
	Pal.sarsinti_acik = on
	if not on:
		Pal.shake = 0.0

static func cakma_ayarla(az: bool) -> void:
	_ayar_yaz("erisim", "az_cakma", az)
	City.az_cakma = az

## Görüntü kalitesi: 0 düşük (720p çizilir, büyütülür), 1 normal, 2 yüksek (4x kenar yumuşatma).
const KALITE := ["DÜŞÜK", "NORMAL", "YÜKSEK"]
static func kalite() -> int:
	return clampi(int(_ayar_oku("ekran", "kalite", 1)), 0, 2)

static func kalite_ayarla(k: int) -> void:
	_ayar_yaz("ekran", "kalite", k)
	_kalite_uygula(k)

static func _kalite_uygula(k: int) -> void:
	var w := (Engine.get_main_loop() as SceneTree).root
	w.msaa_2d = Viewport.MSAA_4X if k == 2 else Viewport.MSAA_DISABLED
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if k == 0 else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS

static func ayarlari_uygula() -> void:
	_kalite_uygula(kalite())
	for b in ["Master", "Muzik", "Ortam", "Efekt"]:
		ses_ayarla(b, ses_seviye(b))
	Pal.sarsinti_acik = bool(_ayar_oku("erisim", "sarsinti", true))
	City.az_cakma = bool(_ayar_oku("erisim", "az_cakma", false))
	if DisplayServer.get_name() != "headless" and not dikey_es():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if tam_ekran() and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

const MENU_IPUCU := [["↑ ↓", "seç"], ["Enter", "onayla"], ["← →", "ayarla"], ["Esc", "geri"]]

## Ayar sayfası öğeleri: ana menü ve duraklatma menüsü aynı listeyi kullanır.
static func ayar_ogeleri() -> Array:
	var l := []
	for b in [["GENEL SES", "Master", "Bütün sesler."], ["MÜZİK", "Muzik", "Yalnız müzik."],
			["ORTAM", "Ortam", "Yağmur, rüzgâr, makine uğultusu."], ["EFEKT", "Efekt", "Adım, yıldırım, kapı ve diğer oyun sesleri."]]:
		var v := ses_seviye(b[1])
		l.append({"yazi": b[0], "deger": "%d" % roundi(v * 100), "oran": v, "not": b[2]})
	return l + [
		{"yazi": "TAM EKRAN", "deger": "AÇIK" if tam_ekran() else "KAPALI", "acik": tam_ekran(), "not": "Kapalıyken oyun pencerede açılır."},
		{"yazi": "DİKEY EŞİTLEME", "deger": "AÇIK" if dikey_es() else "KAPALI", "acik": dikey_es(), "not": "Görüntü yırtılmasını önler. Kapalıyken daha yüksek FPS."},
		{"yazi": "EKRAN SARSINTISI", "deger": "AÇIK" if Pal.sarsinti_acik else "KAPALI", "acik": Pal.sarsinti_acik, "not": "Yıldırım, tren ve preslerde ekran titrer."},
		{"yazi": "IŞIK ÇAKMALARI", "deger": "AZ" if City.az_cakma else "TAM", "acik": not City.az_cakma, "not": "AZ: yıldırım titremeden, daha sönük çakar. Işığa duyarlıysanız."},
		{"yazi": "GÖRÜNTÜ KALİTESİ", "deger": KALITE[kalite()], "not": "DÜŞÜK en hızlısı, YÜKSEK kenarları yumuşatır."},
		{"yazi": "GERİ", "id": "geri"},
	]

## Ayar sayfasında i. öğe yon kadar değişti.
static func ayar_degistir(i: int, yon: int) -> void:
	match i:
		0, 1, 2, 3:
			var b: String = ["Master", "Muzik", "Ortam", "Efekt"][i]
			ses_ayarla(b, ses_seviye(b) + 0.05 * yon)
		4:
			tam_ekran_ayarla(not tam_ekran())
		5:
			dikey_es_ayarla(not dikey_es())
		6:
			sarsinti_ayarla(not Pal.sarsinti_acik)
		7:
			cakma_ayarla(not City.az_cakma)
		8:
			kalite_ayarla(posmod(kalite() + yon, 3))

static func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(AYAR)
	return c

## Önsöz (level_00) listenin başına girdi: eski kayıtlardaki bölüm sırası bir kaydı. Bir kez taşınır.
static func _kayit_tasi() -> void:
	var c := _cfg()
	var surum := int(c.get_value("ilerleme", "surum", 0))
	if surum >= 3:
		return
	# surum 3: final level_06'dan level_21'e taşındı; eski finalin kontrol noktası yeni Bölüm 6'ya uymaz
	if String(c.get_value("nokta", "yol", "")).ends_with("level_06.tscn"):
		c.erase_section("nokta")
	if surum < 2 and c.has_section("ilerleme") and bolumler().size() > 0 and bolumler()[0].get_file() == "level_00.tscn":
		for k in ["en_son", "son_oynanan"]:
			if c.has_section_key("ilerleme", k):
				c.set_value("ilerleme", k, int(c.get_value("ilerleme", k)) + 1)
	c.set_value("ilerleme", "surum", 3)
	c.save(AYAR)

## Menüde görünen bölüm adı: level_00 ÖNSÖZ, level_21 FİNAL (makine), diğerleri dosya numarası.
static func bolum_adi(yol: String) -> String:
	var ek := yol.get_file().get_basename()
	if ek.begins_with("ek_"):
		return EK_ADLAR.get(ek, "EK BÖLÜM %d" % int(ek.substr(3, 2)))
	var no := int(yol.get_file().substr(6, 2))
	if no == 0:
		return "ÖNSÖZ · YANSIMA"
	return "FİNAL · MAKİNE" if no == 21 else "BÖLÜM %d" % no

# ------------------------------------------------------------------ öğretici yazılar

## Bir mekanik en çok bu kadar kez anlatılır; sonrasını oyuncu kendisi bulur.
const OGRET_SINIR := 2

## Bu kaynak (tabela, kol...) "konu" mekaniğini anlatabilir mi? Hakkı olan kaynak kayda yazılır:
## ölünce ya da bölüm yeniden oynanınca aynı yazı durur, ama üçüncü bir yerde aynı mekanik anlatılmaz.
static func ogret_izin(konu: String, kaynak: String) -> bool:
	if konu == "":
		return true
	var l: Array = _ayar_oku("ogretici", konu, [])
	if l.has(kaynak):
		return true
	if l.size() >= OGRET_SINIR:
		return false
	l.append(kaynak)
	_ayar_yaz("ogretici", konu, l)
	return true

## Düğümün kayıttaki adı: "level_03/World/S1".
static func ogret_kaynak(n: Node) -> String:
	var s := n.get_tree().current_scene
	return "%s/%s" % [s.scene_file_path.get_file().get_basename(), s.get_path_to(n)] if s else String(n.name)

## Öğretici uyarı şeridi: ilk iki seferde metin, sonra yalnız kisa (boşsa hiçbir şey).
static func ogret_uyar(konu: String, metin: String, sure: float, kisa := "") -> void:
	var l: Array = _ayar_oku("ogretici", konu, [])
	if l.size() < OGRET_SINIR:
		l.append("uyari_%d" % l.size())
		_ayar_yaz("ogretici", konu, l)
		Hud.uyar(metin, sure)
	elif kisa != "":
		Hud.uyar(kisa, sure)

# ------------------------------------------------------------------ renk damlaları

## Elde (bu sahnede fırlatılabilir) damla sayısı. Sahneye girerken toplanan toplamla dolar.
static var cephane := 0

## Toplanmış damlaların toplamı (kayıttan).
static func damla_sayisi() -> int:
	var c := _cfg()
	return c.get_section_keys("damla").size() if c.has_section("damla") else 0

## Bu bölümde toplanan / toplam damla: "3/7". Damlası olmayan bölümde boş.
static func damla_durumu(yol: String) -> String:
	var ad := yol.get_file().get_basename()
	if not DAMLA.has(ad):
		return ""
	var n := 0
	var c := _cfg()
	if c.has_section("damla"):
		for k in c.get_section_keys("damla"):
			if k.begins_with(ad + "/"):
				n += 1
	return "%d/%d" % [n, DAMLA[ad]]

static func damla_alindi_mi(anahtar: String) -> bool:
	return _cfg().has_section_key("damla", anahtar)

static func damla_al(anahtar: String) -> void:
	if not damla_alindi_mi(anahtar):
		_ayar_yaz("damla", anahtar, true)
	cephane += 1

## Kayda yazılmayan damla (finaldeki yenilenenler).
static func damla_ekle(n: int) -> void:
	cephane += n

## Yeni Oyun: toplanan damlalar sıfırlanır.
static func damlalari_sifirla() -> void:
	var c := _cfg()
	if c.has_section("ogretici"):   # yeni oyuncu: mekanikler yeniden anlatılır
		c.erase_section("ogretici")
		c.save(AYAR)
	if c.has_section("damla"):
		for k in c.get_section_keys("damla"):
			if k.begins_with("level_"):   # ek bölümlerin damlaları durur
				c.erase_section_key("damla", k)
		c.save(AYAR)
	cephane = damla_sayisi()

## Yeni Oyun'un başladığı bölüm: hikâye Bölüm 1'den, giriş ara sahnesiyle başlar.
## Önsöz (Ak'la oynanan Yansıma) menüde ayrı bölüm olarak durur.
static func ilk_bolum() -> String:
	var bl := bolumler()
	for y in bl:
		if y.get_file() == "level_01.tscn":
			return y
	return bl[0]

static func _ayar_oku(bol: String, ad: String, vars):
	return _cfg().get_value(bol, ad, vars)

static func _ayar_yaz(bol: String, ad: String, v) -> void:
	var c := _cfg()
	c.set_value(bol, ad, v)
	c.save(AYAR)

# ------------------------------------------------------------------ geçiş

func _ciz_perde(ort: Control) -> void:
	if _kara > 0.0:
		ort.draw_rect(Rect2(Vector2.ZERO, ort.size), Color(0, 0, 0, _kara))

func _git(yol: String, sure: float) -> void:
	if _gecis:
		return
	_gecis = true
	var tw := create_tween()
	tw.tween_property(self, "_kara", 1.0, sure * 0.5)
	await tw.finished
	get_tree().paused = false
	_duraklat.visible = false
	get_tree().change_scene_to_file(yol)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(self, "_kara", 0.0, sure)
	await tw2.finished
	_gecis = false

# ------------------------------------------------------------------ duraklatma

func _ac_duraklat() -> void:
	get_tree().paused = true
	_duraklat.visible = true
	_sayfa = "ana"
	_liste.kur([{"yazi": "DEVAM"}, {"yazi": "SON NOKTAYA DÖN"}, {"yazi": "BAŞTAN BAŞLA"}, {"yazi": "AYARLAR"}, {"yazi": "ANA MENÜ"}])
	Ses.cal("menu_geri")
	_liste.renkli = bitti()
	_kart.goster(get_tree().current_scene.scene_file_path)
	_oyun_yazilari(false)   # menünün altından görünmesin

func _oyun_yazilari(gorunsun: bool) -> void:
	for g in ["hud", "ipucu_yazisi"]:
		get_tree().set_group(g, "visible", gorunsun)

static var _devam_ms := -1000

## Oyun içi "tuşa yeni basıldı" denetimi. Duraklatma menüsü az önce bir tuşla kapandıysa
## o basış oyuna sayılmaz (Godot, tuşun basıldığı kareyi bırakılsa da "yeni basıldı" sayar).
static func tus(eylem: StringName) -> bool:
	return Input.is_action_just_pressed(eylem) and Time.get_ticks_msec() - _devam_ms > 120

func _kapat_duraklat() -> void:
	# menüyü kapatan tuş (Boşluk/E/Enter) oyuna sızmasın: Katran zıplamasın, kol çekilmesin
	_devam_ms = Time.get_ticks_msec()
	_kart.gizle()
	_oyun_yazilari(true)
	_duraklat.visible = false
	get_tree().paused = false

func _duraklat_sec(i: int) -> void:
	if _sayfa == "ayar":
		if _liste.ogeler[i].get("id") == "geri":
			_duraklat_geri()
		return
	match i:
		0:
			_kapat_duraklat()
		1:
			_kapat_duraklat()
			var p := get_tree().get_first_node_in_group("player")
			if p and p.has_method("respawn") and not p.finished:
				p.respawn()
		2:
			git(get_tree().current_scene.scene_file_path)
		3:
			_sayfa = "ayar"
			_liste.kur(ayar_ogeleri())
		4:
			git(MENU)

func _ayar_degis(i: int, yon: int) -> void:
	ayar_degistir(i, yon)
	_liste.kur(ayar_ogeleri(), i)

func _duraklat_geri() -> void:
	if _sayfa == "ayar":
		_sayfa = "ana"
		_liste.kur([{"yazi": "DEVAM"}, {"yazi": "SON NOKTAYA DÖN"}, {"yazi": "BAŞTAN BAŞLA"}, {"yazi": "AYARLAR"}, {"yazi": "ANA MENÜ"}], 3)
	else:
		_kapat_duraklat()

func _ciz_duraklat() -> void:
	var sz := _duraklat.size
	var x0 := sz.x * 0.09
	_duraklat.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.78))
	Arayuz.perde(_duraklat, Rect2(0, 0, sz.x * 0.75, sz.y), Color(0, 0, 0, 0.96))
	var ana := _sayfa == "ana"
	_duraklat.draw_string(Pal.font(700, 3), Vector2(x0, sz.y * 0.235), "DURAKLATILDI" if ana else "AYARLAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Pal.g(1.2))
	_duraklat.draw_rect(Rect2(x0 + 2, sz.y * 0.235 + 18, 260, 1), Pal.g(0.4))
	if ana:
		var kt := [["A D", "yürü"], ["Boşluk", "zıpla"], ["E", "kullan"], ["R", "son noktaya dön"]]
		if get_tree().get_first_node_in_group("boss"):
			kt.append(["F", "damla fırlat"])
		Arayuz.ipuclari(_duraklat, Vector2(x0, sz.y - 78), kt, 0.95)
	elif _liste.secili < _liste.ogeler.size():
		_duraklat.draw_string(Pal.font(400), Vector2(x0, sz.y - 78), _liste.ogeler[_liste.secili].get("not", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.g(0.8))
	Arayuz.ipuclari(_duraklat, Vector2(x0, sz.y - 36), MENU_IPUCU, 0.6, 13)
