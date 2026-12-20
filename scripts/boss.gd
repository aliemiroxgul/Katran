extends Node2D
class_name Boss
## Final: Ak ve renk söndürme makinesi (fenerin tepesindeki oda).
##
## Makinenin üstünde dünyanın çalınmış renklerini tutan üç cam depo var. Katran topladığı renk
## damlalarını (Oyun.cephane) depolara fırlatır. Hedef kilidi yok: NİŞANI OYUNCU AYARLAR.
##   F (ya da sol tık / kolda B) basılı: nişan modu. Katran yerinde durur (ışığa açıktır).
##   W/S (↑/↓, sol çubuk) ya da fare: atış açısı. A/D: yön. Güç çubuğu kendiliğinden dolup boşalır.
##   Tuşu bırakınca damla o açı ve güçle çıkar. Atış yolunun yalnız başı gösterilir (`onizleme`).
## Her depo `depo_can` damlada kırılır. Depoların zırh KAPAKLARI var: belli aralıklarla iner
## (inmeden önce kenarları yanıp söner), Katran makineye çok yaklaşınca (`yakin_mesafe`) hepsi iner.
## Kapağa çarpan damla boşa gider.
## ANA TEHLİKE AK: gerilip Katran'ın durduğu yere renkli boya topu atar (ak_top.gd). Düşeceği yer yerde
## işaretlenir; yürüyerek, zıplayarak ya da kasa/platform altına girerek kaçılır. İki isabet üst üste eritir.
## Makine ampul güveleri (ampul_guve.gd, `top_atar`) salar: ışıkları yoktur, renksiz top atarlar. Boyanan
## güve düşer ve bir damla bırakır. Kırılan her depoda Ak daha çok top atar, kapaklar biraz uzun kapalı
## kalır, güç çubuğu biraz hızlanır, önizleme kısalır, tavan lambaları devreye girer.
## Üçü de kırılınca makine patlar, renkler taşar ve "son" ara sahnesi oynar.
## Elde damla kalmazsa odanın gölgeli köşelerinde yeni damlalar belirir (sıkışıp kalınmaz).
##
## Tavandaki çakan lambalar (`flas_paths`) gerçek lambalardır (lamp.gd): ilk depo kırılınca başlarlar.
## Mercekteki projektör (`isin_path`) kapalıdır. Eriyen Katran sıvıyken fırlatamaz.

@export var isin_path: NodePath
@export var flas_paths: Array[NodePath] = []
## Makinenin gövdesi (yerel): sol üst köşe ve boyut. Depolar üst yüzeye oturur.
@export var govde := Rect2(-350, -258, 700, 258)
## Depoların gövde üstündeki x konumları (yerel).
@export var depo_x := PackedFloat32Array([-13.0, 103.0, 221.0])
@export var depo_boy := Vector2(60, 155)
@export var depo_can := 3
## Katran makinenin sol kenarına bu kadar yaklaşırsa kapaklar iner (yatay, piksel).
@export var yakin_mesafe := 150.0
## Güvelerin dolandığı yerler (dünya). Boşsa odanın üst yarısından seçilir.
@export var guve_yerler := PackedVector2Array()
## Ak'ın durduğu yer (yerel).
@export var ak_yeri := Vector2(300, -236)
## Damlaların yeniden belirdiği yerler (dünya).
@export var yedek_yerler := PackedVector2Array()

const RENK := [Color(1.9, 0.32, 0.28), Color(0.4, 1.75, 0.45), Color(0.35, 0.75, 2.0)]
const LAF_VURUS := ["Iska geç!", "O damlalar sana yetmez!", "Gölgende kal, katran!", "Işığım seni eritecek!"]
const LAF_KIRIK := ["Hayır! Depom!", "Ne yaptığını sanıyorsun?!", "Son depoya dokunma!"]
const LAF_KAPAK := ["Kapak kapalı, katran!", "Çelik bu, cam değil!", "Boşuna uğraşma!"]
const LAF_ISABET := ["Tam isabet!", "Renklerini geri al!", "Nasıl, beğendin mi?"]

const Top := preload("res://scripts/ak_top.gd")
## Ak'ın topları, evreye göre: iki atış dizisi arası (sn) ve dizideki top sayısı.
const TOP_ARA := [2.8, 2.8, 2.6]
const TOP_ADET := [1, 2, 3]
const TOP_KUR := 0.7      # gerilme süresi: atıştan önceki işaret
const TOP_SERI := 0.6     # dizideki toplar arası
const TOP_SURE := 1.8    # topun havada kaldığı süre (kaçma payı)

## Nişan: atış hızı aralığı (px/sn), açı sınırları (yataydan yukarı, derece), W/S ile dönüş hızı.
const HIZ_MIN := 380.0
const HIZ_MAX := 1300.0
const ACI_MIN := 4.0
const ACI_MAX := 86.0
const ACI_HIZ := 62.0
## Evreye göre (kırılan depo sayısı): güç çubuğunun bir tam dolup boşalma süresi, atış yolunun
## gösterilen kısmı (sn), kapakların açık/kapalı süreleri, aynı anda uçan güve, yeni güve gecikmesi.
const GUC_DONGU := [2.6, 2.3, 2.0]
const ONIZLEME := [0.95, 0.8, 0.65]
const KAPAK_ACIK := [6.0, 5.2, 4.4]
const KAPAK_KAPALI := [1.2, 1.5, 1.8]
const GUVE_EN := [1, 1, 2]
const GUVE_ARA := [10.0, 9.0, 8.0]
const YEDEK_ARA := 5.0

var _depolar: Array = []     # {x, can, renk, sarsinti, kirildi_t, kapak (0 açık..1 kapalı)}
var _mermiler: Array = []    # {p, v, renk, hedef}
var _sicrama: Array = []     # {p, v, renk, l}
var _lekeler: Array = []     # yere sinen renk: {p, r, renk}
var _player: Creature
var _t := 0.0
var _evre := 0
var _bitti := -1.0
var _laf := ""
var _laf_t := 0.0
var _ak_sars := 0.0
var _yedek_t := 0.0
var _fon: CanvasLayer
var _dalga: Control
var _dalga_t := -1.0
var _ak: Sprite2D
var _ak_olcek := 1.0
var _hazir: Dictionary = {}   # elde bekleyen atış: {t, birak, v, yukari, no}
var _nisan: Dictionary = {}   # nişan modu: {t, guc}
var _aci := 40.0              # son kullanılan açı (derece); bir sonraki nişan buradan başlar
var _fare := false            # nişan fareyle mi ayarlanıyor
var _kapak_t := 0.0
var _yakin := false
var _yakin_uyari := 0.0
var _guveler: Array = []
var _guve_t := 9.0
var _top_t := 3.5             # bir sonraki atış dizisine kalan süre
var _top_kur := -1.0          # gerilmeden beri geçen süre (-1: atmıyor)
var _top_atilan := 0
var _top_son := 99.0          # son atıştan beri (Ak'ın bırakma karesi için)
var _ilk_nisan := true
var _kamera: Camera2D
var _zoom0 := Vector2.ONE
## Nişandayken kamera bu kadar uzaklaşır: depolar ve Katran birlikte görünsün.
const NISAN_ZOOM := 0.72

func _ready() -> void:
	add_to_group("boss")
	z_index = 1
	BoyaAtici.girdi_kur()
	_nisan_girdi_kur()

	for i in depo_x.size():
		_depolar.append({"x": depo_x[i], "can": depo_can, "renk": RENK[i % RENK.size()], "sarsinti": 0.0, "kirildi_t": -1.0, "kapak": 0.0})
	# Ak: Katran'ın karesi, negatif shader'la (önsözdeki Ak ile aynı)
	_ak = Sprite2D.new()
	var tx := Pal.tex("kare/bekleme_0")
	if tx:
		_ak.texture = tx
		_ak.scale = Vector2.ONE * (78.0 / tx.get_height())
		_ak_olcek = 78.0 / tx.get_height() / float(Creature.ART_SCALE["bekleme"])
		_ak.offset = Vector2(0, -tx.get_height() * 0.5)
		_ak.flip_h = true
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/katran.gdshader")
		m.set_shader_parameter("ak", 1.0)
		_ak.material = m
	_ak.position = ak_yeri
	_ak.z_index = 2
	add_child(_ak)
	# patlama dalgası ekran üstünde çizilir
	_fon = CanvasLayer.new()
	_fon.layer = 20
	add_child(_fon)
	_dalga = Control.new()
	_dalga.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dalga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dalga.draw.connect(_dalga_ciz)
	_fon.add_child(_dalga)
	_evre_uygula()
	_soyle("Gel bakalım, katran!", 3.0)

## Nişan açısı için eylemler: W/S, ↑/↓, sol çubuk dikey. (W ve ↑ zıplamadır ama nişandayken zıplanmaz.)
static func _nisan_girdi_kur() -> void:
	var tablo := {"nisan_yukari": [[KEY_W, KEY_UP], -1.0], "nisan_asagi": [[KEY_S, KEY_DOWN], 1.0]}
	for ad in tablo:
		if InputMap.has_action(ad):
			continue
		InputMap.add_action(ad, 0.3)
		for k in tablo[ad][0]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(ad, ev)
		var jm := InputEventJoypadMotion.new()
		jm.axis = JOY_AXIS_LEFT_Y
		jm.axis_value = tablo[ad][1]
		jm.device = -1
		InputMap.action_add_event(ad, jm)

func _input(e: InputEvent) -> void:
	if _nisan.is_empty():
		return
	if e is InputEventMouseMotion:
		_fare = true
	elif e is InputEventKey or e is InputEventJoypadMotion:
		if e.is_action("nisan_yukari") or e.is_action("nisan_asagi"):
			_fare = false

func _depo_rect(d: Dictionary) -> Rect2:
	return Rect2(Vector2(d["x"] - depo_boy.x * 0.5, govde.position.y - depo_boy.y), depo_boy)

func _depo_merkez(d: Dictionary) -> Vector2:
	return to_global(_depo_rect(d).get_center())

func _soyle(s: String, sure := 2.2) -> void:
	_laf = s
	_laf_t = sure

# ------------------------------------------------------------------ akış

func _process(delta: float) -> void:
	_t += delta
	_laf_t -= delta
	_ak_sars = move_toward(_ak_sars, 0.0, delta * 3.0)
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _bitti < 0.0 and _player and _nisan.is_empty() and _hazir.is_empty() and Oyun.tus("firlat"):
		_nisan_basla()
	if not _nisan.is_empty():
		_nisan_guncelle(delta)
	if not _hazir.is_empty():
		_hazir["t"] += delta
		if _player == null or _player.form != Creature.Form.SOLID or _bitti >= 0.0:
			_hazir = {}
			Oyun.damla_ekle(1)
		elif _hazir["t"] >= _hazir["birak"]:
			_birak()
	_mermi_guncelle(delta)
	_yedek(delta)
	_kapak_guncelle(delta)
	_guve_guncelle(delta)
	_ak_top_guncelle(delta)
	_kamera_guncelle(delta)
	for d in _depolar:
		d["sarsinti"] = move_toward(d["sarsinti"], 0.0, delta * 3.0)
		if d["kirildi_t"] >= 0.0:
			d["kirildi_t"] += delta
	for s in _sicrama:
		s["v"] = s["v"] + Vector2(0, 900.0 * delta)
		s["p"] = s["p"] + s["v"] * delta
		s["l"] -= delta
	_sicrama = _sicrama.filter(func(s): return s["l"] > 0.0)
	# Ak: hafif nefes + öfkede titreme; oyuncuya döner
	if _ak:
		_ak.position = ak_yeri + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 4.0 * _ak_sars + Vector2(0, sin(_t * 2.0) * 1.5)
		if _player:
			_ak.flip_h = _player.global_position.x < global_position.x + ak_yeri.x
		if _bitti >= 0.0:
			_ak.modulate.a = maxf(0.0, 1.0 - _bitti * 0.6)
		_ak_kare()
	if _bitti >= 0.0:
		_bitti += delta
		_dalga_t = _bitti
		if _bitti > 0.4 and _bitti - delta <= 0.4:
			for lp in flas_paths + [isin_path]:
				var l := get_node_or_null(lp)
				if l and l.has_method("set_power"):
					l.set_power(false)
		Pal.add_shake(3.0 * (1.0 - clampf(_bitti / 2.5, 0.0, 1.0)))
		if _bitti > 3.2 and _bitti - delta <= 3.2:
			Hikaye.bekleyen = "son"
			Hikaye.sonra = Oyun.MENU
			Oyun.git(Hikaye.SAHNE, 1.4, false)
	_dalga.queue_redraw()
	queue_redraw()

## Ak'ın karesi: boşta nefes alır (bekleme), top atarken gerilir, depo vurulunca irkilir, makine patlarken siner.
func _ak_kare() -> void:
	var ad := Pal.ak("bekleme", _t * 4.0)
	if _bitti >= 0.0:
		ad = Pal.ak("irkilme", 3)
	elif _top_son < 0.35 and Pal.tex("kare/firlat_2"):
		ad = Pal.ak("firlat", 2.0 + clampf((_top_son - 0.09) / 0.18, 0.0, 1.0))
	elif _top_kur >= 0.0 and Pal.tex("kare/firlat_0"):
		ad = Pal.ak("firlat", clampf(_top_kur / TOP_KUR * 2.0 - 0.5, 0.0, 1.5))
	elif _ak_sars > 0.12:
		ad = Pal.ak("irkilme", 2 if _ak_sars > 0.7 else (3 if _ak_sars > 0.4 else 1))
	var tx := Pal.tex("kare/" + ad)
	if tx == null or tx == _ak.texture:
		return
	_ak.texture = tx
	_ak.scale = Vector2.ONE * _ak_olcek * float(Creature.ART_SCALE[ad.get_slice("_", 0)])
	_ak.offset = Vector2(0, -tx.get_height() * 0.5)

# ------------------------------------------------------------------ nişan

func _nisan_basla() -> void:
	var p := _player
	if p.form != Creature.Form.SOLID or p.kilitli or p.finished:
		if p.form != Creature.Form.SOLID:
			Hud.uyar("ÖNCE KATILAŞ", 1.0)
		return
	if Oyun.cephane <= 0:
		Hud.uyar("DAMLAN KALMADI", 1.2)
		return
	if not p.is_on_floor():
		Hud.uyar("YERE BAS, SONRA NİŞAN AL", 1.0)
		return
	_nisan = {"t": 0.0, "guc": 0.0}
	_fare = false
	p.nisanda = true
	if _ilk_nisan:
		_ilk_nisan = false
		Oyun.ogret_uyar("nisan", "W/S  AÇI   ·   GÜÇ DOLARKEN BIRAK", 2.6)

func _nisan_bitir() -> void:
	_nisan = {}
	if _player and is_instance_valid(_player):
		_player.nisanda = false

func _nisan_guncelle(delta: float) -> void:
	var p := _player
	if p == null or not is_instance_valid(p) or _bitti >= 0.0 or p.form != Creature.Form.SOLID or p.kilitli or p.finished:
		_nisan_bitir()
		return
	_nisan["t"] += delta
	# yön: A/D ya da fare tarafı
	if Oyun.tus("move_left"):
		p.facing = -1.0
		_fare = false
	elif Oyun.tus("move_right"):
		p.facing = 1.0
		_fare = false
	if _fare:
		var d := get_global_mouse_position() - BoyaAtici.el_noktasi(p, _aci > 55.0)
		if absf(d.x) > 6.0:
			p.facing = signf(d.x)
		_aci = clampf(rad_to_deg(atan2(-d.y, maxf(absf(d.x), 1.0))), ACI_MIN, ACI_MAX)
	else:
		_aci = clampf(_aci + Input.get_axis("nisan_asagi", "nisan_yukari") * ACI_HIZ * delta, ACI_MIN, ACI_MAX)
	# güç: 0'dan başlar, dolar, boşalır (ping-pong); tam zamanında bırakmak gerekir
	var dongu: float = GUC_DONGU[mini(_evre, 2)]
	_nisan["guc"] = 0.5 - 0.5 * cos(_nisan["t"] * TAU / dongu)
	if not Input.is_action_pressed("firlat"):
		_at()

func _atis_hizi(guc: float) -> Vector2:
	var a := deg_to_rad(_aci)
	return Vector2(cos(a) * _player.facing, -sin(a)) * lerpf(HIZ_MIN, HIZ_MAX, guc)

func _at() -> void:
	var p := _player
	var guc: float = _nisan["guc"]
	_nisan_bitir()
	if Oyun.cephane <= 0:
		return
	Oyun.cephane -= 1
	var yukari := _aci > 55.0
	# damla, fırlatma animasyonunun bırakma karesinde elden çıkar; açı ve güç şimdi donar
	_hazir = {"t": 0.0, "birak": p.play_throw(yukari), "v": _atis_hizi(guc), "yukari": yukari, "no": randi() % RenkDamlasi.RENKLER.size()}

func _birak() -> void:
	var p := _player
	var bas := BoyaAtici.el_noktasi(p, _hazir["yukari"])
	_mermiler.append({"p": bas, "v": _hazir["v"], "renk": RenkDamlasi.renk(_hazir["no"]), "no": _hazir["no"], "t": 0.0, "iz": PackedVector2Array()})
	_hazir = {}
	Ses.cal("zipla", bas, -4.0, 0.2)

func _mermi_guncelle(delta: float) -> void:
	var uzay := get_world_2d().direct_space_state
	var kalan: Array = []
	for m in _mermiler:
		var once: Vector2 = m["p"]
		# kesin kinematik: yol kare hızından bağımsız ve nişan önizlemesiyle birebir aynı
		m["p"] = once + m["v"] * delta + 0.5 * Vector2(0, BoyaAtici.G) * delta * delta
		m["v"] = m["v"] + Vector2(0, BoyaAtici.G * delta)
		m["t"] += delta
		var iz: PackedVector2Array = m["iz"]
		iz.append(m["p"])
		if iz.size() > 7:
			iz.remove_at(0)
		m["iz"] = iz
		var vurdu := false
		for d in _depolar:
			if d["can"] > 0 and _depo_rect(d).grow(10.0).has_point(to_local(m["p"])):
				if d["kapak"] > 0.5:
					_kapak_carp(d, m)
				else:
					_vur(d, m)
				vurdu = true
				break
		if not vurdu:
			for g in get_tree().get_nodes_in_group("boya_hedef"):
				if g.boya_acik() and Geometry2D.segment_intersects_circle(once, m["p"], g.boya_nokta(), g.boya_yaricap) >= 0.0:
					g.boya_vur(m["renk"], m["v"].normalized())
					_patlat(m["p"], m["renk"], 14)
					Ses.cal("damla", m["p"], 16.0, 0.15)
					Pal.add_shake(1.2)
					_damla_birak(g.boya_nokta(), m["no"], 0.8)
					vurdu = true
					break
		if not vurdu:
			var q := PhysicsRayQueryParameters2D.create(once, m["p"], 1)
			var h := uzay.intersect_ray(q)
			if h or m["t"] > 3.0:
				_patlat(h["position"] if h else m["p"], m["renk"], 10)
				_lekeler.append({"p": h["position"] if h else m["p"], "r": randf_range(14, 26), "renk": m["renk"]})
				Ses.cal("damla", m["p"], 12.0, 0.2)
				vurdu = true
		if not vurdu:
			kalan.append(m)
	_mermiler = kalan

func _vur(d: Dictionary, m: Dictionary) -> void:
	d["can"] -= 1
	d["sarsinti"] = 1.0
	_ak_sars = 1.0
	_patlat(m["p"], m["renk"], 14)
	Ses.cal("damla", m["p"], 16.0, 0.15)
	Ses.cal("catirti", m["p"], -6.0 if d["can"] > 0 else 2.0, 0.1)
	Pal.add_shake(1.2 if d["can"] > 0 else 3.0)
	if d["can"] > 0:
		if randf() < 0.6:
			_soyle(LAF_VURUS[randi() % LAF_VURUS.size()])
		return
	# depo kırıldı: hapsolan renk dışarı taşar, makine hırçınlaşır
	d["kirildi_t"] = 0.0
	var mer := _depo_merkez(d)
	for i in 3:
		_patlat(mer + Vector2(randf_range(-20, 20), randf_range(-40, 40)), d["renk"], 18)
	for i in 6:
		_lekeler.append({"p": to_global(Vector2(d["x"] + randf_range(-200, 200), 0)), "r": randf_range(30, 70), "renk": d["renk"]})
	_evre += 1
	var kalan := _depolar.filter(func(x): return x["can"] > 0).size()
	if kalan == 0:
		_soyle("HAYIIIR!", 3.0)
		_bitti = 0.0
		_nisan_bitir()
		if _player:
			_player.kilitli = true
		for tp in get_tree().get_nodes_in_group("ak_top"):
			tp.queue_free()
		for g in _guveler:
			if is_instance_valid(g) and g.boya_acik():
				g.boya_vur(RENK[randi() % RENK.size()], Vector2(randf_range(-1, 1), -1))
		Ses.cal("yansima")
		return
	_soyle(LAF_KIRIK[mini(_evre - 1, LAF_KIRIK.size() - 1)], 2.6)
	Hud.uyar("DEPO KIRILDI  ·  %d KALDI" % kalan, 2.0)
	_evre_uygula()
	_guve_t = 1.2   # öfkeli makine hemen yeni güve salar

## Tavan lambaları ilk depo kırılınca sırayla devreye girer (evre 1: bir, evre 2: iki lamba).
func _evre_uygula() -> void:
	for i in flas_paths.size():
		var l := get_node_or_null(flas_paths[i])
		if l == null:
			continue
		var acik := i < _evre
		l.cycle_on = 1.0   # tek çakış tek başına eritmez
		l.cycle_off = 7.5
		l.cycle_phase = i * 4.2
		if acik and l.off:
			l.set_power(true)
		elif not acik and not l.off:
			l.set_power(false)

# ------------------------------------------------------------------ Ak'ın topları, kapaklar, güveler

## Ak: gerilir (işaret), sonra Katran'ın o an durduğu yere top atar. Katran erimişken bekler.
func _ak_top_guncelle(delta: float) -> void:
	_top_son += delta
	if _bitti >= 0.0 or _player == null or not is_instance_valid(_player):
		return
	var acik := _player.form == Creature.Form.SOLID and not _player.finished and not _player.kilitli
	if not acik:
		_top_kur = -1.0
		_top_t = maxf(_top_t, 1.6)   # katılaşınca hemen vurulmasın
		return
	if _top_kur < 0.0:
		_top_t -= delta
		if _top_t <= 0.0:
			_top_kur = 0.0
			_top_atilan = 0
			Ses.cal("fark", to_global(ak_yeri), -8.0, 0.1)
		return
	_top_kur += delta
	if _top_kur < TOP_KUR + _top_atilan * TOP_SERI:
		return
	var bas := to_global(_ak_el())
	var t := Top.at(get_parent(), bas, _player.global_position + Vector2(0, -20), TOP_SURE, RENK[randi() % RENK.size()], 0.75, 15.0)
	t.bitince = _top_bitti.bind(t.renk)
	Ses.cal("zipla", bas, -2.0, 0.2)
	_top_son = 0.0
	_top_atilan += 1
	if _top_atilan >= TOP_ADET[mini(_evre, 2)]:
		_top_kur = -1.0
		_top_t = TOP_ARA[mini(_evre, 2)]

## Ak'ın topu tuttuğu el (yerel).
func _ak_el() -> Vector2:
	var yon := -1.0 if _ak and _ak.flip_h else 1.0
	return ak_yeri + Vector2(26.0 * yon, -62.0)

func _top_bitti(p: Vector2, isabet: bool, renk: Color) -> void:
	_lekeler.append({"p": p, "r": randf_range(18, 30), "renk": renk})
	if _lekeler.size() > 60:
		_lekeler.remove_at(0)
	if isabet and _laf_t <= 0.0:
		_soyle(LAF_ISABET[randi() % LAF_ISABET.size()], 1.6)

## Kapaklar: her depo kendi ritminde iner/kalkar (aynı anda hepsi inmez); Katran çok yaklaşırsa hepsi iner.
func _kapak_guncelle(delta: float) -> void:
	if _bitti >= 0.0:
		for d in _depolar:
			d["kapak"] = move_toward(d["kapak"], 0.0, delta * 3.0)
		return
	_kapak_t += delta
	_yakin_uyari -= delta
	var yakin := false
	if _player and is_instance_valid(_player):
		yakin = _player.global_position.x > to_global(govde.position).x - yakin_mesafe
	if yakin and not _yakin:
		_soyle("Yaklaşma, katran!", 1.8)
		if _yakin_uyari <= 0.0:
			Hud.uyar("ÇOK YAKINSIN  ·  KAPAKLAR İNDİ", 1.6)
			_yakin_uyari = 5.0
	_yakin = yakin
	for i in _depolar.size():
		var d: Dictionary = _depolar[i]
		if d["can"] <= 0:
			d["kapak"] = 0.0
			continue
		var kapali := yakin or _ritim(i) >= _kapak_acik()
		var once: float = d["kapak"]
		d["kapak"] = move_toward(once, 1.0 if kapali else 0.0, delta * (4.0 if kapali else 2.5))
		if once < 0.05 and d["kapak"] >= 0.05:
			Ses.cal("kepenk", _depo_merkez(d), -8.0, 0.1)

func _kapak_acik() -> float:
	return KAPAK_ACIK[mini(_evre, 2)]

## Deponun ritimdeki yeri (0..döngü): [0, açık) açık, sonrası kapalı. Depolar döngünün üçte biri kaydırılır.
func _ritim(i: int) -> float:
	var dongu: float = _kapak_acik() + KAPAK_KAPALI[mini(_evre, 2)]
	return fmod(_kapak_t + i * dongu / 3.0, dongu)

## Kapak inmek üzere mi (yanıp sönen uyarı)?
func _kapak_uyari(i: int) -> bool:
	var r := _ritim(i)
	return r > _kapak_acik() - 0.6 and r < _kapak_acik()

func _kapak_carp(d: Dictionary, m: Dictionary) -> void:
	d["sarsinti"] = 0.5
	for k in 8:
		var a := randf_range(PI, TAU)
		_sicrama.append({"p": m["p"], "v": Vector2(cos(a), sin(a)) * randf_range(140, 320), "renk": Pal.g(2.0), "l": randf_range(0.2, 0.45)})
	_patlat(m["p"], m["renk"], 6)
	Ses.cal("kivilcim", m["p"], 2.0, 0.15)
	Ses.cal("kepenk", m["p"], -6.0, 0.2)
	if randf() < 0.5:
		_soyle(LAF_KAPAK[randi() % LAF_KAPAK.size()], 1.8)

## Nişan alırken kamera geri çekilir ve depolara doğru kayar; bırakınca yavaşça eski hâline döner.
func _kamera_guncelle(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _kamera == null:
		_kamera = _player.get_node_or_null("Camera2D") as Camera2D
		if _kamera == null:
			return
		_zoom0 = _kamera.zoom
	var nisan := not _nisan.is_empty() or not _hazir.is_empty()
	var hedef_zoom := Vector2.ONE * minf(NISAN_ZOOM, _zoom0.x) if nisan else _zoom0
	_kamera.zoom = _kamera.zoom.lerp(hedef_zoom, 1.0 - exp(-4.0 * delta))
	if nisan and _bitti < 0.0:
		var orta := to_global(Vector2((depo_x[0] + depo_x[depo_x.size() - 1]) * 0.5, govde.position.y - depo_boy.y * 0.5))
		var d := orta - _player.global_position
		# kamera kayması Godot'da sınırlara takılmaz: görüntü odanın dışına taşmasın diye elle kırp
		# (Godot kameranın kendi konumunu sınıra kırpar, kaymayı sonra ekler.)
		var yari := get_viewport_rect().size / hedef_zoom * 0.5
		var kok := _kamera.global_position
		var b := Vector2(
			_sinirli_kayma(d.x * 0.5, kok.x, _kamera.limit_left + yari.x, _kamera.limit_right - yari.x),
			_sinirli_kayma(d.y * 0.4, kok.y, _kamera.limit_top + yari.y, _kamera.limit_bottom - yari.y))
		_player.bakis = b if b != Vector2.ZERO else Vector2(0.01, 0.0)
	else:
		_player.bakis = Vector2.ZERO

## Tek eksende kamera kayması: görüntü merkezi [alt, ust] içinde kalsın. Oda görüntüden darsa kayma yok.
static func _sinirli_kayma(istek: float, kok: float, alt: float, ust: float) -> float:
	if alt > ust:
		return 0.0
	var taban := clampf(kok, alt, ust)
	return clampf(istek, alt - taban, ust - taban)

## Ampul güveleri: makinenin bacasından çıkar, odanın üstünde dolanır, Katran'a renksiz top atar.
func _guve_guncelle(delta: float) -> void:
	if _bitti >= 0.0:
		return
	_guveler = _guveler.filter(func(g): return is_instance_valid(g))
	var canli := _guveler.filter(func(g): return g.boya_acik()).size()
	# boyanıp yere düşenler bir süre sonra kaybolur
	var yatan := _guveler.filter(func(g): return not g.boya_acik())
	if yatan.size() > 3:
		yatan[0].queue_free()
		_guveler.erase(yatan[0])
	if canli >= GUVE_EN[mini(_evre, 2)]:
		_guve_t = maxf(_guve_t, 1.5)
		return
	_guve_t -= delta
	if _guve_t > 0.0:
		return
	_guve_t = GUVE_ARA[mini(_evre, 2)]
	var g := AmpulGuve.new()
	g.name = "Guve%d" % randi()
	g.top_isi = 0.4   # finalde asıl tehlike Ak
	g.gezinti = 240.0
	g.fark_mesafe = 650.0
	g.tasma = 900.0
	g.hiz = 90.0 + 18.0 * _evre
	g.position = get_parent().to_local(to_global(Vector2(govde.position.x + 60.0, govde.position.y - 30.0)))
	get_parent().add_child(g)
	# yuvası odanın üst yarısında: bacadan çıkıp oraya süzülür
	var yer: Vector2
	if guve_yerler.is_empty():
		yer = Vector2(randf_range(200.0, 1050.0), -470.0 + randf_range(-40.0, 40.0))
	else:
		yer = guve_yerler[randi() % guve_yerler.size()]
	g._home = get_parent().to_local(yer)
	_guveler.append(g)
	if _guveler.size() == 1:
		_soyle("Uçun yavrularım!", 1.6)
	Ses.cal("guve", g.global_position, 6.0, 0.1)
	for i in 10:
		_sicrama.append({"p": g.global_position, "v": Vector2(randf_range(-160, 160), randf_range(-260, -60)), "renk": Pal.g(1.6), "l": randf_range(0.3, 0.6)})

## Boyanan güvenin bıraktığı, yeniden toplanabilir damla.
func _damla_birak(p: Vector2, no: int, gecikme: float) -> void:
	var sahne := get_parent()
	get_tree().create_timer(gecikme).timeout.connect(func():
		if not is_instance_valid(sahne):
			return
		var d := RenkDamlasi.new()
		d.gecici = true
		d.renk_no = no
		d.name = "GuveDamla%d" % randi()
		d.global_position = p
		sahne.add_child(d)
		Ses.cal("damla", p, 6.0, 0.2))

func _patlat(p: Vector2, r: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		_sicrama.append({"p": p, "v": Vector2(cos(a), sin(a) - 0.6) * randf_range(120, 380), "renk": r.lerp(RenkDamlasi.renk(randi() % 6), 0.3), "l": randf_range(0.4, 0.9)})

func _yedek(delta: float) -> void:
	if _bitti >= 0.0 or yedek_yerler.is_empty():
		return
	var var_olan := get_tree().get_nodes_in_group("renk_damlasi").size()
	if Oyun.cephane > 1 or var_olan >= 2:
		_yedek_t = 0.0
		return
	_yedek_t += delta
	if _yedek_t < YEDEK_ARA:
		return
	_yedek_t = 0.0
	var d := RenkDamlasi.new()
	d.gecici = true
	d.zemine_otur = false
	d.name = "Yedek%d" % randi()
	d.global_position = yedek_yerler[randi() % yedek_yerler.size()]
	get_parent().add_child(d)
	Ses.cal("damla", d.global_position, 10.0)

# ------------------------------------------------------------------ çizim

func _draw() -> void:
	# yere sinen renk lekeleri: gri odaya geri dönen renk
	for l in _lekeler:
		var p := to_local(l["p"])
		draw_set_transform(p, 0.0, Vector2(1.0, 0.25))
		for k in 3:
			Ciz.daire(self, Vector2.ZERO, l["r"] * (1.0 - k * 0.25), Color(l["renk"] * 0.6, 0.18 + k * 0.1))
		draw_set_transform(Vector2.ZERO)
	_govde_ciz()
	for d in _depolar:
		_depo_ciz(d)
	if not _hazir.is_empty() and _player:
		var u: float = clampf(_hazir["t"] / maxf(_hazir["birak"], 0.01), 0.0, 1.0)
		RenkDamlasi.ciz_damla(self, to_local(BoyaAtici.el_konum(_player, _hazir["yukari"], u)), 6.0 + 2.0 * u, _t * 3.0, 1.0, _hazir["no"])
	if not _nisan.is_empty() and _player:
		_nisan_ciz()
	# Ak gerilirken elinde büyüyen top
	if _top_kur >= 0.0 and _top_son > 0.2:
		var tb := clampf(_top_kur / TOP_KUR, 0.0, 1.0) * 15.0
		var el := ak_yeri + Vector2(8.0 if _ak.flip_h else -8.0, -76.0)   # gerilirken el başın arkasında, yukarıda
		Ciz.daire(self, el, tb + 3.0, Color(0, 0, 0, 0.9))
		Ciz.daire(self, el, tb, Color(RENK[int(_t * 8.0) % RENK.size()], 1.0))
	_yakin_ciz()
	for m in _mermiler:
		var iz: PackedVector2Array = m["iz"]
		for i in iz.size():
			var k := float(i + 1) / iz.size()
			Ciz.daire(self, to_local(iz[i]), 2.0 + 4.5 * k, Color(m["renk"] * 0.8, 0.12 + 0.3 * k))
		var mv: Vector2 = m["v"]
		draw_set_transform(to_local(m["p"]), mv.angle(), Vector2(1.0 + clampf(mv.length() / 1400.0, 0.0, 0.5), 0.85))
		RenkDamlasi.ciz_damla(self, Vector2.ZERO, 8.0, _t * 3.0, 1.0, m["no"])
		draw_set_transform(Vector2.ZERO)
	for s in _sicrama:
		Ciz.daire(self, to_local(s["p"]), 2.5 * clampf(s["l"] * 2.0, 0.2, 1.0), Color(s["renk"], clampf(s["l"] * 2.0, 0.0, 1.0)))
	# Ak'ın lafı
	if _laf_t > 0.0 and _laf != "":
		var a := clampf(_laf_t / 0.3, 0.0, 1.0)
		var font := Pal.font(800)
		var p := ak_yeri + Vector2(0, -112)
		var w := font.get_string_size(_laf, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var kutu := Rect2(p - Vector2(w * 0.5 + 14, 26), Vector2(w + 28, 36))
		draw_rect(kutu, Color(0.96, 0.95, 0.92, 0.92 * a))
		draw_rect(kutu, Color(0, 0, 0, a), false, 2.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 10), p + Vector2(8, 10), p + Vector2(0, 24)]), Color(0.96, 0.95, 0.92, 0.92 * a))
		draw_string(font, Vector2(kutu.position.x, p.y + 1), _laf, HORIZONTAL_ALIGNMENT_CENTER, kutu.size.x, 20, Color(0.04, 0.04, 0.04, a))

func _govde_ciz() -> void:
	var tx := Pal.tex("kare/makine_govde")
	var sars := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (2.0 * _evre + (8.0 if _bitti >= 0.0 else 0.0))
	if tx:
		draw_texture_rect(tx, Rect2(govde.position + sars, govde.size), false)
	else:
		draw_rect(Rect2(govde.position + sars, govde.size), Pal.g(0.16))
		draw_rect(Rect2(govde.position + sars, govde.size), Pal.g(0.45), false, 3.0)
		for i in 6:
			var x := govde.position.x + 30 + i * govde.size.x / 6.0
			Ciz.daire(self, Vector2(x, govde.position.y + 16) + sars, 4.0, Pal.g(0.4))
	# makine çalışıyor: ızgaradan beyaz ışık nefes alır, patlamada çoğalır
	var nab := 0.5 + 0.5 * sin(_t * (3.0 + _evre * 2.0))
	var g := Rect2(Vector2(98, -158) + sars, Vector2(86, 58))   # dokudaki ocak ızgarası
	draw_rect(g, Pal.g(1.0 + 1.4 * nab + (3.0 if _bitti >= 0.0 else 0.0), 0.08 + 0.1 * nab + (0.4 if _bitti >= 0.0 else 0.0)))

func _depo_ciz(d: Dictionary) -> void:
	var r := _depo_rect(d)
	var sars: Vector2 = Vector2(sin(_t * 60.0), 0) * 4.0 * float(d["sarsinti"])
	r.position += sars
	var dolu := clampf(float(d["can"]) / depo_can, 0.0, 1.0)
	var col: Color = d["renk"]
	var ad := "kare/depo" if d["can"] >= depo_can - 1 else ("kare/depo_catlak" if d["can"] > 0 else "kare/depo_kirik")
	var tx := Pal.tex(ad)
	if d["can"] <= 0 and tx:
		# kırık: yalnız alt kapak ve sivri cam
		var h := r.size.y * float(tx.get_height()) / maxf(1.0, Pal.tex("kare/depo").get_height() if Pal.tex("kare/depo") else tx.get_height())
		draw_texture_rect(tx, Rect2(Vector2(r.position.x, r.end.y - h), Vector2(r.size.x, h)), false)
		return
	if tx:
		draw_texture_rect(tx, r, false, Color(1, 1, 1, 0.85))
	else:
		draw_rect(r, Pal.g(0.8, 0.18))
		draw_rect(r, Pal.g(0.9, 0.9), false, 2.5)
		draw_rect(Rect2(r.position - Vector2(4, 8), Vector2(r.size.x + 8, 12)), Pal.g(0.35))
		draw_rect(Rect2(Vector2(r.position.x - 4, r.end.y - 4), Vector2(r.size.x + 8, 12)), Pal.g(0.35))
		if d["can"] < depo_can - 1:
			Ciz.egri(self, PackedVector2Array([r.position + Vector2(12, 20), r.get_center() + Vector2(-4, 0), r.get_center() + Vector2(10, 30), r.end - Vector2(14, 16)]), Pal.g(1.4), 1.5)
	# içteki renk: dönen, kabarcıklı sıvı ışık. Depo boşaldıkça seviye iner.
	if d["can"] > 0:
		var ic := Rect2(r.position + Vector2(r.size.x * 0.17, r.size.y * 0.13), Vector2(r.size.x * 0.66, r.size.y * 0.74))
		var seviye := ic.size.y * (0.55 + 0.4 * dolu)
		var dolgu := Rect2(Vector2(ic.position.x, ic.end.y - seviye), Vector2(ic.size.x, seviye))
		draw_rect(dolgu, Color(col * 0.55, 0.62))
		for i in 5:
			var yy := dolgu.end.y - fmod(_t * 40.0 + i * 31.0, seviye)
			Ciz.daire(self, Vector2(ic.position.x + ic.size.x * (0.2 + 0.15 * i), yy), 3.0, Color(col * 1.3, 0.7))
		draw_rect(Rect2(dolgu.position, Vector2(dolgu.size.x, 4)), Color(col * 1.6, 1.0))
		# camdan dışarı vuran yumuşak hale
		draw_set_transform(r.get_center(), 0.0, Vector2(0.55, 1.0))
		for k in 4:
			Ciz.daire(self, Vector2.ZERO, r.size.y * (0.45 + k * 0.12), Color(col, 0.025))
		draw_set_transform(Vector2.ZERO)
		# can çentikleri: kaç damla kaldığı
		for k in depo_can:
			var c := Vector2(r.get_center().x + (k - (depo_can - 1) * 0.5) * 11.0, r.end.y + 14.0)
			Ciz.daire(self, c, 3.5, Color(col * 1.4, 1.0) if k < d["can"] else Pal.g(0.25, 0.8))
		_kapak_ciz(d, r)

## Zırh kapağı: depo camının önüne yukarıdan inen çelik panjur. İnmeden önce kenarları yanıp söner.
func _kapak_ciz(d: Dictionary, r: Rect2) -> void:
	var i := _depolar.find(d)
	if _bitti < 0.0 and not _yakin and d["kapak"] < 0.05 and i >= 0 and _kapak_uyari(i):
		var yan := 0.5 + 0.5 * sin(_t * 30.0)
		draw_rect(r.grow(5.0), Pal.g(Pal.NEON, 0.3 + 0.6 * yan), false, 2.0)
		draw_line(Vector2(r.position.x - 6, r.position.y - 10), Vector2(r.end.x + 6, r.position.y - 10), Pal.g(Pal.NEON, 0.4 + 0.5 * yan), 3.0)
	var k: float = d["kapak"]
	if k <= 0.01:
		return
	var h := r.size.y * k
	var ust := Rect2(Vector2(r.position.x - 5, r.position.y - 6), Vector2(r.size.x + 10, h + 6))
	draw_rect(ust, Pal.g(0.17))
	# yatay çelik lameller
	var y := ust.position.y + 9.0
	while y < ust.end.y - 2.0:
		draw_line(Vector2(ust.position.x + 2, y), Vector2(ust.end.x - 2, y), Pal.g(0.08), 2.0)
		draw_line(Vector2(ust.position.x + 2, y + 2), Vector2(ust.end.x - 2, y + 2), Pal.g(0.4, 0.5), 1.0)
		y += 13.0
	draw_rect(ust, Pal.g(0.5), false, 2.0)
	# alt kenar: kalın ray ve perçinler
	draw_rect(Rect2(Vector2(ust.position.x - 2, ust.end.y - 6), Vector2(ust.size.x + 4, 8)), Pal.g(0.28))
	for kx in [ust.position.x + 6, ust.end.x - 6]:
		Ciz.daire(self, Vector2(kx, ust.end.y - 2), 2.0, Pal.g(0.7))

## Nişan modu: atış yolunun yalnız ilk kısmı (noktalar), açı yayı ve elin yanında güç çubuğu.
func _nisan_ciz() -> void:
	var p := _player
	var yukari := _aci > 55.0
	var bas := BoyaAtici.el_noktasi(p, yukari)
	var v := _atis_hizi(_nisan["guc"])
	var sure: float = ONIZLEME[mini(_evre, 2)]
	var n := 12
	for i in n:
		var t := sure * float(i + 1) / n
		var q := bas + v * t + 0.5 * Vector2(0, BoyaAtici.G) * t * t
		var a := 1.0 - float(i) / n
		Ciz.daire(self, to_local(q), 3.2 - 1.6 * float(i) / n, Pal.g(1.8, 0.85 * a))
	# açı göstergesi: elin çevresinde küçük yay ve yön çizgisi
	var o := to_local(bas)
	var f := p.facing
	var a0 := 0.0 if f > 0.0 else PI
	var a1 := -deg_to_rad(_aci) if f > 0.0 else PI + deg_to_rad(_aci)
	Ciz.yay(self, o, 26.0, minf(a0, a1), maxf(a0, a1), 16, Pal.g(0.9, 0.5), 1.5)
	draw_line(o, o + Vector2(cos(a1), sin(a1)) * 34.0, Pal.g(1.6, 0.9), 2.0, true)
	# güç çubuğu: Katran'ın arkasında dikey
	var g: float = _nisan["guc"]
	var c := to_local(p.global_position) + Vector2(-f * 40.0, -112.0)
	var kutu := Rect2(c, Vector2(9, 64))
	draw_rect(kutu.grow(2.0), Color(0, 0, 0, 0.6))
	draw_rect(kutu, Pal.g(0.2))
	var dolu := kutu.size.y * g
	draw_rect(Rect2(Vector2(kutu.position.x, kutu.end.y - dolu), Vector2(kutu.size.x, dolu)), Pal.g(0.8 + 1.4 * g))
	for k in 4:
		var yy := kutu.position.y + kutu.size.y * (k + 1) / 5.0
		draw_line(Vector2(kutu.position.x, yy), Vector2(kutu.end.x, yy), Color(0, 0, 0, 0.5), 1.0)
	draw_string(Pal.font(700), c + Vector2(-14, -6), "%d°" % roundi(_aci), HORIZONTAL_ALIGNMENT_CENTER, 38, 13, Pal.g(1.2, 0.9))

## Makinenin "çok yakın" sınırı: zeminde soluk kesikli çizgi; Katran geçince parlar.
func _yakin_ciz() -> void:
	if _bitti >= 0.0:
		return
	var x := govde.position.x - yakin_mesafe
	var a := 0.55 if _yakin else 0.16
	var y := 0.0
	while y > -60.0:
		draw_line(Vector2(x, y), Vector2(x, y - 8.0), Pal.g(Pal.NEON if _yakin else 0.8, a), 2.0)
		y -= 14.0

## Makine patlarken ekranı kaplayan renk dalgası (gri dünyaya renk geri gelir).
func _dalga_ciz() -> void:
	if _dalga_t < 0.0:
		return
	var sz := _dalga.size
	var cam := get_viewport().get_canvas_transform()
	var m := cam * to_global(Vector2(0, govde.position.y - depo_boy.y * 0.5))
	var r := pow(clampf(_dalga_t / 2.6, 0.0, 1.0), 0.8) * sz.length() * 1.2
	for i in 6:
		var rr := r - i * 70.0
		if rr > 0.0:
			Ciz.yay(_dalga, m, rr, 0.0, TAU, 96, Color(RenkDamlasi.renk(i), 0.5 * (1.0 - clampf(_dalga_t / 3.2, 0.0, 1.0))), 60.0)
	var beyaz := clampf((_dalga_t - 2.2) / 1.0, 0.0, 1.0)
	if beyaz > 0.0:
		_dalga.draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, beyaz))
