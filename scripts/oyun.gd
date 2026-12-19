extends CanvasLayer
class_name Oyun
## Oyun genel durumu (autoload "OyunSistemi"): ilerleme, ayarlar, sahne geçişi (kararma), Esc duraklatma menüsü.
## Bölümler otomatik bulunur: res://scenes/level_NN.tscn. Yeni bölüm için sahne dosyası eklemek yeter.

const AYAR := "user://ayar.cfg"
const MENU := "res://scenes/menu.tscn"

static var _i: Oyun

var _kara := 0.0
var _gecis := false
var _duraklat: Control
var _liste: MenuListe
var _sayfa := ""
var _sahne: Node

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
	_liste.hiza = HORIZONTAL_ALIGNMENT_CENTER
	_duraklat.add_child(_liste)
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

func _process(_delta: float) -> void:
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
	get_node("Perde").queue_redraw()
	if _duraklat.visible:
		var sz := get_viewport().get_visible_rect().size
		_liste.size = Vector2(sz.x, 300)
		_liste.position = Vector2(0, sz.y * 0.42)
		_duraklat.queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_ESCAPE or e.keycode == KEY_P):
		var p := get_tree().get_first_node_in_group("player")
		if p and p.get("ascending"):
			return   # çıkış yükselişinde menü açılmaz
		if not _duraklat.visible and _oyunda():
			_ac_duraklat()
			get_viewport().set_input_as_handled()

func _oyunda() -> bool:
	var s := get_tree().current_scene
	if s == null or not s.scene_file_path.get_file().begins_with("level_") or _gecis:
		return false
	var p := get_tree().get_first_node_in_group("player")
	# bölüm sonu kartında (finished) duraklatma açılabilir: ana menüye dönüş için
	return not (p and (p.get("ascending") or (p.get("kilitli") and not p.get("finished"))))

# ------------------------------------------------------------------ statik arayüz

## Bölüm sahneleri, sıralı.
static func bolumler() -> PackedStringArray:
	var r := PackedStringArray()
	for f in ResourceLoader.list_directory("res://scenes"):
		if f.begins_with("level_") and f.ends_with(".tscn"):
			r.append("res://scenes/" + f)
	r.sort()
	return r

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

static func ayarlari_uygula() -> void:
	for b in ["Muzik", "Ortam", "Efekt"]:
		ses_ayarla(b, ses_seviye(b))
	if tam_ekran() and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

## Ayar sayfası öğeleri: ana menü ve duraklatma menüsü aynı listeyi kullanır.
static func ayar_ogeleri() -> Array:
	return [
		{"yazi": "MÜZİK", "deger": "%d" % roundi(ses_seviye("Muzik") * 100)},
		{"yazi": "ORTAM", "deger": "%d" % roundi(ses_seviye("Ortam") * 100)},
		{"yazi": "EFEKT", "deger": "%d" % roundi(ses_seviye("Efekt") * 100)},
		{"yazi": "TAM EKRAN", "deger": "AÇIK" if tam_ekran() else "KAPALI"},
		{"yazi": "GERİ"},
	]

## Ayar sayfasında i. öğe yon kadar değişti.
static func ayar_degistir(i: int, yon: int) -> void:
	match i:
		0, 1, 2:
			var b: String = ["Muzik", "Ortam", "Efekt"][i]
			ses_ayarla(b, ses_seviye(b) + 0.05 * yon)
		3:
			tam_ekran_ayarla(not tam_ekran())

static func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(AYAR)
	return c

## Önsöz (level_00) listenin başına girdi: eski kayıtlardaki bölüm sırası bir kaydı. Bir kez taşınır.
static func _kayit_tasi() -> void:
	var c := _cfg()
	if c.has_section_key("ilerleme", "surum"):
		return
	if c.has_section("ilerleme") and bolumler().size() > 0 and bolumler()[0].get_file() == "level_00.tscn":
		for k in ["en_son", "son_oynanan"]:
			if c.has_section_key("ilerleme", k):
				c.set_value("ilerleme", k, int(c.get_value("ilerleme", k)) + 1)
	c.set_value("ilerleme", "surum", 2)
	c.save(AYAR)

## Menüde görünen bölüm adı: level_00 ÖNSÖZ, level_06 FİNAL (makine), diğerleri dosya numarası.
static func bolum_adi(yol: String) -> String:
	var no := int(yol.get_file().substr(6, 2))
	if no == 0:
		return "ÖNSÖZ · YANSIMA"
	return "FİNAL · MAKİNE" if no == 6 else "BÖLÜM %d" % no

# ------------------------------------------------------------------ renk damlaları

## Elde (bu sahnede fırlatılabilir) damla sayısı. Sahneye girerken toplanan toplamla dolar.
static var cephane := 0

## Toplanmış damlaların toplamı (kayıttan).
static func damla_sayisi() -> int:
	var c := _cfg()
	return c.get_section_keys("damla").size() if c.has_section("damla") else 0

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
	if c.has_section("damla"):
		c.erase_section("damla")
		c.save(AYAR)
	cephane = 0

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

func _kapat_duraklat() -> void:
	_duraklat.visible = false
	get_tree().paused = false

func _duraklat_sec(i: int) -> void:
	if _sayfa == "ayar":
		if i == 4:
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
	_duraklat.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.78))
	var font := Pal.font(700, 3)
	_duraklat.draw_string(font, Vector2(0, sz.y * 0.3), "DURAKLATILDI" if _sayfa == "ana" else "AYARLAR", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 30, Pal.g(1.3))
	_duraklat.draw_line(Vector2(sz.x * 0.5 - 60, sz.y * 0.3 + 18), Vector2(sz.x * 0.5 + 60, sz.y * 0.3 + 18), Pal.g(0.4), 1.0)
	_duraklat.draw_string(Pal.font(400), Vector2(0, sz.y - 40), "↑ ↓  seç     Enter  onayla     ← →  ayarla     Esc  geri", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 15, Pal.g(0.8))
