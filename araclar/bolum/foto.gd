extends SceneTree
## Bir bölümden art arda kare alır: -- level_11 klasor x,y,sn x,y,sn ...
var _a: PackedStringArray
var _i := 2
var _t := 0.0
var _p: Creature
var _kur := false
func _initialize() -> void:
	_a = OS.get_cmdline_user_args()
	var inst := (load("res://scenes/%s.tscn" % _a[0]) as PackedScene).instantiate()
	root.add_child(inst)
	current_scene = inst
	_p = inst.get_node("World/Katran")
	if OS.has_environment("HUDSUZ"):
		inst.get_node("FX/HUD").visible = false
func _process(d: float) -> bool:
	if Engine.get_process_frames() < 10:
		return false
	var v := _a[_i].split(",")
	if not _kur:
		_kur = true
		_t = 0.0
		_p.respawn_point = Vector2(float(v[0]), float(v[1]))
		_p.respawn()
		_p.get_node("Camera2D").reset_smoothing()
	_t += d
	if _t > float(v[2]):
		var im := root.get_viewport().get_texture().get_image()
		im.resize(1200, 675)
		im.save_jpg("%s/%s_%02d.jpg" % [_a[1], _a[0], _i - 2], 0.85)
		_kur = false
		_i += 1
	return _i >= _a.size()
