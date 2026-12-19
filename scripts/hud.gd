extends Control
class_name Hud
## Ekran üstü: hâl simgesi (katı / sıvı / gaz) ve çevresinde ısı / süre halkası, uyarı şeridi, kontroller, başlık ve bölüm sonu.
## Aksiyon nesneleri her yerden uyarı verebilir:  Hud.uyar("FARK EDİLDİN", 2.0)

## Açılış başlığı ve bölüm sonu yazıları (her bölüm sahnesi kendi değerini verir).
@export var title := "KATRAN"
@export var subtitle := "Kanalizasyon"
@export var end_title := "LOGARDAN ÇIKTIN"
@export var end_sub := "Bölüm 1 bitti  ·  R  tekrar"
## Bir sonraki bölüme geçilecekse bölüm sonu kartı yerine karanlığa kararma + bu yazı.
@export var next_title := ""
## Açılış başlığının ekranda kalma süresi.
@export var title_sure := 4.5

## Açılış başlığının görünürlüğü (0..1): dünyadaki ipucu yazıları bu sırada çekilir.
static var baslik_a := 0.0
static var _uyari := ""
## Zamana karşı parkurun kalan süresi (ParkurSayac yazar); -1: sayaç yok.
static var parkur_kalan := -1.0
static var parkur_sure := 1.0
static var _uyari_t := 0.0
static var _uyari_sure := 0.0

## Ortada kısa, büyük uyarı şeridi (aynı uyarı tekrar gelirse süresi uzar).
static func uyar(metin: String, sure := 2.0) -> void:
	if metin == _uyari and _uyari_t < _uyari_sure:
		_uyari_sure = maxf(_uyari_sure, _uyari_t + sure)
		return
	_uyari = metin
	_uyari_t = 0.0
	_uyari_sure = sure

var _t := 0.0
var _player: Creature
var _done_t := -1.0
var _heat_vis := 0.0
var _hal_eski := -1
var _hal_nabiz := 0.0
var _liq_a := 0.0
var _shot_at := 2.0
var _kontrol_a := 1.0
var _damla_eski := -1
var _boss := false   # finalde F ipucu ve damla sayacı hep görünür
var _damla_nabiz := 0.0
var _bolum_durum := ""   # bu bölümde toplanan damlalar ("3/7")
var _durum_t := 99.0      # damla alındığından beri: yuvalar kısa süre görünür
var _gorev := ""          # ek bölümlerin görev satırı (objective_trigger.gd)
var _gorev_t := 0.0
var _bilmece := ["", ""]  # taş yazıt: [başlık, metin]
var _bilmece_a := 0.0

func set_objective(metin: String) -> void:
	if metin != _gorev:
		_gorev = metin
		_gorev_t = 0.0

func set_riddle(baslik: String, metin: String) -> void:
	_bilmece = [baslik, metin]
	_bilmece_acik = true

func clear_riddle() -> void:
	_bilmece_acik = false

var _bilmece_acik := false

func _ready() -> void:
	add_to_group("hud")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_uyari = ""
	_uyari_sure = 0.0
	baslik_a = 1.0 if title != "" else 0.0

func _exit_tree() -> void:
	baslik_a = 0.0

func _process(delta: float) -> void:
	_t += delta
	baslik_a = 1.0 - smoothstep(title_sure * 0.53, title_sure, _t) if title != "" else 0.0
	_uyari_t += delta
	_gorev_t += delta
	_bilmece_a = move_toward(_bilmece_a, 1.0 if _bilmece_acik else 0.0, delta * 4.0)
	# hata ayıklama: -- --shot=D:/yol.png  verilirse 2 sn sonra (ya da --shot_at=sn) tek ekran görüntüsü alıp çıkar
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot_at="):
			_shot_at = float(a.substr(10))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot=") and _t > _shot_at and _t - delta <= _shot_at:
			get_viewport().get_texture().get_image().save_png(a.substr(7))
			get_tree().quit()
	if _player == null:
		_boss = get_tree().get_first_node_in_group("boss") != null
		_player = get_tree().get_first_node_in_group("player")
		if _player:
			_player.finished_level.connect(func(): _done_t = 0.0)
	if _player:
		_heat_vis = lerpf(_heat_vis, _player.heat, 1.0 - exp(-10.0 * delta))
		_liq_a = move_toward(_liq_a, 1.0 if _player.form != Creature.Form.SOLID else 0.0, delta * 4.0)
	# kontroller ilk saniyelerde görünür, sonra çekilir (Esc menüsünde de yazıyor)
	_kontrol_a = move_toward(_kontrol_a, 1.0 if _t < 10.0 else 0.0, delta * 0.6)
	if _done_t >= 0.0:
		_done_t += delta
		if next_title == "" and _done_t > 1.0:
			if Oyun.tus("restart"):
				Oyun.git(get_tree().current_scene.scene_file_path, 0.6)
			elif Oyun.tus("ui_accept"):
				Oyun.git(Oyun.MENU, 0.8)
	queue_redraw()

## Sonraki bölüme yükselerek mi geçiliyor (karanlığa kararma), yoksa bölüm sonu kartı mı?
func _gecis() -> bool:
	return next_title != "" and _player != null and _player.ascending

func _yazi(font: Font, p: Vector2, s: String, boy: int, c: Color, hiza := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	# okunurluk: koyu kontur + gölge, parlak sahnede bile seçilsin
	draw_string_outline(font, p + Vector2(0, 2), s, hiza, w, boy, 6, Color(0, 0, 0, 0.5 * c.a))
	draw_string_outline(font, p, s, hiza, w, boy, 4, Color(0, 0, 0, 0.8 * c.a))
	draw_string(font, p, s, hiza, w, boy, c)

var _ogret_izin := {}
## Alttaki kontrol satırı da öğreticidir: her tuş grubu en çok iki yerde gösterilir.
func _ogret(konu: String) -> bool:
	if not _ogret_izin.has(konu):
		_ogret_izin[konu] = Oyun.ogret_izin(konu, Oyun.ogret_kaynak(self))
	return _ogret_izin[konu]

func _draw() -> void:
	var f_ince := Pal.font(400)
	var f_orta := Pal.font(600, 1)
	var f_kalin := Pal.font(700, 2)
	var sz := size
	# final şalteri / dönüşüm: oyuncu kilitliyken arayüz susar, sahne konuşur
	var sus: bool = _player != null and _player.kilitli
	if _player and _done_t < 0.0 and not sus:
		_draw_hal(f_orta, f_ince)
		if not Pal.ters:
			_draw_damla(f_orta)
	if _kontrol_a > 0.01 and not sus:
		var kontrol := []
		if _ogret("kontrol"):
			kontrol = [["A D", "yürü"], ["Boşluk", "zıpla"], ["E", "kullan"], ["R", "son noktaya dön"]]
		if _boss and _ogret("nisan"):
			kontrol.append(["F basılı", "nişan"])
			kontrol.append(["W S / fare", "açı"])
		elif not _boss and Oyun.cephane > 0 and not Pal.ters and _ogret("firlat"):
			kontrol.append(["F", "damla fırlat"])
		elif _player and _player.gaz_kontrol and _ogret("gaz_kontrol"):
			kontrol.append(["W S", "gazken yüksel, alçal"])
		Arayuz.ipuclari(self, Vector2(34, sz.y - 30), kontrol, _kontrol_a, 16)

	# görev satırı: üst ortada; yeni gelince parlak, sonra sönükleşir
	if _gorev != "" and not sus and _done_t < 0.0 and _t > title_sure:
		var ga := clampf(_gorev_t / 0.4, 0.0, 1.0)
		var gv := lerpf(1.5, 0.85, smoothstep(3.0, 6.0, _gorev_t))
		var gw := f_orta.get_string_size(_gorev, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		Arayuz.serit(self, Rect2(sz.x * 0.5 - gw * 0.8, 19, gw * 1.6, 34), Color(0, 0, 0, 0.6 * ga))
		Arayuz.serit(self, Rect2(sz.x * 0.5 - gw * 0.5 * ga, 53, gw * ga, 1), Pal.g(gv * 0.6, ga))
		_yazi(f_orta, Vector2(0, 42), _gorev, 17, Pal.g(gv, ga), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	if _bilmece_a > 0.01:
		_draw_bilmece(f_kalin, f_ince)

	# uyarı şeridi
	if parkur_kalan >= 0.0:
		_draw_parkur()
	if _uyari != "" and _uyari_t < _uyari_sure:
		var a := clampf(_uyari_t / 0.12, 0.0, 1.0) * clampf((_uyari_sure - _uyari_t) / 0.4, 0.0, 1.0)
		var nab := 0.75 + 0.25 * absf(sin(_uyari_t * 9.0))
		var y := sz.y * 0.2
		var ac := 1.0 - pow(1.0 - clampf(_uyari_t / 0.25, 0.0, 1.0), 3.0)   # bant ortadan açılır
		Arayuz.serit(self, Rect2(sz.x * (0.5 - 0.42 * ac), y - 35, sz.x * 0.84 * ac, 52), Color(0, 0, 0, 0.72 * a))
		for ky: float in [y - 35.0, y + 16.0]:
			Arayuz.serit(self, Rect2(sz.x * (0.5 - 0.26 * ac), ky, sz.x * 0.52 * ac, 1.5), Pal.g(1.3, 0.8 * a))
		_yazi(f_kalin, Vector2(0, y), _uyari, 26, Pal.g(1.5 * nab, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)

	# açılış başlığı
	if _t < title_sure:
		var a := clampf(_t / 0.8, 0.0, 1.0) * (1.0 - smoothstep(title_sure * 0.53, title_sure, _t))
		_yazi(Pal.font(700, 8), Vector2(0, sz.y * 0.42), title, 52, Pal.g(1.4, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_yazi(f_ince, Vector2(0, sz.y * 0.42 + 46), subtitle, 26, Pal.g(1.15, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		if title != "":
			var cg := 340.0 * smoothstep(0.2, 1.4, _t)
			Arayuz.serit(self, Rect2(sz.x * 0.5 - cg * 0.5, sz.y * 0.42 + 15, cg, 1.5), Pal.g(1.1, 0.8 * a))

	if _done_t >= 0.0 and _gecis():
		# yükseliş: önce bir an ışıkta izle, sonra karanlığa karar
		var b := smoothstep(1.0, 2.6, _done_t)
		draw_rect(Rect2(Vector2.ZERO, sz), Pal.g(0.0, b))
		var ta := smoothstep(2.2, 2.8, _done_t)
		_yazi(Pal.font(700, 8), Vector2(0, sz.y * 0.47), next_title, 32, Pal.g(1.3, ta), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_bolum_damlalari(sz.y * 0.47 + 44, ta)
	elif _done_t >= 0.0:
		var a := smoothstep(0.0, 1.4, _done_t)
		draw_rect(Rect2(Vector2.ZERO, sz), Pal.g(0.0, 0.75 * a))
		_yazi(Pal.font(700, 4), Vector2(0, sz.y * 0.45), end_title, 42, Pal.g(1.5, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_yazi(f_ince, Vector2(0, sz.y * 0.45 + 40), end_sub, 21, Pal.g(1.1, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_bolum_damlalari(sz.y * 0.45 + 82, a)
		Arayuz.ipuclari(self, Vector2(sz.x * 0.5, sz.y * 0.45 + 140), [["R", "tekrar oyna"], ["Enter", "ana menü"]], smoothstep(1.0, 1.6, _done_t), 16, 0.5)

## Biten bölümde kaç damla toplandı: "3/7" yuvaları, ortalı.
func _bolum_damlalari(y: float, a: float) -> void:
	if _bolum_durum == "" or a <= 0.01:
		return
	var w := int(_bolum_durum.get_slice("/", 1)) * 7.0 * 3.4
	Arayuz.damlalar(self, Vector2(size.x * 0.5 - w * 0.5 + 5.0, y), _bolum_durum, _t, a, 7.0)

## Taş yazıt: ekranın altında açılan bilmece levhası.
func _draw_bilmece(f_bas: Font, f: Font) -> void:
	var a := _bilmece_a
	var w := minf(size.x * 0.62, 820.0)
	var yuk := f.get_multiline_string_size(_bilmece[1], HORIZONTAL_ALIGNMENT_CENTER, w - 60.0, 21).y
	var r := Rect2(Vector2((size.x - w) * 0.5, size.y - yuk - 150.0 + 20.0 * (1.0 - a)), Vector2(w, yuk + 78.0))
	Arayuz.kutu(self, r, Color(0.02, 0.02, 0.025, 0.9 * a))
	Arayuz.kenar(self, r, Pal.g(0.55, a))
	draw_string(f_bas, r.position + Vector2(0, 32), _bilmece[0], HORIZONTAL_ALIGNMENT_CENTER, w, 17, Pal.g(1.3, a))
	draw_multiline_string(f, r.position + Vector2(30, 62), _bilmece[1], HORIZONTAL_ALIGNMENT_CENTER, w - 60.0, 21, -1, Pal.g(1.1, a))

## Sol üst: hâlin simgesi, çevresinde halka. Katıyken halka ısıdır (dolunca erirsin); sıvı/gazken kalan süre.
func _draw_hal(f_orta: Font, f_ince: Font) -> void:
	var p := _player
	if Pal.ters:
		_draw_ak(f_orta, f_ince)
		return
	var gas := p.form == Creature.Form.GAS
	var liq := p.form == Creature.Form.LIQUID
	var m := Vector2(58, 54)
	var oran := _heat_vis
	if liq:
		oran = clampf(p.liquid_left / p.liquid_duration, 0.0, 1.0)
	elif gas:
		oran = clampf(p.gas_left / p.gas_duration, 0.0, 1.0)
	if p.form != _hal_eski:
		if _hal_eski >= 0:
			_hal_nabiz = 1.0
		_hal_eski = p.form
	_hal_nabiz = move_toward(_hal_nabiz, 0.0, get_process_delta_time() * 2.2)
	var tehlike := not liq and not gas and p.in_light
	var titre := 0.5 + 0.5 * sin(_t * (6.0 + 12.0 * oran)) if tehlike else 0.0
	Ciz.daire(self, m, 27.0, Color(0, 0, 0, 0.62))
	Ciz.yay(self, m, 22.0, 0.0, TAU, 32, Pal.g(0.22, 0.95), 4.0)
	if oran > 0.01:
		Ciz.yay(self, m, 22.0, -PI * 0.5, -PI * 0.5 + TAU * minf(oran, 0.999), 8 + int(32 * oran), Pal.g(0.85 + 0.7 * oran + 0.5 * titre), 4.0)
	if _hal_nabiz > 0.0:   # hâl değişti: halka açılır
		Ciz.yay(self, m, 24.0 + 22.0 * (1.0 - _hal_nabiz), 0.0, TAU, 32, Pal.g(1.3, _hal_nabiz * 0.8), 2.0)
	if p.serin > 0.0 and not liq and not gas:   # döküm kalıbından kalan serinlik: dışta ince beyaz halka
		Ciz.yay(self, m, 28.5, -PI * 0.5, -PI * 0.5 + TAU * clampf(p.serin / 4.0, 0.0, 0.999), 40, Pal.g(1.1, 0.9), 2.0)
	_hal_simge(m + Vector2(0, titre * 1.0), p.form)
	var o := Vector2(98, 51)
	# kısa, ne olduğunu söyleyen tek satır
	var not_ := ""
	var vurgu := false
	if gas:
		not_ = "Işık seni yükseltiyor" if p.in_light else "Karanlıkta katılaşacaksın  %.1f" % maxf(p.gas_left, 0.0)
	elif liq:
		if p.in_light:
			not_ = "Buharlaşıyorsun"
			vurgu = true
		elif p.sicakta:
			not_ = "Oda çok sıcak"
			vurgu = true
		else:
			not_ = "Katılaşmana  %.1f sn" % maxf(p.liquid_left, 0.0)
	elif p.in_light:
		not_ = "Işıktasın, eriyorsun"
		vurgu = true
	elif p.serin > 0.0 and p.sicakta:
		not_ = "Döküm soğuyor  %.1f sn" % p.serin
	elif p.sicakta:
		not_ = "Oda çok sıcak, eriyorsun"
		vurgu = true
	elif _heat_vis > 0.05:
		not_ = "Soğuyorsun"
	_yazi(f_orta, o if not_ != "" else Vector2(98, 61), "GAZ" if gas else ("SIVI" if liq else "KATI"), 20, Pal.g(1.4))
	if not_ != "":
		var c := Pal.g(1.2 + 0.5 * absf(sin(_t * 6.0)) if vurgu else 1.05)
		_yazi(f_ince, o + Vector2(0, 24), not_, 16, c)

## Hâl simgesi: katı gövde, yayılmış su birikintisi, dağılan duman. Üçünde de Katran'ın gözleri durur.
func _hal_simge(m: Vector2, hal: int) -> void:
	var c := Pal.g(0.92)
	var goz := m
	match hal:
		Creature.Form.LIQUID:
			var y := m.y + 5.0 + sin(_t * 3.0) * 0.6
			Arayuz.kutu(self, Rect2(m.x - 15, y - 5, 30, 10 ), c)
			Ciz.daire(self, Vector2(m.x - 3, y - 3), 7.0, c)
			Ciz.daire(self, Vector2(m.x + 5 + sin(_t * 2.0) * 2.0, y - 13 - 2.0 * sin(_t * 2.6)), 2.0, c)
			goz = Vector2(m.x - 3, y - 3)
		Creature.Form.GAS:
			for i in 5:
				var a := TAU * i / 5.0 + _t * 0.5
				Ciz.daire(self, m + Vector2(cos(a) * 8.0, sin(a) * 5.0), 6.0 + sin(_t * 2.0 + i), Pal.g(0.85, 0.45))
			goz = m
		_:
			Arayuz.kutu(self, Rect2(m.x - 9, m.y - 4, 18, 17), c)
			Ciz.daire(self, m + Vector2(0, -4), 9.0, c)
			goz = m + Vector2(1, -4)
	var kirp := 0.15 if fmod(_t, 3.7) < 0.12 else 1.0
	for yon: float in [-1.0, 1.0]:
		draw_rect(Rect2(goz.x + yon * 3.4 - 1.2, goz.y - 2.2 * kirp, 2.4, 4.4 * kirp), Pal.g(0.01))

## Önsöz (Ak): ışıkta sıcak, karanlıkta donma. Çubuk = kalan sıcaklık.
func _draw_ak(f_orta: Font, f_ince: Font) -> void:
	var p := _player
	var o := Vector2(36, 44)
	# önsöz yazısız: yalnız sıcaklık çubuğu (donma gövdede kırağı ve titremeyle görünür)
	var bar := Rect2(o + Vector2(0, 12), Vector2(180, 5))
	draw_rect(bar, Pal.g(0.15, 0.9))
	var oran := 1.0 - _heat_vis
	if oran > 0.002:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * oran, bar.size.y)), Pal.g(0.8 + oran * 0.9))

## Sağ üst: elde kaç renk damlası var. Yeni damla gelince bir an büyür, altında bu bölümün yuvaları belirir.
func _draw_damla(f: Font) -> void:
	var n := Oyun.cephane
	if n != _damla_eski:
		if _damla_eski >= 0 and n > _damla_eski:
			_damla_nabiz = 1.0
			_durum_t = 0.0
		_damla_eski = n
		_bolum_durum = Oyun.damla_durumu(get_tree().current_scene.scene_file_path)
	var dt := get_process_delta_time()
	_durum_t += dt
	_damla_nabiz = move_toward(_damla_nabiz, 0.0, dt * 1.8)
	if n <= 0 and _damla_nabiz <= 0.0 and not _boss:
		return
	var yazi := "× %d" % n
	var w := f.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 52.0
	var r := Rect2(size.x - 34.0 - w, 24, w, 36)
	Arayuz.kutu(self, r, Color(0, 0, 0, 0.6))
	Arayuz.kenar(self, r, Pal.g(0.3 + 0.8 * _damla_nabiz))
	RenkDamlasi.ciz_damla(self, Vector2(r.position.x + 20, 42), 8.5 * (1.0 + 0.5 * _damla_nabiz), _t, 1.0, -1, false)
	draw_string(f, Vector2(r.position.x + 38, 50), yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Pal.g(1.2 + _damla_nabiz))
	var da := clampf(_durum_t / 0.25, 0.0, 1.0) * clampf((3.5 - _durum_t) / 0.6, 0.0, 1.0)
	if da > 0.01 and _bolum_durum != "":
		var dw := int(_bolum_durum.get_slice("/", 1)) * 6.0 * 3.4
		Arayuz.kutu(self, Rect2(r.end.x - dw - 14.0, 68, dw + 14.0, 28), Color(0, 0, 0, 0.6 * da))
		Arayuz.damlalar(self, Vector2(r.end.x - dw - 3.0, 81), _bolum_durum, _t, da, 6.0)


## Zamana karşı parkur: üst ortada büyük sayaç ve azalan çizgi. Son 3 saniyede nabız atar.
func _draw_parkur() -> void:
	var sz := size
	var k := clampf(parkur_kalan / maxf(parkur_sure, 0.1), 0.0, 1.0)
	var son := parkur_kalan < 3.0
	var nab := 0.5 + 0.5 * absf(sin(_t * 8.0)) if son else 1.0
	var f := Pal.font(800, 2)
	var yz := "%.1f" % parkur_kalan
	var boy := 44 if not son else int(44 + 6 * nab)
	var w := f.get_string_size(yz, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var p := Vector2(sz.x * 0.5 - w * 0.5, 92)
	draw_string_outline(f, p, yz, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 8, Color(0, 0, 0, 0.75))
	draw_string(f, p, yz, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Pal.g(1.0 + 0.6 * nab if son else 1.3))
	var cw := 260.0
	var cr := Rect2(sz.x * 0.5 - cw * 0.5, 104, cw, 4)
	draw_rect(cr.grow(2.0), Color(0, 0, 0, 0.6))
	draw_rect(cr, Pal.g(0.22, 0.95))
	draw_rect(Rect2(cr.position, Vector2(cw * k, 4)), Pal.g(0.9 + 0.6 * k))
