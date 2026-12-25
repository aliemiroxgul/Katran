extends SceneTree
## Bölüm botu: araclar/bolum/plan/<bolum>.json adımlarını oynar. Ölünce kontrol noktasındaki odayı baştan dener.
##   godot --headless --fixed-fps 60 --path . -s araclar/bolum/bot.gd -- level_11 [oda_no] [tek]
var _p: Creature
var _w: Node
var _oda: Array
var _i := 0
var _k := 0
var _t := 0.0
var _ot := 0.0
var _at := 0.0
var _son := Vector2.ZERO
var _olum := 0
var _oolum := 0
var _hata := 0
var _tek := false
var _ad := ""
var _hava := false
var _cikis := 0.0
var _dt := 0.0
var _ifade := {}
var _sure := []
var _log := ""

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_ad = a[0]
	seed(7)
	var f := FileAccess.open("res://araclar/bolum/plan/%s.json" % _ad, FileAccess.READ)
	_oda = JSON.parse_string(f.get_as_text())["oda"]
	var inst := (load("res://scenes/%s.tscn" % _ad) as PackedScene).instantiate()
	root.add_child(inst)
	current_scene = inst
	_w = inst.get_node("World")
	_p = _w.get_node("Katran")
	if a.size() > 1:
		_i = int(a[1])
	_tek = a.size() > 2
	_son = _p.global_position

func _isinla(i: int) -> void:
	_p.kilitli = false
	_p.in_pipe = false
	_p.respawn_point = Vector2(_oda[i]["x"], _oda[i]["y"])
	_p.respawn()
	_son = _p.global_position

# ---- ifadelerin kullandığı yardımcılar
func n(ad: String) -> Node:
	return _w.get_node(ad)
func px() -> float: return _p.global_position.x
func py() -> float: return _p.global_position.y
func yerde() -> bool: return _p.is_on_floor()
func form() -> int: return _p.form
func boru() -> bool: return _p.in_pipe
func kapali(ad: String, s: float) -> bool:   # vardiya lambası s sn boyunca sönük mü
	var l := n(ad)
	var per: float = l.cycle_on + l.cycle_off
	return per - fmod(l._t + l.cycle_phase, per) >= s and fmod(l._t + l.cycle_phase, per) >= l.cycle_on
func pres_bos(ad: String, s: float) -> bool:
	var c := n(ad)
	var tot: float = c.wait_up + c.down_time + c.hold + c.up_time
	var e := fmod(c._t, tot)
	return e < c.wait_up - s or e > tot - c.up_time * 0.35
func ince(ad: String, bas: float, s: float) -> bool:   # ince pres bas..bas+s arasında yukarıda mı
	var c := n("Parkur1/" + ad) if _w.has_node("Parkur1/" + ad) else n(ad)
	var tot: float = c.wait_up + c.down_time + c.hold + c.up_time
	var e0 := fmod(c._t + bas, tot)
	return e0 + s < c.wait_up
func sol_uc(ad: String, s: float) -> bool:   # vinç / mıknatıs sol uçta, s sn daha bekliyor
	var k := n(ad)
	var e := fmod(k._t, 2.0 * (k.mesafe / k.hiz + k.bekle))
	return e < k.bekle - s
func tesla_bos(ad: String, s: float) -> bool:
	var u := 0.0
	while u <= s:
		if n(ad).yanar(u): return false
		u += 0.05
	return true
func buz(ad: String, s: float) -> bool:
	var b := n(ad)
	return b._st >= 0.3 and b.sure - b._st > s
func bicak_uzak(ad: String, s: float, y: float) -> bool:   # testere s sn boyunca y'nin üstünde mi
	var u := 0.0
	var t := n(ad)
	while u <= s:
		if (t.global_position + t.yer(u)).y + t.r > y - 56.0: return false
		u += 0.05
	return true
func bicak(ad: String, ileri := 0.0) -> Vector2:
	return n(ad).global_position + n(ad).yer(ileri)
func mik_guvenli(ad: String, lambalar: Array) -> bool:   # taşınırken lambaların altına sönükken mi gelir
	var m := n(ad)
	var e := fmod(m._t, m.periyot())
	if e > m.bekle - 0.75: return false
	var yol: float = m.mesafe / m.hiz
	for l in lambalar:
		var L := n(l)
		var hw: float = 118.0
		var u := 0.0
		while u <= 1.0:
			var x: float = m.global_position.x + (u * u * (3.0 - 2.0 * u)) * m.mesafe
			if absf(x - L.global_position.x) < hw:
				var c := fmod(L._t + L.cycle_phase + m.bekle - e + u * yol, L.cycle_on + L.cycle_off)
				if c < L.cycle_on: return false
			u += 0.02
	return true

func _dene(s: String) -> bool:
	if not _ifade.has(s):
		var e := Expression.new()
		if e.parse(s) != OK:
			print("İFADE HATASI ", s, e.get_error_text())
			_hata += 1
		_ifade[s] = e
	var v: Variant = _ifade[s].execute([], self)
	if _ifade[s].has_execute_failed() or v == null:
		if not _ifade.has("!" + s):
			_ifade["!" + s] = true
			print("SCRIPT ERROR ifade: ", s, " ", _ifade[s].get_error_text())
		return false
	return bool(v)

func _yon(d: float) -> void:
	for a in ["move_left", "move_right"]:
		Input.action_release(a)
	if d > 0.0: Input.action_press("move_right")
	elif d < 0.0: Input.action_press("move_left")

func _sonraki() -> void:
	_k += 1
	_at = 0.0
	_hava = false

var _basladi := 0
func _physics_process(delta: float) -> bool:
	_basladi += 1
	if _basladi < 5:
		return false
	if _basladi == 5 and _i > 0:
		_isinla(_i)
	_t += delta
	_ot += delta
	_at += delta
	Input.action_release("interact")
	Input.action_release("parca")
	var p := _p.global_position
	# ölüm: konum kontrol noktasına sıçradı
	if p.distance_to(_son) > 45.0 and p.distance_to(_p.respawn_point) < 12.0 and not _p.in_pipe:
		_olum += 1
		_oolum += 1
		if _oolum <= 3:
			_log += "\n      olum %s adim=%d %s nereden=(%.0f,%.0f)" % [_oda[_i]["ad"], _k, str(_oda[_i]["adim"][mini(_k, _oda[_i]["adim"].size() - 1)]), _son.x - _oda[_i]["x"], _son.y - _oda[_i]["y"]]
		for j in _oda.size():
			if Vector2(_oda[j]["x"], _oda[j]["y"]).distance_to(_p.respawn_point) < 6.0:
				_i = j
		_k = 0
		_at = 0.0
		_cikis = 0.0
		_hava = false
		_yon(0)
		Input.action_release("jump")
	_son = p
	if _p.finished:
		return _bitti()
	if _ot > 75.0:
		_hata += 1
		var o: Dictionary = _oda[_i]
		print("  TAKILDI oda %d %s adim=%d %s yer=(%.0f,%.0f) form=%d olum=%d%s" % [_i, o["ad"], _k, str(o["adim"][mini(_k, o["adim"].size() - 1)]), p.x - o["x"], p.y - o["y"], _p.form, _oolum, _log])
		return _oda_bitti(true)
	var ad: Array = _oda[_i]["adim"]
	if _k >= ad.size():
		return _oda_bitti(false)
	_adimla(ad[_k], p, delta)
	return false

func _oda_bitti(atla: bool) -> bool:
	_sure.append("%s %.0f%s" % [_oda[_i]["ad"], _ot, ("/%dö" % _oolum) if _oolum else ""])
	if _oolum >= 3 and not atla:
		print("  ZOR oda %d %s olum=%d%s" % [_i, _oda[_i]["ad"], _oolum, _log])
	_ot = 0.0
	_oolum = 0
	_log = ""
	_k = 0
	_at = 0.0
	_i += 1
	if _i >= _oda.size() or _tek:
		return _bitti()
	if atla:
		_isinla(_i)
	return false

func _bitti() -> bool:
	print("%s: sure=%.0f sn  oda=%d  olum=%d  TAKILAN=%d\n   %s" % [_ad, _t, _oda.size(), _olum, _hata, "  ".join(_sure)])
	return true

func _adimla(a: Array, p: Vector2, _delta: float) -> void:
	match a[0]:
		"sag", "sol":
			var s := 1.0 if a[0] == "sag" else -1.0
			_yon(s)
			if (p.x - a[1]) * s >= 0.0:
				_yon(0)
				_sonraki()
		"git":
			var d: float = a[1] - p.x
			_yon(d if absf(d) > 5.0 else 0.0)
			if absf(d) <= 5.0 and absf(_p.velocity.x) < 60.0: _sonraki()
		"atla", "yuksek":
			if not _hava:
				Input.action_press("jump")
				if not _p.is_on_floor() and _p.velocity.y < 0.0 and _at > 0.03: _hava = true
				elif _at > 0.3: _at = 0.0; Input.action_release("jump")
			elif _at > 0.45: Input.action_release("jump")
			var d: float = a[1] - p.x
			_yon(d if absf(d) > 7.0 else 0.0)
			if _hava and _p.is_on_floor() and _at > 0.2:
				Input.action_release("jump")
				_yon(0)
				_sonraki()
		"birak":   # mıknatıstan bırak; a[1] yönü
			_yon(a[1])
			if _at < 0.1: Input.action_press("jump")
			else: Input.action_release("jump")
			if _at > 0.25 and _p.is_on_floor():
				_yon(0)
				_sonraki()
		"e":
			_yon(0)
			if _at > 0.12:
				Input.action_press("interact")
				_sonraki()
		"q":
			_yon(0)
			if _at > 0.15 and (_p.is_on_floor() or not _p.parcalar.is_empty()):
				Input.action_press("parca")
				_sonraki()
		"zipla":  # yerinde zıpla, a[1] sn sonra a[2] x'ine yönel, yere değince bitir
			if _at < 0.4: Input.action_press("jump")
			else: Input.action_release("jump")
			var dd: float = a[2] - p.x
			_yon(dd if _at > a[1] and absf(dd) > 7.0 else 0.0)
			if _at > 0.25 and _p.is_on_floor():
				Input.action_release("jump")
				_yon(0)
				_sonraki()
		"sur":    # sürücü kumandasında: a[1] sn boyunca a[2] yönüne sür
			_yon(a[2])
			if _at >= a[1]: _yon(0); _sonraki()
		"bosluk":
			if _at < 0.1: Input.action_press("jump")
			else: Input.action_release("jump"); _sonraki()
		"sq":
			if _at < 0.12: Input.action_press("move_down")
			elif _at < 0.18: Input.action_press("parca")
			elif _at > 0.3:
				Input.action_release("move_down")
				_sonraki()
		"tut":    # a[1] sn boyunca a[2] yönüne bas
			_yon(a[2])
			if _at >= a[1]: _yon(0); _sonraki()
		"se":
			_yon(0)
			if _at < 0.12: Input.action_press("move_down")
			elif _at < 0.18: Input.action_press("interact")
			elif _at > 0.3:
				Input.action_release("move_down")
				_sonraki()
		"dur":    # yere basıp durana kadar bekle
			_yon(0)
			_dt = _dt + _delta if _p.is_on_floor() and _p.velocity.length() < 5.0 and not _p.kilitli else 0.0
			if _at > 0.2 and _dt > 0.12: _dt = 0.0; _sonraki()
		"olum":   # sınama: bir kez öl, sonra sürdür
			_yon(0)
			if _oolum > 0: _sonraki()
		"bekle":
			_yon(0)
			if _at >= a[1]: _sonraki()
		"form":
			_yon(0)
			if _p.form == int(a[1]): _sonraki()
		"kosul":
			_yon(0)
			if _dene(a[1]): _sonraki()
		"sagi":   # koşul sağlandıkça sağa git (hareketli tehlike)
			_yon(1.0 if _dene(a[2]) else 0.0)
			if p.x >= a[1]: _yon(0); _sonraki()
		"kos":    # sağa koş, verilen x'lerde zıpla
			_yon(1)
			Input.action_release("jump")
			for zx in a[2]:
				if p.x > zx and p.x < zx + 100.0 and not (p.x > zx + 14.0 and _p.is_on_floor()):
					Input.action_press("jump")
			if p.x >= a[1]: Input.action_release("jump"); _yon(0); _sonraki()
		"kanca":  # vinç plakasında kal, sağ uca varınca a[2]'ye atla
			var k := n(a[1])
			var kx: float = k.global_position.x + k._x
			_yon((kx - p.x) if absf(kx - p.x) > 5.0 else 0.0)
			if k._x > k.mesafe - 3.0 and _p.is_on_floor():
				a = ["atla", a[2]]
				_sonraki()
		"volan":  # a: ad, sepet değil; en yakın yükselen sepete bin, sağda in. [ad, bin_x, zemin_y, in_x_esik, in_y, hedef]
			_volan(a, p)
		_:
			print("BİLİNMEYEN ADIM ", a)
			_hata += 1
			_sonraki()

func _volan(a: Array, p: Vector2) -> void:
	var v := n(a[1])
	var c: Vector2 = v.global_position
	if _cikis > 0.0:   # sepetten atladı: inene kadar sağa ve zıplama basılı
		_yon(1)
		_cikis -= 1.0 / 60.0
		if _cikis < 0.35: Input.action_release("jump")
		if p.x > a[6] and _p.is_on_floor():
			_cikis = 0.0
			Input.action_release("jump")
			_yon(0)
			_sonraki()
		return
	var en := -1
	var eu := 1e9
	if p.x < a[2] + 8.0 and _p.is_on_floor() and absf(p.y - a[3]) < 3.0 and not _hava:
		# kıyıda bekle: 0.42 sn sonra zemin hizasında olacak sepet
		_yon(0)
		for i in v.adet:
			var q: Vector2 = c + v.yer(i, 0.55)
			var q2: Vector2 = c + v.yer(i, 0.6)
			if q.x < c.x and q2.y < q.y and absf(q.y - (a[3] - 34.0)) < 9.0:
				_hava = true
				_at = 0.0
		return
	if _hava and _at < 0.3 and p.x < c.x - 20.0 and _p.velocity.y <= 0.0:
		Input.action_press("jump")
	else:
		Input.action_release("jump")
	for i in v.adet:
		var q: Vector2 = c + v.yer(i, 0.05)
		var u := absf(q.x - p.x) + absf(q.y - p.y) * (1.0 if q.y > p.y - 12.0 else 4.0)
		if u < eu:
			eu = u
			en = i
	var h: Vector2 = c + v.yer(en, 0.1)
	if p.x > a[4] and p.y > a[5] - 45.0 and p.x > c.x:
		_yon(1)
		Input.action_release("jump")
		if _p.is_on_floor():
			Input.action_press("jump")
			_cikis = 0.8
		return
	_yon((h.x - p.x) if absf(h.x - p.x) > 6.0 else 0.0)

## Sınama: sandık/kütüklerin yeri (karo).
func parcalar() -> Array:
	return get_nodes_in_group("parcalar").map(func(s): return [(s.global_position / 4.0).round() / 10.0, s.kati, s.in_pipe])
func kutukler() -> Array:
	return get_nodes_in_group("sandiklar").map(func(s): return (s.global_position / 4.0).round() / 10.0)
