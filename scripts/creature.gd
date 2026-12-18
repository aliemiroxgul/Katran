extends CharacterBody2D
class_name Creature
## Oynanabilir yaratık: Katran.
## KATI  : yürür, zıplar, kol çeker. Izgaralar (katman 2) üstünde durur.
## SIVI  : yavaş akar, zıplayamaz, ızgaralardan ve dar deliklerden geçer.
## Işıkta ısı birikir; ısı dolunca sıvıya döner. Sıvılık süreli: karanlıkta sayaç azalır,
## bitince (üstte yer varsa) tekrar katılaşır. Işık altındaki sıvının sayacı dolu kalır.

signal form_changed(liquid: bool)
signal finished_level

enum Form { SOLID, LIQUID }

const SOLID_SIZE := Vector2(28, 50)
const LIQUID_SIZE := Vector2(54, 12)
const MASK_SOLID := 1 | 2
const MASK_LIQUID := 1

@export var speed_solid := 240.0
@export var speed_liquid := 150.0
@export var accel := 1900.0
@export var jump_velocity := -560.0
@export var gravity := 1500.0
## Tam ışıkta erimek için gereken süre (sn).
@export var melt_time := 1.3
## Karanlıkta ısının sıfırlanma süresi (sn).
@export var cool_time := 2.5
## Sıvı kalma süresi (sn), karanlıkta sayılır.
@export var liquid_duration := 5.0

var form := Form.SOLID
var heat := 0.0
var liquid_left := 0.0
var in_light := false
var facing := 1.0
var respawn_point := Vector2.ZERO
var finished := false

var _shape: RectangleShape2D
var _col: CollisionShape2D
var _t := 0.0
var _walk := 0.0
var _melt_vis := 0.0
var _squash := 0.0
var _blink_t := 3.0
var _coyote := 0.0
var _jump_buf := 0.0
var _was_floor := true
var _drips: Array[Dictionary] = []
var _steam: Array[Dictionary] = []
var _demo := false
var _seq: Array[String] = []
var _seq_t := 0.0
var _seq_fps := 10.0
var _mat: ShaderMaterial
var _has_art := false

## Kare aileleri ve dünya ölçekleri (sheet piksel -> dünya pikseli).
## Codex 6.3 sheet'leri (bekleme, yurumeb, ziplamab, inis, surunmeb, damla, cekme, irkilme) varsa
## onlar, yoksa ilk set (yurume, ziplama, surunme) kullanılır. Ölçekler kafa boyu eşit olsun diye ayarlı.
const ART_SCALE := {"yurume": 0.188, "ziplama": 0.188, "erime": 0.171, "surunme": 0.25,
	"bekleme": 0.207, "yurumeb": 0.207, "ziplamab": 0.212, "inis": 0.2, "surunmeb": 0.262,
	"damla": 0.2, "cekme": 0.131, "irkilme": 0.127}
var _v2 := false          # yeni animasyon seti yüklü mü
var _fall_v := 0.0        # son havadaki düşüş hızı (iniş sertliği için)
var _air_t := 0.0

func _ready() -> void:
	_ensure_inputs()
	add_to_group("player")
	collision_layer = 4
	collision_mask = MASK_SOLID
	floor_snap_length = 6.0
	_shape = RectangleShape2D.new()
	_col = CollisionShape2D.new()
	_col.shape = _shape
	add_child(_col)
	_apply_shape(SOLID_SIZE)
	respawn_point = global_position
	_has_art = Pal.tex("kare/yurume_0") != null
	_v2 = Pal.tex("kare/yurumeb_0") != null and Pal.tex("kare/surunmeb_0") != null
	if _has_art:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/katran.gdshader")
		material = _mat
	for a in OS.get_cmdline_user_args():
		if a == "--demo":
			_demo = true
		elif a.begins_with("--spawn="):
			var xy := a.substr(8).split(",")
			global_position = Vector2(float(xy[0]), float(xy[1]))
			respawn_point = global_position

static func _ensure_inputs() -> void:
	var map := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE, KEY_W, KEY_UP],
		"interact": [KEY_E],
		"restart": [KEY_R],
	}
	for action in map:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)

func _apply_shape(s: Vector2) -> void:
	_shape.size = s
	_col.position = Vector2(0, -s.y * 0.5)

# ---------------------------------------------------------------- fizik

func _physics_process(delta: float) -> void:
	_t += delta
	if Input.is_action_just_pressed("restart") and not finished:
		respawn()
	in_light = _check_light()
	_update_heat(delta)

	var dir := 0.0 if finished else Input.get_axis("move_left", "move_right")
	if _demo:
		dir = 1.0
	var spd := speed_solid * lerpf(1.0, 0.6, heat) if form == Form.SOLID else speed_liquid
	velocity.x = move_toward(velocity.x, dir * spd, accel * delta)
	if dir != 0.0:
		facing = signf(dir)

	if is_on_floor():
		_coyote = 0.1
	else:
		_coyote -= delta
		velocity.y = minf(velocity.y + gravity * delta, 1100.0)
	_jump_buf -= delta
	if Input.is_action_just_pressed("jump") and not finished:
		_jump_buf = 0.12
	if form == Form.SOLID and _jump_buf > 0.0 and _coyote > 0.0:
		velocity.y = jump_velocity * lerpf(1.0, 0.8, heat)
		_jump_buf = 0.0
		if _v2:
			_play(["ziplamab_0"], 22.0)
		_coyote = 0.0
	if velocity.y < 0.0 and not Input.is_action_pressed("jump"):
		velocity.y += gravity * delta * 1.2

	if not is_on_floor():
		_fall_v = maxf(_fall_v, velocity.y)
		_air_t += delta
	move_and_slide()
	if is_on_floor() and not _was_floor:
		_on_land()
		_fall_v = 0.0
	if is_on_floor():
		_air_t = 0.0
	_was_floor = is_on_floor()
	if global_position.y > 1400.0:
		respawn()
	_update_fx(delta)
	queue_redraw()

func _check_light() -> bool:
	var p := global_position + Vector2(0, -_shape.size.y * 0.5)
	for l in get_tree().get_nodes_in_group("lamps"):
		if l.illuminates(p):
			return true
	return false

func _update_heat(delta: float) -> void:
	if form == Form.SOLID:
		if in_light:
			heat = minf(1.0, heat + delta / melt_time)
		else:
			heat = maxf(0.0, heat - delta / cool_time)
		if heat >= 1.0:
			_to_liquid()
	else:
		if in_light:
			liquid_left = liquid_duration
		else:
			liquid_left -= delta
		if liquid_left <= 0.0 and not _try_solid():
			liquid_left = 0.0   # üstte yer yok: yer açılana kadar sıvı kal

func _to_liquid() -> void:
	form = Form.LIQUID
	heat = 1.0
	liquid_left = liquid_duration
	_apply_shape(LIQUID_SIZE)
	collision_mask = MASK_LIQUID
	_play(["erime_2", "erime_3", "erime_4", "erime_5"], 11.0)
	for i in 14:
		_spawn_drip(Vector2(randf_range(-14, 14), randf_range(-40, -10)), Vector2(randf_range(-90, 90), randf_range(-120, 0)), randf_range(1.5, 3.5))
	form_changed.emit(true)

## Dış etkiyle anında erime (pres). Zaten sıvıysa bir şey yapmaz.
func melt_now() -> void:
	if form == Form.SOLID:
		_to_liquid()

func _try_solid() -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = SOLID_SIZE - Vector2(2, 2)
	q.shape = r
	q.transform = Transform2D(0.0, global_position + Vector2(0, -SOLID_SIZE.y * 0.5 - 1.0))
	q.collision_mask = MASK_SOLID
	q.exclude = [get_rid()]
	if not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty():
		return false
	form = Form.SOLID
	heat = 0.4
	_apply_shape(SOLID_SIZE)
	collision_mask = MASK_SOLID
	_squash = 0.8
	_play(["erime_5", "erime_4", "erime_3", "erime_2", "erime_1", "erime_0"], 14.0)
	form_changed.emit(false)
	return true

func _on_land() -> void:
	if not _v2:
		_squash = 1.0
		return
	if form == Form.LIQUID:
		if _fall_v > 300.0:
			_play(["damla_3", "damla_3"], 12.0)
			for i in 8:
				_spawn_drip(Vector2(randf_range(-20, 20), -4), Vector2(randf_range(-160, 160), randf_range(-220, -60)), randf_range(1.2, 2.6))
	elif _fall_v > 520.0:
		_play(["inis_0", "inis_1", "inis_1", "inis_2", "inis_3"], 16.0)
		_squash = 0.4
	elif _fall_v > 250.0:
		_play(["inis_0", "inis_3"], 14.0)

## Kol çekme animasyonu (lever.gd çağırır).
func play_pull() -> void:
	if _v2:
		_play(["cekme_0", "cekme_1", "cekme_2", "cekme_2", "cekme_3", "cekme_3"], 9.0)

func _play(frames: Array[String], fps: float) -> void:
	_seq = frames
	_seq_t = 0.0
	_seq_fps = fps

func _current_frame() -> String:
	if not _seq.is_empty():
		var i := int(_seq_t * _seq_fps)
		if i < _seq.size():
			return _seq[i]
		_seq = []
	var moving := absf(velocity.x) > 12.0
	if _v2:
		return _frame_v2(moving)
	if form == Form.LIQUID:
		return "surunme_%d" % (int(_walk) % 4) if moving else "surunme_0"
	if not is_on_floor():
		return "ziplama_1" if velocity.y < -120.0 else "ziplama_2"
	if _squash > 0.55:
		return "ziplama_0"
	if heat > 0.55:
		return "erime_1"
	return "yurume_%d" % (int(_walk) % 6) if moving else "yurume_0"

func _frame_v2(moving: bool) -> String:
	if form == Form.LIQUID:
		if not is_on_floor() and _air_t > 0.05:
			if velocity.y < 250.0:
				return "damla_0"
			return "damla_1" if velocity.y < 600.0 else "damla_2"
		return "surunmeb_%d" % (int(_walk * 1.1) % 6) if moving else "surunmeb_%d" % [0, 5][int(_t * 1.5) % 2]
	if not is_on_floor() and _air_t > 0.04:
		var vy := velocity.y
		if vy < -330.0:
			return "ziplamab_1"
		if vy < -90.0:
			return "ziplamab_2"
		if vy < 120.0:
			return "ziplamab_3"
		return "ziplamab_4" if vy < 420.0 else "ziplamab_5"
	if heat > 0.5 and in_light and absf(velocity.x) < 70.0:
		return "irkilme_%d" % clampi(int((heat - 0.5) / 0.5 * 4.0), 0, 3)
	if moving:
		return "yurumeb_%d" % (int(_walk * 1.33) % 8)
	return "bekleme_%d" % (int(_t * 5.0) % 6)

func respawn() -> void:
	global_position = respawn_point
	velocity = Vector2.ZERO
	form = Form.SOLID
	heat = 0.0
	_melt_vis = 0.0
	_apply_shape(SOLID_SIZE)
	collision_mask = MASK_SOLID

func finish() -> void:
	if finished:
		return
	finished = true
	finished_level.emit()

# ---------------------------------------------------------------- görsel

func _spawn_drip(local_from: Vector2, vel: Vector2, r: float) -> void:
	_drips.append({"p": global_position + local_from, "v": vel, "r": r, "life": 0.9, "floor": global_position.y})

func _update_fx(delta: float) -> void:
	var target := 1.0 if form == Form.LIQUID else heat * 0.35
	_melt_vis = move_toward(_melt_vis, target, delta * (3.5 if form == Form.LIQUID else 2.0))
	_seq_t += delta
	_walk += absf(velocity.x) * delta * (0.045 if form == Form.SOLID else 0.06)
	if _mat:
		_mat.set_shader_parameter("heat", heat if form == Form.SOLID else 0.0)
		_mat.set_shader_parameter("liquid", 1.0 if form == Form.LIQUID else 0.0)
	_squash = move_toward(_squash, 0.0, delta * 5.0)
	_blink_t -= delta
	if _blink_t < 0.0:
		_blink_t = randf_range(2.5, 5.5)

	var h := _shape.size.y
	var rate := heat * 16.0 if form == Form.SOLID else (5.0 if absf(velocity.x) > 10.0 else 0.6)
	if randf() < rate * delta:
		_spawn_drip(Vector2(randf_range(-12, 12), -h * randf_range(0.2, 0.8)), Vector2(randf_range(-15, 15), 0), randf_range(1.2, 2.8))
	if in_light and randf() < 10.0 * delta:
		_steam.append({"p": global_position + Vector2(randf_range(-12, 12), -h), "v": Vector2(randf_range(-10, 10), randf_range(-50, -25)), "life": 1.0})

	for d in _drips:
		d["v"] = d["v"] + Vector2(0, 900.0 * delta)
		d["p"] = d["p"] + d["v"] * delta
		d["life"] = d["life"] - delta
		if d["p"].y >= d["floor"]:
			d["life"] = 0.0
	_drips = _drips.filter(func(d): return d["life"] > 0.0)
	for s in _steam:
		s["p"] = s["p"] + s["v"] * delta
		s["life"] = s["life"] - delta * 0.8
	_steam = _steam.filter(func(s): return s["life"] > 0.0)

func _outline(w: float, h: float, m: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 36
	var p := lerpf(2.4, 3.4, m)
	var legs := 1.0 - m
	var lean := facing * legs * 4.0 * clampf(absf(velocity.x) / 200.0, 0.0, 1.0)
	var hx := facing * w * 0.18
	for i in n + 1:
		var th := PI * float(i) / n
		var c := cos(th)
		var s := sin(th)
		var x := w * 0.5 * signf(c) * pow(absf(c), 2.0 / p)
		var y := -h * pow(s, 2.0 / p)
		y -= legs * 7.0 * exp(-pow((x - hx) / (w * 0.26), 2.0))          # öne eğik kafa
		y += legs * 3.0 * exp(-pow((x + hx * 1.7) / (w * 0.18), 2.0))    # kambur sırt
		var wob := sin(th * 6.0 + _t * 3.2) * (0.7 + m * 1.4) + sin(th * 11.0 - _t * 5.0) * 0.6 * (m + heat * 0.5)
		x += wob * c * 0.6 + lean * s * s
		y += wob * s * 0.5
		pts.append(Vector2(x, y))
	# alt kenar: iki kısa bacak (sıvıda düzleşir)
	var ll := maxf(0.0, sin(_walk)) * 5.0 * legs
	var lr := maxf(0.0, -sin(_walk)) * 5.0 * legs
	pts.append(Vector2(-w * 0.42, -ll))
	pts.append(Vector2(-w * 0.12, -ll))
	pts.append(Vector2(0.0, -9.0 * legs))
	pts.append(Vector2(w * 0.12, -lr))
	pts.append(Vector2(w * 0.42, -lr))
	return pts

func _draw() -> void:
	if _has_art:
		_draw_art()
		return
	var m := _melt_vis
	var h := lerpf(52.0, 11.0, m) * (1.0 - _squash * 0.14)
	var w := lerpf(30.0, 60.0, m) * (1.0 + _squash * 0.12)
	var pts := _outline(w, h, m)
	var rim_v := Pal.RIM * (1.0 + heat * 0.9)
	var rim := Pal.g(rim_v, 0.35 + heat * 0.55)

	# buhar (arkada)
	for s in _steam:
		draw_circle(to_local(s["p"]), 3.0 + (1.0 - s["life"]) * 6.0, Pal.g(0.8, 0.08 * s["life"]), true, -1.0, true)

	draw_colored_polygon(pts, Pal.g(Pal.BODY))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, rim, 1.6, true)

	# sıcakken gövdede parlayan "çatlak" damarları
	if heat > 0.05:
		var cv := Pal.g(1.2 * heat, 0.5 * heat)
		for k in 3:
			var x0 := (k - 1) * w * 0.22
			var a := Vector2(x0, -h * 0.75)
			var b := Vector2(x0 + sin(_t * 2.0 + k) * 3.0, -h * 0.35)
			draw_line(a, b, cv, 1.0, true)

	# gözler
	var open := 0.12 if _blink_t < 0.12 else 1.0
	var ex := facing * w * 0.2
	var ey := -h * lerpf(0.72, 0.55, m) - (1.0 - m) * 5.0
	var er := lerpf(2.6, 1.7, m)
	for k in [-1.0, 1.0]:
		draw_set_transform(Vector2(ex + k * 5.5 + facing * 1.5, ey), 0.0, Vector2(1.0, open))
		draw_circle(Vector2.ZERO, er, Pal.g(Pal.NEON * 1.2), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

	# damlalar
	for d in _drips:
		var lp := to_local(d["p"])
		draw_circle(lp, d["r"], Pal.g(Pal.BODY), true, -1.0, true)
		draw_arc(lp, d["r"], 0.0, TAU, 10, Pal.g(rim_v, 0.4), 1.0, true)

func _draw_art() -> void:
	var rim_v := Pal.RIM * (1.0 + heat * 0.9)
	for s in _steam:
		draw_circle(to_local(s["p"]), 3.0 + (1.0 - s["life"]) * 6.0, Pal.g(0.8, 0.08 * s["life"]), true, -1.0, true)
	var fname := _current_frame()
	var t := Pal.tex("kare/" + fname)
	if t:
		var sc: float = ART_SCALE[fname.get_slice("_", 0)]
		var sz := t.get_size() * sc
		var breath := 1.0
		if fname == "yurume_0" and not _v2:
			breath = 1.0 + sin(_t * 2.4) * 0.018
		var sq := Vector2(1.0 + _squash * 0.08, 1.0 - _squash * 0.06)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing * sq.x, sq.y * breath))
		draw_texture_rect(t, Rect2(-sz.x * 0.5, -sz.y + 4.0 * sc, sz.x, sz.y), false)
		draw_set_transform(Vector2.ZERO)
	for d in _drips:
		var lp := to_local(d["p"])
		draw_circle(lp, d["r"], Pal.g(Pal.BODY), true, -1.0, true)
		draw_arc(lp, d["r"], 0.0, TAU, 10, Pal.g(rim_v, 0.35), 1.0, true)
