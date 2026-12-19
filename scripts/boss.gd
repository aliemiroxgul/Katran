extends Node2D
class_name Boss
## Final: Ak ve renk söndürme makinesi (fenerin tepesindeki oda).
##
## Makinenin üstünde dünyanın çalınmış renklerini tutan üç cam depo var. Katran topladığı renk
## damlalarını (Oyun.cephane) F ile depolara fırlatır: damla en yakın sağlam depoya yay çizerek gider.
## Her depo `depo_can` damlada çatlar ve kırılır. Kırılan her depo makineyi hırçınlaştırır:
## mercek ışını hızlanır, tavan lambaları daha sık çakar. Üçü de kırılınca makine patlar, renkler taşar
## ve "son" ara sahnesi oynar.
## Elde damla kalmazsa odanın gölgeli köşelerinde yeni damlalar belirir (sıkışıp kalınmaz).
##
## Tehlikeler sahnede gerçek lambalardır (lamp.gd): mercekteki projektör (`isin_path`) ve tavandaki
## çakan lambalar (`flas_paths`). Işık Katran'ı eritir; sıvıyken fırlatamaz.

@export var isin_path: NodePath
@export var flas_paths: Array[NodePath] = []
## Makinenin gövdesi (yerel): sol üst köşe ve boyut. Depolar üst yüzeye oturur.
@export var govde := Rect2(-350, -258, 700, 258)
## Depoların gövde üstündeki x konumları (yerel).
@export var depo_x := PackedFloat32Array([-13.0, 103.0, 221.0])
@export var depo_boy := Vector2(60, 155)
@export var depo_can := 3
## Ak'ın durduğu yer (yerel).
@export var ak_yeri := Vector2(300, -236)
## Damlaların yeniden belirdiği yerler (dünya).
@export var yedek_yerler := PackedVector2Array()

const RENK := [Color(1.9, 0.32, 0.28), Color(0.4, 1.75, 0.45), Color(0.35, 0.75, 2.0)]
const LAF_VURUS := ["Iska geç!", "O damlalar sana yetmez!", "Gölgende kal, katran!", "Işığım seni eritecek!"]
const LAF_KIRIK := ["Hayır! Depom!", "Ne yaptığını sanıyorsun?!", "Son depoya dokunma!"]

var _depolar: Array = []     # {x, can, renk, sarsinti, kirildi_t}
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
var _hazir: Dictionary = {}   # elde bekleyen atış: {t, birak, hedef, no}

func _ready() -> void:
	add_to_group("boss")
	z_index = 1
	BoyaAtici.girdi_kur()

	for i in depo_x.size():
		_depolar.append({"x": depo_x[i], "can": depo_can, "renk": RENK[i % RENK.size()], "sarsinti": 0.0, "kirildi_t": -1.0})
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
	if _bitti < 0.0 and _player and Input.is_action_just_pressed("firlat"):
		_firlat()
	if not _hazir.is_empty():
		_hazir["t"] += delta
		if _player == null or _player.form != Creature.Form.SOLID or _bitti >= 0.0:
			_hazir = {}
			Oyun.damla_ekle(1)
		elif _hazir["t"] >= _hazir["birak"]:
			_birak()
	_mermi_guncelle(delta)
	_yedek(delta)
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

## Ak'ın karesi: boşta nefes alır (bekleme), depo vurulunca irkilir, makine patlarken siner.
func _ak_kare() -> void:
	var ad := "bekleme_%d" % (int(_t * 4.0) % 6)
	if _bitti >= 0.0:
		ad = "irkilme_3"
	elif _ak_sars > 0.12:
		ad = "irkilme_%d" % (2 if _ak_sars > 0.7 else (3 if _ak_sars > 0.4 else 1))
	var tx := Pal.tex("kare/" + ad)
	if tx == null or tx == _ak.texture:
		return
	_ak.texture = tx
	_ak.scale = Vector2.ONE * _ak_olcek * float(Creature.ART_SCALE[ad.get_slice("_", 0)])
	_ak.offset = Vector2(0, -tx.get_height() * 0.5)

func _firlat() -> void:
	var p := _player
	if not _hazir.is_empty():
		return
	if p.form != Creature.Form.SOLID or p.kilitli or p.finished:
		if p.form != Creature.Form.SOLID:
			Hud.uyar("ÖNCE KATILAŞ", 1.0)
		return
	if Oyun.cephane <= 0:
		Hud.uyar("DAMLAN KALMADI", 1.2)
		return
	var hedef: Dictionary = {}
	var en := INF
	for d in _depolar:
		if d["can"] <= 0:
			continue
		var dx := absf(_depo_merkez(d).x - p.global_position.x)
		if dx < en:
			en = dx
			hedef = d
	if hedef.is_empty():
		return
	Oyun.cephane -= 1
	var dx := _depo_merkez(hedef).x - p.global_position.x
	p.facing = signf(dx) if absf(dx) > 2.0 else p.facing
	# damla, yukarı lob animasyonunun bırakma karesinde elden çıkar
	_hazir = {"t": 0.0, "birak": p.play_throw(true), "hedef": hedef, "no": randi() % RenkDamlasi.RENKLER.size()}

func _birak() -> void:
	var p := _player
	var hedef: Dictionary = _hazir["hedef"]
	if hedef["can"] <= 0:
		for d in _depolar:
			if d["can"] > 0:
				hedef = d
				break
	var bas := BoyaAtici.el_noktasi(p, true)
	var son := _depo_merkez(hedef) + Vector2(randf_range(-6, 6), randf_range(-10, 10))
	var sure := clampf(bas.distance_to(son) / 760.0, 0.45, 1.15)
	_mermiler.append({"p": bas, "v": BoyaAtici.yay_hizi(bas, son, sure), "renk": RenkDamlasi.renk(_hazir["no"]), "no": _hazir["no"], "t": 0.0, "iz": PackedVector2Array()})
	_hazir = {}
	Ses.cal("zipla", bas, -4.0, 0.2)

func _mermi_guncelle(delta: float) -> void:
	var uzay := get_world_2d().direct_space_state
	var kalan: Array = []
	for m in _mermiler:
		var once: Vector2 = m["p"]
		m["v"] = m["v"] + Vector2(0, 900.0 * delta)
		m["p"] = once + m["v"] * delta
		m["t"] += delta
		var iz: PackedVector2Array = m["iz"]
		iz.append(m["p"])
		if iz.size() > 7:
			iz.remove_at(0)
		m["iz"] = iz
		var vurdu := false
		for d in _depolar:
			if d["can"] > 0 and _depo_rect(d).grow(10.0).has_point(to_local(m["p"])):
				_vur(d, m)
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
		if _player:
			_player.kilitli = true
		Ses.cal("yansima")
		return
	_soyle(LAF_KIRIK[mini(_evre - 1, LAF_KIRIK.size() - 1)], 2.6)
	Hud.uyar("DEPO KIRILDI  ·  %d KALDI" % kalan, 2.0)
	_evre_uygula()

## Her kırılan depo: mercek ışını hızlanıp genişler, tavan lambaları daha sık çakar.
func _evre_uygula() -> void:
	var isin := get_node_or_null(isin_path)
	if isin:
		isin.swing_speed = [0.55, 0.85, 1.2][mini(_evre, 2)]
		isin.swing_deg = [20.0, 26.0, 30.0][mini(_evre, 2)]
	for i in flas_paths.size():
		var l := get_node_or_null(flas_paths[i])
		if l == null:
			continue
		# evre 0: yalnız ilk lamba; sonra hepsi, kapalı kalma süresi kısalır
		var acik := i == 0 or _evre >= 1
		l.cycle_on = 1.3
		l.cycle_off = [7.5, 6.0, 4.6][mini(_evre, 2)]
		l.cycle_phase = i * 2.1
		if acik and l.off:
			l.set_power(true)
		elif not acik and not l.off:
			l.set_power(false)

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
	if _yedek_t < 3.5:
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
		RenkDamlasi.ciz_damla(self, to_local(BoyaAtici.el_konum(_player, true, u)), 6.0 + 2.0 * u, _t * 3.0, 1.0, _hazir["no"])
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
