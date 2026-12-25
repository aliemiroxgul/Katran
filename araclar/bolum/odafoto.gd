extends SceneTree
## Oda kareleri: -- level_06 klasor [oda:sn ...]  (boşsa her oda 0.8. sn)
var _a: PackedStringArray
var _l: Array = []
var _i := 0
var _t := 0.0
var _kur := false
var _oda: Array
var _p: Creature
func _initialize() -> void:
	_a = OS.get_cmdline_user_args()
	_oda = JSON.parse_string(FileAccess.get_file_as_string("res://araclar/bolum/plan/%s.json" % _a[0]))["oda"]
	var inst := (load("res://scenes/%s.tscn" % _a[0]) as PackedScene).instantiate()
	root.add_child(inst)
	current_scene = inst
	_p = inst.get_node("World/Katran")
	inst.get_node("FX/HUD")._t = 20.0
	for i in _oda.size():
		_l.append([i, 0.9])
	if _a.size() > 2:
		_l = []
		for k in range(2, _a.size()):
			_l.append([int(_a[k].split(":")[0]), float(_a[k].split(":")[1])])
func _process(d: float) -> bool:
	if Engine.get_process_frames() < 10:
		return false
	var o: Dictionary = _oda[_l[_i][0]]
	if not _kur:
		_kur = true
		_t = 0.0
		_p.kilitli = false
		_p.respawn_point = Vector2(o["x"], o["y"])
		_p.respawn()
	_t += d
	if _t > _l[_i][1]:
		var im := root.get_viewport().get_texture().get_image()
		im.resize(960, 540)
		im.save_jpg("%s/%s_%d.jpg" % [_a[1], _a[0], _l[_i][0] + 1], 0.85)
		_kur = false
		_i += 1
	return _i >= _l.size()
