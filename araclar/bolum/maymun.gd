extends SceneTree
## Rastgele oyuncu: bir odayı düşünmeden geçmek ne kadar sürüyor?  -- level_06 oda_no sure tohum
## Her 45 sn'de bir (ya da ölünce) odayı baştan alır. Çıktı: kaçıncı saniyede geçti ve son denemede ne yaptı.
var _p: Creature
var _w: Node
var _o: Dictionary
var _oda: Array
var _i := 0
var _sure := 600.0
var _t := 0.0
var _dt := 0.0
var _at := 0.0
var _as := 0.0
var _ey := ""
var _log := []
var _ad := ""
var _basla := 0
var _son := Vector2.ZERO
var _r := RandomNumberGenerator.new()

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_ad = a[0]
	_i = int(a[1])
	_sure = float(a[2])
	_r.seed = int(a[3]) if a.size() > 3 else 1
	_oda = JSON.parse_string(FileAccess.get_file_as_string("res://araclar/bolum/plan/%s.json" % _ad))["oda"]
	_o = _oda[_i]
	var inst := (load("res://scenes/%s.tscn" % _ad) as PackedScene).instantiate()
	root.add_child(inst)
	current_scene = inst
	_w = inst.get_node("World")
	_p = _w.get_node("Katran")

func _bas(a: String, v: bool) -> void:
	if v: Input.action_press(a)
	else: Input.action_release(a)

func _bastan() -> void:
	for a in ["move_left", "move_right", "move_down", "jump", "interact", "parca"]:
		_bas(a, false)
	_p.kilitli = false
	_p.nisanda = false
	_p.in_pipe = false
	_p.respawn_point = Vector2(_o["x"], _o["y"])
	_p.respawn()
	_dt = 0.0
	_log = []
	_at = _as

func _sec() -> void:
	for a in ["move_left", "move_right", "move_down", "jump", "interact", "parca"]:
		_bas(a, false)
	var z := _r.randf()
	_at = 0.0
	if z < 0.34: _ey = "sag"; _as = _r.randf_range(0.15, 1.6)
	elif z < 0.5: _ey = "sol"; _as = _r.randf_range(0.15, 1.2)
	elif z < 0.68: _ey = "sagz"; _as = _r.randf_range(0.4, 0.9)
	elif z < 0.75: _ey = "solz"; _as = _r.randf_range(0.4, 0.9)
	elif z < 0.84: _ey = "q"; _as = 0.25
	elif z < 0.87: _ey = "sq"; _as = 0.25
	elif z < 0.94: _ey = "e"; _as = 0.25
	else: _ey = "bekle"; _as = _r.randf_range(0.5, 4.0)
	_log.append("%s%.1f@%.1f" % [_ey, _as, (_p.global_position.x - _o["kutu"][0]) / 40.0])

func _physics_process(d: float) -> bool:
	_basla += 1
	if _basla < 5: return false
	if _basla == 5:
		_bastan()
		return false
	_t += d
	_dt += d
	_at += d
	var k := Rect2(_o["kutu"][0], _o["kutu"][1], _o["kutu"][2], _o["kutu"][3])
	var p := _p.global_position + Vector2(0, -20)
	if _p.ascending or _p.finished or (not k.grow(8).has_point(p) and _i + 1 < _oda.size() and Rect2(_oda[_i + 1]["kutu"][0], _oda[_i + 1]["kutu"][1], _oda[_i + 1]["kutu"][2], _oda[_i + 1]["kutu"][3]).has_point(p)):
		print("GECTI %s o%d %.0f sn (deneme %.0f sn): %s" % [_ad, _i + 1, _t, _dt, " ".join(_log.slice(-26))])
		return true
	if _t > _sure:
		print("gecemedi %s o%d %.0f sn" % [_ad, _i + 1, _t])
		return true
	if _dt > 45.0 or not k.grow(400).has_point(p):
		_bastan()
	if _at >= _as:
		_sec()
	match _ey:
		"sag", "sagz": _bas("move_right", true)
		"sol", "solz": _bas("move_left", true)
		"q": _bas("parca", _at < 0.1)
		"sq": _bas("move_down", true); _bas("parca", _at > 0.05 and _at < 0.15)
		"e": _bas("interact", _at < 0.1)
	if _ey.ends_with("z"): _bas("jump", _at < 0.45)
	return false
