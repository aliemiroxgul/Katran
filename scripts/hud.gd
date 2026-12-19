extends Control
class_name Hud
## Ekran üstü: hâl (katı / sıvı / gaz), ısı çubuğu, uyarı şeridi, kontroller, başlık ve bölüm sonu.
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
var _liq_a := 0.0
var _shot_at := 2.0
var _kontrol_a := 1.0
var _damla_eski := -1
var _boss := false   # finalde F ipucu ve damla sayacı hep görünür
var _damla_nabiz := 0.0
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
			if Input.is_action_just_pressed("restart"):
				Oyun.git(get_tree().current_scene.scene_file_path, 0.6)
			elif Input.is_action_just_pressed("ui_accept"):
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
		var kontrol := "A D  yürü      Boşluk  zıpla      E  kullan      R  son noktaya dön"
		if _boss:
			kontrol += "      F  damla fırlat"
		elif _player and _player.gaz_kontrol:
			kontrol += "      W S  gazken yüksel, alçal"
		_yazi(f_ince, Vector2(36, sz.y - 30), kontrol, 17, Pal.g(1.0, _kontrol_a))

	# görev satırı: üst ortada; yeni gelince parlak, sonra sönükleşir
	if _gorev != "" and not sus and _done_t < 0.0 and _t > title_sure:
		var ga := clampf(_gorev_t / 0.4, 0.0, 1.0)
		var gv := lerpf(1.5, 0.85, smoothstep(3.0, 6.0, _gorev_t))
		_yazi(f_orta, Vector2(0, 42), _gorev, 17, Pal.g(gv, ga), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	if _bilmece_a > 0.01:
		_draw_bilmece(f_kalin, f_ince)

	# uyarı şeridi
	if _uyari != "" and _uyari_t < _uyari_sure:
		var a := clampf(_uyari_t / 0.12, 0.0, 1.0) * clampf((_uyari_sure - _uyari_t) / 0.4, 0.0, 1.0)
		var nab := 0.75 + 0.25 * absf(sin(_uyari_t * 9.0))
		var y := sz.y * 0.2
		draw_rect(Rect2(0, y - 34, sz.x, 50), Color(0, 0, 0, 0.45 * a))
		draw_line(Vector2(sz.x * 0.3, y - 34), Vector2(sz.x * 0.7, y - 34), Pal.g(1.2, 0.5 * a), 1.0)
		draw_line(Vector2(sz.x * 0.3, y + 16), Vector2(sz.x * 0.7, y + 16), Pal.g(1.2, 0.5 * a), 1.0)
		_yazi(f_kalin, Vector2(0, y), _uyari, 26, Pal.g(1.5 * nab, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)

	# açılış başlığı
	if _t < title_sure:
		var a := clampf(_t / 0.8, 0.0, 1.0) * (1.0 - smoothstep(title_sure * 0.53, title_sure, _t))
		_yazi(Pal.font(700, 8), Vector2(0, sz.y * 0.42), title, 52, Pal.g(1.4, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_yazi(f_ince, Vector2(0, sz.y * 0.42 + 38), subtitle, 26, Pal.g(1.15, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)

	if _done_t >= 0.0 and _gecis():
		# yükseliş: önce bir an ışıkta izle, sonra karanlığa karar
		var b := smoothstep(1.0, 2.6, _done_t)
		draw_rect(Rect2(Vector2.ZERO, sz), Pal.g(0.0, b))
		var ta := smoothstep(2.2, 2.8, _done_t)
		_yazi(Pal.font(700, 8), Vector2(0, sz.y * 0.47), next_title, 32, Pal.g(1.3, ta), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
	elif _done_t >= 0.0:
		var a := smoothstep(0.0, 1.4, _done_t)
		draw_rect(Rect2(Vector2.ZERO, sz), Pal.g(0.0, 0.75 * a))
		_yazi(Pal.font(700, 4), Vector2(0, sz.y * 0.45), end_title, 42, Pal.g(1.5, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)
		_yazi(f_ince, Vector2(0, sz.y * 0.45 + 40), end_sub, 21, Pal.g(1.1, a), HORIZONTAL_ALIGNMENT_CENTER, sz.x)

## Taş yazıt: ekranın altında açılan bilmece levhası.
func _draw_bilmece(f_bas: Font, f: Font) -> void:
	var a := _bilmece_a
	var w := minf(size.x * 0.62, 820.0)
	var yuk := f.get_multiline_string_size(_bilmece[1], HORIZONTAL_ALIGNMENT_CENTER, w - 60.0, 21).y
	var r := Rect2(Vector2((size.x - w) * 0.5, size.y - yuk - 150.0 + 20.0 * (1.0 - a)), Vector2(w, yuk + 78.0))
	draw_rect(r, Color(0.02, 0.02, 0.025, 0.88 * a))
	draw_rect(r, Pal.g(0.5, a), false, 1.5)
	draw_string(f_bas, r.position + Vector2(0, 32), _bilmece[0], HORIZONTAL_ALIGNMENT_CENTER, w, 17, Pal.g(1.3, a))
	draw_multiline_string(f, r.position + Vector2(30, 62), _bilmece[1], HORIZONTAL_ALIGNMENT_CENTER, w - 60.0, 21, -1, Pal.g(1.1, a))

## Sol üst: hâl adı + tek çubuk. Katıyken çubuk ısıdır; sıvı/gazken kalan süre.
func _draw_hal(f_orta: Font, f_ince: Font) -> void:
	var p := _player
	var o := Vector2(36, 44)
	if Pal.ters:
		_draw_ak(f_orta, f_ince)
		return
	var gas := p.form == Creature.Form.GAS
	var liq := p.form == Creature.Form.LIQUID
	var ad := "GAZ" if gas else ("SIVI" if liq else "KATI")
	_yazi(f_orta, o, ad, 20, Pal.g(1.4))
	var bar := Rect2(o + Vector2(0, 12), Vector2(180, 5))
	draw_rect(bar.grow(2.0), Color(0, 0, 0, 0.6))
	draw_rect(bar, Pal.g(0.22, 0.95))
	var oran := _heat_vis
	if liq:
		oran = clampf(p.liquid_left / p.liquid_duration, 0.0, 1.0)
	elif gas:
		oran = clampf(p.gas_left / p.gas_duration, 0.0, 1.0)
	if oran > 0.002:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * oran, bar.size.y)), Pal.g(0.8 + oran * 0.9))
	if p.serin > 0.0 and not liq and not gas:
		var sb := Rect2(bar.position + Vector2(0, 9), Vector2(bar.size.x * clampf(p.serin / 4.0, 0.0, 1.0), 3))
		draw_rect(sb, Color(0.75, 0.92, 1.2, 0.9))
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
			not_ = "Oda çok sıcak: soğutucuya git"
			vurgu = true
		else:
			not_ = "Katılaşmana  %.1f sn" % maxf(p.liquid_left, 0.0)
	elif p.in_light:
		not_ = "Işıktasın, eriyorsun"
		vurgu = true
	elif p.serin > 0.0 and p.sicakta:
		not_ = "Serinlik  %.1f sn" % p.serin
	elif p.sicakta:
		not_ = "Oda çok sıcak, eriyorsun"
		vurgu = true
	elif _heat_vis > 0.05:
		not_ = "Soğuyorsun"
	if not_ != "":
		var c := Pal.g(1.2 + 0.5 * absf(sin(_t * 6.0)) if vurgu else 1.05)
		_yazi(f_ince, o + Vector2(0, 42), not_, 17, c)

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

## Sağ üst: elde kaç renk damlası var. Yeni damla gelince bir an büyür.
func _draw_damla(f: Font) -> void:
	var n := Oyun.cephane
	if n != _damla_eski:
		if _damla_eski >= 0 and n > _damla_eski:
			_damla_nabiz = 1.0
		_damla_eski = n
	_damla_nabiz = move_toward(_damla_nabiz, 0.0, get_process_delta_time() * 1.8)
	if n <= 0 and _damla_nabiz <= 0.0 and not _boss:
		return
	var sz := size
	var c := Vector2(sz.x - 92, 40)
	RenkDamlasi.ciz_damla(self, c, 9.0 * (1.0 + 0.5 * _damla_nabiz), _t, 1.0)
	_yazi(f, c + Vector2(20, 8), "× %d" % n, 22, Pal.g(1.3 + _damla_nabiz))
