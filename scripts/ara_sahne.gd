extends Control
## Noir foto-roman ara sahnesi (siyah sayfa, ince çerçeveli paneller, daktilo anlatı kutusu). Hikaye.bekleyen'deki sahneyi sayfa sayfa oynatır, bitince Hikaye.sonra'ya geçer.
## Boşluk / Enter / tık: sıradaki panel (yazı akıyorsa önce yazıyı tamamlar).  Esc: ara sahneyi geç.

const KENAR := Vector2(34, 26)       # sayfa kenar boşluğu
const ALT := 46.0                    # alttaki ipucu satırı için
const OLUK := 16.0                   # paneller arası boşluk (gutter)
const KAGIT := Color(0.0, 0.0, 0.0)  # sayfa: düz siyah
const KUTU := Color(0.015, 0.015, 0.017, 0.88)  # anlatı kutusu: yarı saydam siyah
const KUTU_YAZI := Color(0.93, 0.92, 0.88)
const CERCEVE := Color(0.82, 0.81, 0.78)
const MUREKKEP := Color(0.04, 0.035, 0.03)

var _id := ""
var _sayfalar: Array = []
var _s := 0          # sayfa
var _p := -1         # sayfadaki son görünen panel
var _t := 0.0        # panelin görünme süresi
var _paneller: Array = []    # [{veri, kok: Control, resim: TextureRect, ust: Control, t0, mat}]
var _sayfa_kok: Control
var _bitti := false
var _gecis := 0.0     # sayfa çevirme: 0..1 karartma
var _sarsinti := 0.0
var _flas := 0.0
var _son_kart := -1.0
var _hizli := 1.0
var _ust: Control
var _gercek_t := 0.0
var _shot_at := 3.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_id = Hikaye.bekleyen
	if _id == "":
		_id = "giris"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ara="):
			_id = a.substr(6)
		elif a.begins_with("--shot_at="):
			_shot_at = float(a.substr(10))
		elif a == "--ara_hizli":
			_hizli = 6.0
	_ust = Control.new()
	_ust.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ust.draw.connect(_ust_ciz)
	add_child(_ust)
	_sayfalar = Hikaye.sayfalar(_id)
	if _sayfalar.is_empty():
		_bitir()
		return
	_sayfa_kur()

# ------------------------------------------------------------------ akış

func _sayfa_kur() -> void:
	if _sayfa_kok:
		_sayfa_kok.queue_free()
	_paneller.clear()
	_sayfa_kok = Control.new()
	_sayfa_kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sayfa_kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sayfa_kok)
	move_child(_sayfa_kok, 0)
	_p = -1
	_sonraki()

func _sonraki() -> void:
	var liste: Array = _sayfalar[_s]["paneller"]
	if _p + 1 < liste.size():
		_p += 1
		_panel_ekle(liste[_p])
		_t = 0.0
		return
	# sayfa bitti
	if _s + 1 < _sayfalar.size():
		_sayfa_cevir()
	else:
		_bitir()

func _sayfa_cevir() -> void:
	var tw := create_tween()
	tw.tween_property(self, "_gecis", 1.0, 0.35)
	tw.tween_callback(func():
		_s += 1
		_sayfa_kur())
	tw.tween_property(self, "_gecis", 0.0, 0.35)

func _bitir() -> void:
	if _bitti:
		return
	_bitti = true
	if _id == "son":
		_son_kart = 0.0   # SON yazısı, sonra menü
		return
	var hedef := Hikaye.sonra if Hikaye.sonra != "" else Oyun.MENU
	Hikaye.bekleyen = ""
	# Ara sahneye giriş kararması sürerken Oyun.git isteği yok sayılır: Esc/Boşluk erken basılınca
	# sahne "bitti" sayılıp takılı kalıyordu. Geçiş bitene kadar bekle, sonra git.
	while Oyun.gecis_var():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	Oyun.git(hedef, 1.2, false)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_ilerle()
		accept_event()

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed:   # oyun kolu: A devam, B / Start geç
		if e.button_index == JOY_BUTTON_A:
			_ilerle()
		elif e.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]:
			if _son_kart >= 0.0:
				_son_kart = 99.0
			else:
				_bitir()
		return
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	if e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _son_kart >= 0.0:
			_son_kart = 99.0
		else:
			Ses.cal("menu_geri")
			_bitir()
	elif e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_RIGHT, KEY_D]:
		get_viewport().set_input_as_handled()
		_ilerle()

func _ilerle() -> void:
	if _bitti or _gecis > 0.0:
		if _son_kart >= 0.0 and _son_kart > 1.5:
			_son_kart = 99.0
		return
	if _paneller.size() > 0:
		var son: Dictionary = _paneller[-1]
		if _yazi_orani(son) < 1.0 and _t > 0.25:
			son["t0"] -= 30.0   # yazıyı hemen tamamla
			return
		if _efekt_suruyor(son):
			son["t"] = 4.3   # renk efektini sona sar; bir sonraki basış ilerletir
			return
	Ses.cal("menu_gez", null, -6.0)
	_sonraki()

func _process(delta: float) -> void:
	for a in OS.get_cmdline_user_args():   # hata ayıklama: -- --shot=D:/x.png --shot_at=sn
		if a.begins_with("--shot=") and _gercek_t >= _shot_at and _gercek_t - delta < _shot_at:
			get_viewport().get_texture().get_image().save_png(a.substr(7))
			get_tree().quit()
	_gercek_t += delta
	delta *= _hizli
	_t += delta
	_sarsinti = move_toward(_sarsinti, 0.0, delta * 2.2)
	_flas = move_toward(_flas, 0.0, delta * 1.6)
	if _son_kart >= 0.0:
		_son_kart += delta
		if _son_kart > 4.5 and not Oyun.gecis_var():
			Hikaye.bekleyen = ""
			_son_kart = -100.0
			Oyun.bitir()
			Oyun.git(Oyun.JENERIK, 1.6, false)
	for pn in _paneller:
		pn["t"] += delta
		_panel_guncelle(pn)
	if _sayfa_kok:
		_sayfa_kok.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 9.0 * _sarsinti
	# kendiliğinden ilerleme
	if not _bitti and _gecis <= 0.0 and _paneller.size() > 0:
		var son: Dictionary = _paneller[-1]
		if son["t"] > float(son["veri"].get("sure", 4.5)) + _yazi_suresi(son["veri"]) * 0.5 and not _efekt_suruyor(son):
			_sonraki()
	_ust.queue_redraw()

# ------------------------------------------------------------------ paneller

func _sayfa_alani() -> Rect2:
	var sz := size
	return Rect2(KENAR, sz - KENAR * 2.0 - Vector2(0, ALT - KENAR.y))

func _panel_rect(v: Dictionary) -> Rect2:
	var a := _sayfa_alani()
	var r: Array = v["r"]
	var rr := Rect2(a.position + Vector2(r[0], r[1]) * a.size, Vector2(r[2], r[3]) * a.size)
	return rr.grow(-OLUK * 0.5)

func _panel_ekle(v: Dictionary) -> void:
	var r := _panel_rect(v)
	var kok := Control.new()
	kok.position = r.position
	kok.size = r.size
	kok.pivot_offset = r.size * 0.5
	kok.clip_contents = true
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sayfa_kok.add_child(kok)
	var pn := {"veri": v, "kok": kok, "t": 0.0, "t0": 0.0, "resim": null, "mat": null, "ust": null}
	var yol := "res://sanat/hikaye/panel/%s.jpg" % v.get("img", "")
	if v.has("img") and ResourceLoader.exists(yol):
		var tr := TextureRect.new()
		tr.texture = load(yol)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		# küçük karede tarama çizgileri kırışmasın (resimler mipmap'li)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# kaplayarak sığdır; "hiza" resmin hangi kısmının kadrajda kalacağını seçer (0..1)
		var ts0: Vector2 = tr.texture.get_size()
		var k := maxf(r.size.x / ts0.x, r.size.y / ts0.y)
		tr.size = ts0 * k
		var hz: Array = v.get("hiza", [0.5, 0.5])
		tr.position = (r.size - tr.size) * Vector2(hz[0], hz[1])
		# yavaş yaklaşma kadrajın ortasına (hizalanan yere) doğru olur
		tr.pivot_offset = r.size * 0.5 - tr.position
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if v.get("efekt", "") in ["renk_sil", "renk_ac"]:
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/renk_sil.gdshader")
			var od: Array = v.get("odak", [0.5, 0.3])
			m.set_shader_parameter("odak", Vector2(od[0], od[1]))
			var ts: Vector2 = tr.texture.get_size()
			m.set_shader_parameter("en_boy", ts.x / maxf(ts.y, 1.0))
			m.set_shader_parameter("ters", v["efekt"] == "renk_ac")
			m.set_shader_parameter("ilerleme", 0.0)
			tr.material = m
			pn["mat"] = m
		kok.add_child(tr)
		pn["resim"] = tr
	var ust := Control.new()
	ust.set_anchors_preset(Control.PRESET_FULL_RECT)
	ust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ust.draw.connect(_panel_ciz.bind(pn))
	kok.add_child(ust)
	pn["ust"] = ust
	# yazı, efekt bitince akmaya başlar
	pn["t0"] = _efekt_gecikme(v)
	_paneller.append(pn)
	if v.has("ses"):
		var gec := 0.9 if v.get("efekt", "") != "" else 0.0
		if gec > 0.0:
			get_tree().create_timer(gec / _hizli).timeout.connect(func(): Ses.cal(v["ses"]))
		else:
			Ses.cal(v["ses"])

func _efekt_gecikme(v: Dictionary) -> float:
	return 4.2 if v.get("efekt", "") != "" else 0.35

func _efekt_suruyor(pn: Dictionary) -> bool:
	return pn["veri"].get("efekt", "") != "" and pn["t"] < 4.3

func _yazi_suresi(v: Dictionary) -> float:
	return String(v.get("yazi", "")).length() / 55.0

func _yazi_orani(pn: Dictionary) -> float:
	var n := String(pn["veri"].get("yazi", "")).length()
	if n == 0:
		return 1.0
	return clampf((pn["t"] - pn["t0"]) * 55.0 / n, 0.0, 1.0)

func _panel_guncelle(pn: Dictionary) -> void:
	var t: float = pn["t"]
	var kok: Control = pn["kok"]
	# beliriş: hafif büyüyerek ve açılarak
	var u := clampf(t / 0.45, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 3.0)
	kok.modulate.a = e
	kok.scale = Vector2.ONE * lerpf(0.94, 1.0, e)
	# yavaş kamera kayması (Ken Burns)
	var tr: TextureRect = pn["resim"]
	if tr:
		var k := 1.0 + 0.04 * clampf(t / 12.0, 0.0, 1.0)   # az: büyütünce çizgi bulanır
		tr.scale = Vector2.ONE * k
	var m: ShaderMaterial = pn["mat"]
	if m:
		# 0-1 sn: renkli dünya; 1. sn şalter: beyaz flaş + sarsıntı, dalga 3.2 sn'de bütün resmi siler
		var d := t - 1.0
		if d >= 0.0 and not pn.get("vurdu", false):
			pn["vurdu"] = true
			_flas = 0.3 if City.az_cakma else 0.85
			_sarsinti = 1.0 if Pal.sarsinti_acik else 0.0
			Pal.add_shake(1.0)
		m.set_shader_parameter("ilerleme", clampf(d / 3.2, 0.0, 1.0))
	(pn["ust"] as Control).queue_redraw()

func _panel_ciz(pn: Dictionary) -> void:
	var ust: Control = pn["ust"]
	var v: Dictionary = pn["veri"]
	var sz := ust.size
	var t: float = pn["t"]
	if pn["resim"] == null:
		_resimsiz_ciz(ust, v, t)
	# kenar kararması (vinyet): fotoğraf baskısı hissi
	for i in 6:
		var g := float(i + 1) * minf(sz.x, sz.y) * 0.022
		ust.draw_rect(Rect2(Vector2(g, g) * 0.5, sz - Vector2(g, g)), Color(0, 0, 0, 0.07), false, g)
	# panel çerçevesi: siyah sayfada ince açık çizgi
	ust.draw_rect(Rect2(Vector2(1, 1), sz - Vector2(2, 2)), CERCEVE, false, 2.0)
	# ses yazısı
	if v.has("yanki"):
		var d := t - (1.0 if v.get("efekt", "") != "" else 0.2)
		if d > 0.0 and d < 2.4:
			_yanki_ciz(ust, String(v["yanki"]), d)
	# konuşma balonu
	if v.has("konus") and t > 0.4:
		_balon_ciz(ust, v["konus"], clampf((t - 0.4) / 0.25, 0.0, 1.0))
	# anlatı kutusu
	if v.has("yazi"):
		var oran := _yazi_orani(pn)
		if oran > 0.0:
			_kutu_ciz(ust, String(v["yazi"]), oran, bool(v.get("yazi_alt", false)))

func _resimsiz_ciz(ust: Control, v: Dictionary, t: float) -> void:
	var sz := ust.size
	ust.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.03, 0.035))
	if v.get("renk", false):
		# damla simgesi: oyundaki renk damlası
		var dik := sz.y > sz.x
		_damla_ciz(ust, Vector2(sz.x * 0.5, sz.y * 0.62) if dik else Vector2(sz.x - 70.0, sz.y * 0.5), 46.0 if dik else 20.0, t)
	elif v.has("img"):
		ust.draw_string(Pal.font(400), Vector2(0, sz.y * 0.5), "[%s]" % v["img"], HORIZONTAL_ALIGNMENT_CENTER, sz.x, 16, Color(1, 1, 1, 0.25))

## Öteki karelerdeki gibi mürekkep konturlu gökkuşağı damlası.
func _damla_ciz(ci: Control, m: Vector2, r: float, t: float) -> void:
	m.y += sin(t * 1.8) * r * 0.12
	Simsek.isik(ci, m, Vector2(r, r) * 3.6, Color(1.0, 0.9, 0.82, 0.16 + 0.03 * sin(t * 2.6)))
	var ic := PackedVector2Array()
	var dis := PackedVector2Array()
	var renk := PackedColorArray()
	for i in 48:
		var a := TAU * i / 48.0
		var p := Vector2(sin(a) * r, -cos(a) * r)
		if p.y < 0.0:
			p = Vector2(p.x * pow(1.0 + p.y / r, 0.55), p.y * 2.1)
		ic.append(m + p)
		dis.append(m + p + p.normalized() * 3.0)
		var u := (p.y / r + 2.1) / 3.1
		renk.append(Color(1.0, 0.86, 0.45).lerp(Color(1.0, 0.48, 0.42), smoothstep(0.1, 0.5, u)).lerp(Color(0.62, 0.42, 0.95), smoothstep(0.45, 0.75, u)).lerp(Color(0.25, 0.78, 0.95), smoothstep(0.7, 1.0, u)))
	ci.draw_colored_polygon(dis, MUREKKEP)
	ci.draw_polygon(ic, renk)
	Ciz.daire(ci, m + Vector2(-r * 0.35, r * 0.1), r * 0.2, Color(1, 1, 1, 0.95))
	Ciz.yay(ci, m, r * 0.72, 0.3, 1.5, 12, Color(1, 1, 1, 0.75), maxf(1.5, r * 0.1))

func _sar(metin: String, font: Font, boy: int, gen: float) -> PackedStringArray:
	var r := PackedStringArray()
	for satir in metin.split("\n"):
		var cur := ""
		for k in satir.split(" "):
			var dene := k if cur == "" else cur + " " + k
			if font.get_string_size(dene, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > gen and cur != "":
				r.append(cur)
				cur = k
			else:
				cur = dene
		r.append(cur)
	return r

func _kutu_ciz(ust: Control, metin: String, oran: float, alt: bool) -> void:
	var sz := ust.size
	var font := Pal.daktilo(true)
	var boy := 20 if sz.x > 500 else 17
	var gen := minf(sz.x * (0.78 if sz.x > 500 else 1.0) - (0.0 if sz.x > 500 else 28.0), 760.0)
	var satirlar := _sar(metin, font, boy, gen - 28)
	var w := 0.0
	for s in satirlar:
		w = maxf(w, font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x)
	var ara := boy * 1.32
	var kutu := Rect2(Vector2(14, 14), Vector2(w + 28, ara * satirlar.size() + 18))
	if alt:
		kutu.position = sz - kutu.size - Vector2(14, 14)
	ust.draw_rect(kutu, KUTU)
	ust.draw_rect(kutu, Color(CERCEVE, 0.55), false, 1.0)
	# yazı daktilo gibi akar
	var kalan := int(round(metin.replace("\n", " ").length() * oran))
	var y := kutu.position.y + 9 + boy
	for s in satirlar:
		if kalan <= 0:
			break
		var parca := s.substr(0, kalan)
		var yaziyor := kalan <= s.length() and oran < 1.0
		kalan -= s.length() + 1
		var p := Vector2(kutu.position.x + 14, y)
		ust.draw_string(font, p, parca, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, KUTU_YAZI)
		if yaziyor:   # daktilo imleci
			var x := font.get_string_size(parca, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
			ust.draw_rect(Rect2(p + Vector2(x + 2, -boy * 0.8), Vector2(boy * 0.5, boy * 0.95)), Color(KUTU_YAZI, 0.8))
		y += ara

func _balon_ciz(ust: Control, k: Array, a: float) -> void:
	var sz := ust.size
	var font := Pal.font(800)
	var boy := 24 if sz.x > 420 else 20
	var satirlar := String(k[1]).split("\n")
	var w := 0.0
	for s in satirlar:
		w = maxf(w, font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x)
	var ara := boy * 1.2
	var bs := Vector2(w + 46, ara * satirlar.size() + 30) * lerpf(0.6, 1.0, a)
	var yer: Array = k[2]
	var c := Vector2(yer[0], yer[1]) * sz
	c.x = clampf(c.x, bs.x * 0.5 + 10, sz.x - bs.x * 0.5 - 10)
	c.y = clampf(c.y, bs.y * 0.5 + 10, sz.y - bs.y * 0.5 - 10)
	var hedef: Array = k[3]
	var uc := Vector2(hedef[0], hedef[1]) * sz
	# balon: elips, kuyruğu konuşana doğru
	var pts := PackedVector2Array()
	for i in 40:
		var an := TAU * i / 40.0
		pts.append(c + Vector2(cos(an) * bs.x * 0.56, sin(an) * bs.y * 0.62))
	var yon := (uc - c).normalized()
	var dik := Vector2(-yon.y, yon.x)
	var kok := c + yon * minf(bs.x, bs.y) * 0.42
	var kuyruk := PackedVector2Array([kok + dik * 14.0, uc, kok - dik * 14.0])
	ust.draw_colored_polygon(kuyruk, MUREKKEP)
	var cerceve := pts.duplicate()
	for i in cerceve.size():
		cerceve[i] = c + (cerceve[i] - c) * 1.0 + (cerceve[i] - c).normalized() * 3.0
	ust.draw_colored_polygon(cerceve, MUREKKEP)
	var ic_kuyruk := PackedVector2Array([kok + dik * 9.0, uc + (kok - uc).normalized() * 6.0, kok - dik * 9.0])
	ust.draw_colored_polygon(pts, Color(0.97, 0.96, 0.93))
	ust.draw_colored_polygon(ic_kuyruk, Color(0.97, 0.96, 0.93))
	if a < 0.9:
		return
	var y := c.y - ara * satirlar.size() * 0.5 + boy * 0.85
	for s in satirlar:
		ust.draw_string(font, Vector2(c.x - bs.x * 0.5, y), s, HORIZONTAL_ALIGNMENT_CENTER, bs.x, boy, MUREKKEP)
		y += ara

func _yanki_ciz(ust: Control, s: String, d: float) -> void:
	var sz := ust.size
	var font := Pal.font(800, 4)
	var pop := 1.0 + 0.5 * exp(-d * 9.0)
	var a := 1.0 - smoothstep(1.6, 2.4, d)
	var boy := int(minf(sz.x, sz.y) * 0.2 * pop)
	var c := Vector2(sz.x * 0.5, sz.y * 0.3)
	ust.draw_set_transform(c, -0.12, Vector2.ONE)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var p := Vector2(-w * 0.5, boy * 0.35)
	ust.draw_string_outline(font, p + Vector2(6, 6), s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 16, Color(0, 0, 0, 0.6 * a))
	ust.draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 14, Color(0.02, 0.02, 0.02, a))
	ust.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Color(1.0, 1.0, 1.0, a))
	ust.draw_set_transform(Vector2.ZERO)

# ------------------------------------------------------------------ sayfa

func _draw() -> void:
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), KAGIT)
	var font := Pal.font(400)
	Arayuz.ipuclari(self, Vector2(sz.x - KENAR.x, sz.y - 17), [["Boşluk", "devam"], ["Esc", "geç"]], 0.6, 13, 1.0)

## Sayfanın üstü: sayfa çevirme karartması, şalter flaşı, SON kartı.
func _ust_ciz() -> void:
	var sz := _ust.size
	if _gecis > 0.0:
		_ust.draw_rect(Rect2(Vector2.ZERO, sz), Color(KAGIT, _gecis))
	if _flas > 0.0:
		_ust.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.95, 0.97, 1.0, _flas))
	if _son_kart >= 0.0:
		var a := smoothstep(0.0, 1.2, _son_kart) * (1.0 - smoothstep(3.6, 4.4, _son_kart))
		_ust.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.85 * smoothstep(0.0, 1.0, _son_kart)))
		_ust.draw_string(Pal.font(700, 10), Vector2(0, sz.y * 0.5), "SON", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 64, Color(1, 1, 1, a))
		_ust.draw_string(Pal.font(400, 2), Vector2(0, sz.y * 0.5 + 44), "renkler geri döndü", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 20, Color(0.85, 0.82, 0.75, a))
