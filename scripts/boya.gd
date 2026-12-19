extends Node2D
class_name BoyaAtici
## Katran'ın boya fırlatması: renk damlaları her bölümde atılabilir (F / J / sol tık).
##
## Hedef, önündeki en yakın "boya_hedef" düğümüdür (fenerci, ampul güvesi). Hedef yukarıdaysa Katran
## yukarı lob atar, yoksa ileri fırlatır. Damla elden, animasyonun bırakma karesinde çıkar.
## Iska damla yere sinip leke olur ve biraz sonra yeniden toplanabilir bir damla bırakır; vurulan düşman
## da damlayı geri verir. Böylece bölümde atış cephaneyi tüketmez (cephane zaten her sahnede kayıttan dolar).
## Finalde (sahnede "boss" grubunda biri varsa) atışı boss.gd yönetir; burası susar.
##
## Hedef arayüzü (duck typing, "boya_hedef" grubundaki düğümler):
##   boya_acik() -> bool          vurulabilir mi
##   boya_nokta() -> Vector2      nişan noktası (dünya)
##   boya_yaricap: float          isabet yarıçapı
##   boya_hiz() -> Vector2        (isteğe bağlı) önünü kestirmek için hız
##   boya_vur(renk: Color, yon: Vector2)

const G := 900.0
const MENZIL := 640.0
const BEKLEME := 0.45
const KARE_FPS := 13.0

var _pl: Creature
var _mermiler: Array = []    # {p, v, no, t, iz: PackedVector2Array}
var _sicrama: Array = []     # {p, v, renk, l}
var _lekeler: Array = []     # {p, n, r, renk, l}
var _bekle := 0.0
var _hazir: Dictionary = {}  # elde bekleyen atış: {t, birak, yukari, hedef, no}
var _t := 0.0

static func girdi_kur() -> void:
	if InputMap.has_action("firlat"):
		return
	InputMap.add_action("firlat")
	for k in [KEY_F, KEY_J]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event("firlat", ev)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("firlat", mb)
	for jb in [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER]:
		var je := InputEventJoypadButton.new()
		je.button_index = jb
		je.device = -1
		InputMap.action_add_event("firlat", je)

## Elin (ve tuttuğu damlanın) ayağa göre yeri: fırlatma karelerinden ölçüldü (0, 1: tutuş; 2: bırakma).
const EL_ILERI := [Vector2(-22.6, -37.8), Vector2(-5.0, -54.6), Vector2(24.8, -35.0)]
const EL_YUKARI := [Vector2(3.5, -12.8), Vector2(15.2, -53.0), Vector2(23.4, -65.7)]

## Elin dünyadaki yeri; u: 0 kurulma başı, 1 bırakma anı.
static func el_konum(pl: Creature, yukari: bool, u: float) -> Vector2:
	var t: Array = EL_YUKARI if yukari else EL_ILERI
	var e: Vector2 = t[0].lerp(t[1], u * 2.0) if u < 0.5 else t[1].lerp(t[2], (u - 0.5) * 2.0)
	return pl.global_position + Vector2(e.x * pl.facing, e.y)

## Damlanın elden çıktığı nokta.
static func el_noktasi(pl: Creature, yukari: bool) -> Vector2:
	return el_konum(pl, yukari, 1.0)

## Boyanın düz (parlamayan) rengi: HDR damla rengini mat boya tonuna indirir.
static func mat(c: Color, k := 0.8) -> Color:
	var m := maxf(c.r, maxf(c.g, c.b))
	return Color(c.r / m * k, c.g / m * k, c.b / m * k)

## a'dan b'ye `sure` saniyede düşen bir yay için başlangıç hızı.
static func yay_hizi(a: Vector2, b: Vector2, sure: float) -> Vector2:
	return (b - a - 0.5 * Vector2(0, G) * sure * sure) / sure

func _ready() -> void:
	girdi_kur()
	top_level = true
	z_index = 4
	_pl = get_parent() as Creature

func _process(delta: float) -> void:
	_t += delta
	_bekle = maxf(0.0, _bekle - delta)
	if _pl and _calisir() and Oyun.tus("firlat"):
		_basla()
	if not _hazir.is_empty():
		_hazir["t"] += delta
		if _pl.form != Creature.Form.SOLID:
			_hazir = {}   # elde eridi: damla düşmez, cephane geri
			Oyun.damla_ekle(1)
		elif _hazir["t"] >= _hazir["birak"]:
			_birak()
	_mermi_guncelle(delta)
	for s in _sicrama:
		s["v"] = s["v"] + Vector2(0, G * delta)
		s["p"] = s["p"] + s["v"] * delta
		s["l"] -= delta
	_sicrama = _sicrama.filter(func(s): return s["l"] > 0.0)
	for l in _lekeler:
		l["l"] += delta
	queue_redraw()

func _calisir() -> bool:
	if Pal.ters or get_tree().get_first_node_in_group("boss") != null:
		return false
	return not _pl.finished and not _pl.kilitli

func _basla() -> void:
	if not _hazir.is_empty() or _bekle > 0.0:
		return
	if _pl.form != Creature.Form.SOLID:
		Hud.uyar("ÖNCE KATILAŞ", 1.0)
		return
	if Oyun.cephane <= 0:
		Oyun.ogret_uyar("damla", "DAMLAN YOK  ·  RENK DAMLASI TOPLA", 1.4, "DAMLAN YOK")
		return
	var hedef := _hedef_bul()
	var yukari := false
	if hedef:
		var d: Vector2 = hedef.boya_nokta() - _pl.global_position
		if absf(d.x) > 4.0:
			_pl.facing = signf(d.x)
		yukari = d.y < -150.0 and absf(d.x) < absf(d.y) * 1.6
	# kalkanlı hedef başını açık verdiyse yukarıdan, başına düşen yüksek bir yay
	var lob: bool = hedef != null and hedef.has_method("boya_lob") and hedef.boya_lob(_pl.global_position)
	yukari = yukari or lob
	Oyun.cephane -= 1
	_bekle = BEKLEME
	var birak := _pl.play_throw(yukari)
	_hazir = {"t": 0.0, "birak": birak, "yukari": yukari, "hedef": hedef, "lob": lob, "no": randi() % RenkDamlasi.RENKLER.size()}

## Önündeki (ya da hemen arkasındaki, yakın) en yakın vurulabilir hedef; arada duvar olmamalı.
func _hedef_bul() -> Node2D:
	var en: Node2D = null
	var en_d := INF
	var uzay := get_world_2d().direct_space_state
	var o := _pl.global_position + Vector2(0, -40)
	for h in get_tree().get_nodes_in_group("boya_hedef"):
		if not h.boya_acik():
			continue
		var d: Vector2 = h.boya_nokta() - o
		var ileri := d.x * _pl.facing
		if d.length() > MENZIL or ileri < -90.0:
			continue
		var puan := d.length() + (0.0 if ileri >= 0.0 else 260.0)
		if puan >= en_d:
			continue
		# arada duvar olmasın: düz çizgi ya da (alçak engelin üstünden aşan) yay yolu açık olmalı
		var hp: Vector2 = h.boya_nokta()
		if uzay.intersect_ray(PhysicsRayQueryParameters2D.create(o, hp, 1)) \
				and uzay.intersect_ray(PhysicsRayQueryParameters2D.create(o + Vector2(0, -110), hp + Vector2(0, -70), 1)):
			continue
		en_d = puan
		en = h
	return en

func _birak() -> void:
	var yukari: bool = _hazir["yukari"]
	var bas := el_noktasi(_pl, yukari)
	var hedef: Node2D = _hazir["hedef"]
	var v: Vector2
	if hedef and is_instance_valid(hedef) and hedef.boya_acik():
		var son: Vector2 = hedef.boya_nokta()
		var sure := clampf(bas.distance_to(son) / 820.0, 0.28, 0.95)
		if get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(bas, son, 1)):
			sure = maxf(sure * 1.7, 0.7)   # alçak engel: daha yüksek yay
		if _hazir.get("lob", false):
			sure = maxf(bas.distance_to(son) / 520.0, 0.95)   # dik iniş: başına düşsün
		if hedef.has_method("boya_hiz"):
			son += hedef.boya_hiz() * sure   # önünü kes
		v = yay_hizi(bas, son, sure)
	elif yukari:
		v = Vector2(_pl.facing * 230.0, -640.0)
	else:
		v = Vector2(_pl.facing * 560.0, -260.0)
	v += Vector2(_pl.velocity.x * 0.35, 0)
	_mermiler.append({"p": bas, "v": v, "no": _hazir["no"], "t": 0.0, "iz": PackedVector2Array()})
	_hazir = {}
	Ses.cal("zipla", bas, -4.0, 0.25)

func _mermi_guncelle(delta: float) -> void:
	if _mermiler.is_empty():
		return
	var uzay := get_world_2d().direct_space_state
	var hedefler := get_tree().get_nodes_in_group("boya_hedef")
	var kalan: Array = []
	for m in _mermiler:
		var once: Vector2 = m["p"]
		m["v"] = m["v"] + Vector2(0, G * delta)
		m["p"] = once + m["v"] * delta
		m["t"] += delta
		var iz: PackedVector2Array = m["iz"]
		iz.append(m["p"])
		if iz.size() > 7:
			iz.remove_at(0)
		m["iz"] = iz
		var renk := RenkDamlasi.renk(m["no"])
		var bitti := false
		for h in hedefler:
			if h.boya_acik() and Geometry2D.segment_intersects_circle(once, m["p"], h.boya_nokta(), h.boya_yaricap) >= 0.0:
				h.boya_vur(renk, m["v"].normalized())
				_patlat(m["p"], renk, 16)
				Ses.cal("damla", m["p"], 16.0, 0.15)
				Pal.add_shake(1.2)
				_damla_birak(h.boya_nokta() + Vector2(0, -10), m["no"], 0.9)
				bitti = true
				break
		if not bitti:
			var q := PhysicsRayQueryParameters2D.create(once, m["p"], 1)
			var c := uzay.intersect_ray(q)
			if c or m["t"] > 3.0:
				var p: Vector2 = c["position"] if c else m["p"]
				var n: Vector2 = c["normal"] if c else Vector2.UP
				_patlat(p, renk, 10)
				_lekeler.append({"p": p, "n": n, "r": randf_range(14, 24), "renk": renk, "l": 0.0})
				if _lekeler.size() > 40:
					_lekeler.remove_at(0)
				Ses.cal("damla", p, 12.0, 0.2)
				_damla_birak(p + n * 20.0, m["no"], 0.7)
				bitti = true
		if not bitti:
			kalan.append(m)
	_mermiler = kalan

## Yeniden toplanabilir (kayda yazılmayan) damla: bir süre sonra lekenin üstünde belirir.
func _damla_birak(p: Vector2, no: int, gecikme: float) -> void:
	var sahne := get_tree().current_scene
	if sahne == null:
		return
	get_tree().create_timer(gecikme).timeout.connect(func():
		if not is_instance_valid(sahne):
			return
		var d := RenkDamlasi.new()
		d.gecici = true
		d.renk_no = no
		d.name = "Boya%d" % randi()
		d.global_position = p
		sahne.add_child(d)
		Ses.cal("damla", p, 6.0, 0.2))

func _patlat(p: Vector2, r: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		_sicrama.append({"p": p, "v": Vector2(cos(a), sin(a) - 0.6) * randf_range(120, 360), "renk": r, "l": randf_range(0.35, 0.8)})

func _draw() -> void:
	var gorus := Pal.view_rect(self).grow(80.0)
	# lekeler: gri dünyaya sinen renk (zeminde basık, duvarda yuvarlak)
	for l in _lekeler:
		var p: Vector2 = l["p"]
		if not gorus.has_point(p):
			continue
		var n: Vector2 = l["n"]
		var ac := n.angle() + PI * 0.5
		var ac_u := clampf(l["l"] / 0.25, 0.0, 1.0)
		draw_set_transform(p, ac, Vector2(1.0, 0.3) * (0.4 + 0.6 * ac_u))
		for k in 3:
			Ciz.daire(self, Vector2.ZERO, l["r"] * (1.0 - k * 0.27), Color(l["renk"] * 0.6, 0.2 + k * 0.12))
		draw_set_transform(Vector2.ZERO)
	# elde bekleyen damla: animasyonun ilk karelerinde elde parlar
	if not _hazir.is_empty() and _pl:
		var u: float = clampf(_hazir["t"] / maxf(_hazir["birak"], 0.01), 0.0, 1.0)
		var el := el_konum(_pl, _hazir["yukari"], u)
		RenkDamlasi.ciz_damla(self, el, 6.0 + 2.0 * u, _t * 3.0, 1.0, _hazir["no"])
	for m in _mermiler:
		var iz: PackedVector2Array = m["iz"]
		var renk := RenkDamlasi.renk(m["no"])
		for i in iz.size():
			var k := float(i + 1) / iz.size()
			Ciz.daire(self, iz[i], 2.0 + 4.5 * k, Color(renk * 0.8, 0.12 + 0.3 * k))
		# uçarken hıza göre uzayan damla
		var v: Vector2 = m["v"]
		draw_set_transform(m["p"], v.angle(), Vector2(1.0 + clampf(v.length() / 1400.0, 0.0, 0.5), 0.85))
		RenkDamlasi.ciz_damla(self, Vector2.ZERO, 8.0, _t * 3.0, 1.0, m["no"])
		draw_set_transform(Vector2.ZERO)
	for s in _sicrama:
		Ciz.daire(self, s["p"], 2.6 * clampf(s["l"] * 2.0, 0.2, 1.0), Color(s["renk"], clampf(s["l"] * 2.0, 0.0, 1.0)))
