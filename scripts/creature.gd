extends CharacterBody2D
class_name Creature
## Oynanabilir yaratık: Katran.
## KATI  : yürür, zıplar, kol çeker. Izgaralar (katman 2) üstünde durur.
## SIVI  : yavaş akar, zıplayamaz, ızgaralardan ve dar deliklerden geçer.
## Işıkta ısı birikir; ısı dolunca sıvıya döner. Sıvılık süreli: karanlıkta sayaç azalır,
## bitince (üstte yer varsa) tekrar katılaşır. Işık altındaki sıvının sayacı dolu kalır.

signal form_changed(liquid: bool)
signal form_state_changed(new_form: int)
signal finished_level

enum Form { SOLID, LIQUID, GAS }

const SOLID_SIZE := Vector2(28, 50)
const LIQUID_SIZE := Vector2(54, 12)
const GAS_SIZE := Vector2(26, 26)
const MASK_SOLID := 1 | 2
const MASK_LIQUID := 1
const MASK_GAS := 1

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
## Sıvı haldeyken sürekli ısıda gaza buharlaşma süresi (sn).
@export var boil_time := 1.6
## Gaz kalma süresi (sn), ısı dışında sayılır.
@export var gas_duration := 4.5
@export var speed_gas := 190.0
@export var gas_rise_speed := -135.0

var form := Form.SOLID
var heat := 0.0
var boil := 0.0
var liquid_left := 0.0
var gas_left := 0.0
var in_light := false
var in_heater := false
var facing := 1.0
var respawn_point := Vector2.ZERO
var finished := false
var in_pipe := false

var _shape: RectangleShape2D
var _col: CollisionShape2D
var _t := 0.0
var _walk := 0.0
var _last_step := 0
var _melt_vis := 0.0
var _squash := 0.0
var _blink_t := 3.0
var _coyote := 0.0
var _jump_buf := 0.0
var _was_floor := true
var _drips: Array[Dictionary] = []
var _steam: Array[Dictionary] = []
var _smoke: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _trans_flash := 0.0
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
	Sfx.start_ambience()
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
	Sfx.start_ambience()

static func _ensure_inputs() -> void:
	var map := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_down": [KEY_S, KEY_DOWN],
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
	if in_pipe:
		in_light = false
		Sfx.set_sizzle(false, 0.0)
		_update_fx(delta)
		queue_redraw()
		return
	in_light = not finished and _check_light()
	if finished:
		Sfx.set_sizzle(false, 0.0)   # bölüm sonu kartında erime / ses sürmesin
	else:
		_update_heat(delta)

	var dir := 0.0 if finished else Input.get_axis("move_left", "move_right")
	if _demo:
		dir = 1.0
	if form == Form.GAS:
		velocity.x = move_toward(velocity.x, dir * speed_gas, accel * 0.75 * delta)
		if dir != 0.0:
			facing = signf(dir)
		var vy_target := gas_rise_speed
		if not finished:
			if Input.is_action_pressed("jump"):
				vy_target = -220.0
			elif Input.is_action_pressed("move_down"):
				vy_target = 140.0
		velocity.y = move_toward(velocity.y, vy_target, 900.0 * delta)
		move_and_slide()
		if global_position.y > 1400.0 or global_position.y < -1800.0:
			respawn()
		in_heater = false
		_update_fx(delta)
		queue_redraw()
		return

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
		Sfx.play("zipla", -14.0, 0.94, 1.06)
		if _v2:
			_play(["ziplamab_0"], 22.0)
		_coyote = 0.0
	if velocity.y < 0.0 and not Input.is_action_pressed("jump"):
		velocity.y += gravity * delta * 1.2

	if not is_on_floor():
		_fall_v = maxf(_fall_v, velocity.y)
		_air_t += delta
	move_and_slide()
	if form == Form.SOLID and absf(dir) > 0.1 and is_on_floor():
		for i in get_slide_collision_count():
			var col := get_slide_collision(i)
			var collider := col.get_collider()
			if collider and collider.has_method("try_push"):
				var normal := col.get_normal()
				if absf(normal.x) > 0.5 and signf(-normal.x) == signf(dir):
					collider.try_push(dir, delta)
	if is_on_floor() and not _was_floor:
		_on_land()
		_fall_v = 0.0
	if is_on_floor():
		_air_t = 0.0
	_was_floor = is_on_floor()
	if global_position.y > 1400.0:
		respawn()
	in_heater = false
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
		boil = 0.0
		if in_light or in_heater:
			var rate := 1.0 / melt_time
			if in_heater:
				rate *= 1.8
			heat = minf(1.0, heat + delta * rate)
		else:
			heat = maxf(0.0, heat - delta / cool_time)
		Sfx.set_sizzle(in_light or in_heater, heat)
		if heat >= 1.0:
			_to_liquid()
	elif form == Form.LIQUID:
		Sfx.set_sizzle(in_heater, 0.7 if in_heater else 0.0)
		if in_light or in_heater:
			liquid_left = liquid_duration
			var boil_rate := 1.0 / boil_time
			if in_heater:
				boil_rate *= 2.2
			boil = minf(1.0, boil + delta * boil_rate)
			if boil >= 1.0:
				_to_gas()
		else:
			boil = maxf(0.0, boil - delta * 0.8)
			liquid_left -= delta
			if liquid_left <= 0.0 and not _try_solid():
				liquid_left = 0.0   # üstte yer yok: yer açılana kadar sıvı kal
	else:
		Sfx.set_sizzle(false, 0.0)
		if in_heater:
			gas_left = gas_duration
		elif in_light:
			# Parlak tavan ışığında gaz yoğunlaşıp sıvıya döner
			_gas_condense()
		else:
			gas_left -= delta
			if gas_left <= 0.0:
				# Karanlık cepte yer varsa doğrudan katılaşır, yoksa sıvıya yoğunlaşır
				if not _try_solid():
					_gas_condense()

func _to_liquid() -> void:
	form = Form.LIQUID
	heat = 1.0
	boil = 0.0
	liquid_left = liquid_duration
	_apply_shape(LIQUID_SIZE)
	collision_mask = MASK_LIQUID
	_play(["erime_2", "erime_3", "erime_4", "erime_5"], 11.0)
	Sfx.set_sizzle(false, 0.0)
	Sfx.play("erime", -9.0, 0.92, 1.06)
	_spawn_burst(Vector2(0, -18), 16, 110.0)
	for i in 14:
		_spawn_drip(Vector2(randf_range(-14, 14), randf_range(-40, -10)), Vector2(randf_range(-90, 90), randf_range(-120, 0)), randf_range(1.5, 3.5))
	form_changed.emit(true)
	form_state_changed.emit(form)

func _to_gas() -> void:
	form = Form.GAS
	heat = 1.0
	boil = 1.0
	gas_left = gas_duration
	_apply_shape(GAS_SIZE)
	collision_mask = MASK_GAS
	velocity.y = minf(velocity.y, -90.0)
	Sfx.set_sizzle(false, 0.0)
	Sfx.play("erime", -8.0, 1.25, 1.45)
	_spawn_burst(Vector2(0, -10), 22, 150.0)
	for i in 14:
		_smoke.append({
			"p": global_position + Vector2(randf_range(-18, 18), randf_range(-18, 4)),
			"v": Vector2(randf_range(-50, 50), randf_range(-110, -40)),
			"r": randf_range(5.0, 11.0),
			"life": randf_range(0.6, 1.1)
		})
	form_changed.emit(false)
	form_state_changed.emit(form)

func _gas_condense() -> void:
	form = Form.LIQUID
	heat = 0.85
	boil = 0.0
	liquid_left = 2.0
	_apply_shape(LIQUID_SIZE)
	collision_mask = MASK_LIQUID
	Sfx.play("katilasma", -12.0, 1.1, 1.25)
	_spawn_burst(Vector2(0, -12), 14, 90.0)
	for i in 10:
		_spawn_drip(Vector2(randf_range(-14, 14), randf_range(-20, -4)), Vector2(randf_range(-60, 60), randf_range(10, 80)), randf_range(1.4, 2.8))
	form_changed.emit(true)
	form_state_changed.emit(form)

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
	Sfx.play("katilasma", -10.0, 0.92, 1.04)
	_spawn_burst(Vector2(0, -24), 14, 95.0)
	form_changed.emit(false)
	form_state_changed.emit(form)
	return true

func _spawn_burst(local_center: Vector2, count: int, speed: float) -> void:
	_trans_flash = 1.0
	for i in count:
		var ang := TAU * float(i) / float(count) + randf_range(-0.2, 0.2)
		var spd := randf_range(speed * 0.4, speed)
		_bursts.append({
			"p": global_position + local_center,
			"v": Vector2.from_angle(ang) * spd,
			"r": randf_range(1.6, 3.8),
			"life": randf_range(0.28, 0.55),
			"max_life": 0.55
		})

func trigger_electric_shock() -> void:
	if form == Form.SOLID or form == Form.GAS or finished:
		return
	Sfx.play("lamba", -6.0, 1.3, 1.6, 40)
	_spawn_burst(Vector2(0, -12), 20, 180.0)
	respawn()

func trigger_laser_kill() -> void:
	if form == Form.GAS or finished:
		return
	Sfx.play("erime", -6.0, 1.4, 1.7, 40)
	_spawn_burst(Vector2(0, -16), 24, 210.0)
	respawn()

func force_gas() -> void:
	if finished:
		return
	if form != Form.GAS:
		_to_gas()
	else:
		gas_left = gas_duration

func force_solid() -> void:
	if finished or form == Form.SOLID:
		return
	if not _try_solid():
		_gas_condense()

func teleport_to(target_pos: Vector2) -> void:
	in_pipe = false
	velocity = Vector2.ZERO
	global_position = target_pos
	_spawn_burst(Vector2(0, -20), 20, 140.0)

func _on_land() -> void:
	if _fall_v > 180.0:
		if form == Form.LIQUID:
			Sfx.play("erime", -15.0, 0.85, 1.05, 120)
		else:
			Sfx.play("inis", lerpf(-18.0, -9.0, clampf(_fall_v / 600.0, 0.0, 1.0)), 0.9, 1.08, 100)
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
	in_pipe = false
	in_heater = false
	global_position = respawn_point
	velocity = Vector2.ZERO
	form = Form.SOLID
	heat = 0.0
	boil = 0.0
	gas_left = 0.0
	liquid_left = 0.0
	_melt_vis = 0.0
	_seq = []
	_squash = 0.0
	_fall_v = 0.0
	_air_t = 0.0
	_was_floor = true
	_coyote = 0.0
	_jump_buf = 0.0
	_smoke.clear()
	_bursts.clear()
	_drips.clear()
	_steam.clear()
	Sfx.set_sizzle(false, 0.0)
	_apply_shape(SOLID_SIZE)
	collision_mask = MASK_SOLID
	get_tree().call_group("heavy_crates", "reset_to_start")
	form_changed.emit(false)
	form_state_changed.emit(form)

func finish() -> void:
	if finished:
		return
	finished = true
	finished_level.emit()

# ---------------------------------------------------------------- görsel

func _spawn_drip(local_from: Vector2, vel: Vector2, r: float) -> void:
	_drips.append({"p": global_position + local_from, "v": vel, "r": r, "life": 0.9, "floor": global_position.y})

func _update_fx(delta: float) -> void:
	_trans_flash = move_toward(_trans_flash, 0.0, delta * 3.5)
	var target := 1.0 if form == Form.LIQUID else heat * 0.35
	_melt_vis = move_toward(_melt_vis, target, delta * (3.5 if form == Form.LIQUID else 2.0))
	_seq_t += delta
	_walk += absf(velocity.x) * delta * (0.045 if form == Form.SOLID else 0.06)
	var step_idx := int(_walk * 0.5)
	if form != Form.GAS and is_on_floor() and absf(velocity.x) > 18.0 and step_idx != _last_step:
		_last_step = step_idx
		if form == Form.SOLID:
			Sfx.play("adim", -16.0, 0.88, 1.12, 160)
		else:
			Sfx.play("sivi_hareket", -18.0, 0.85, 1.05, 220)
	if _mat:
		_mat.set_shader_parameter("heat", heat if form == Form.SOLID else 0.0)
		_mat.set_shader_parameter("liquid", 1.0 if form == Form.LIQUID else 0.0)
	_squash = move_toward(_squash, 0.0, delta * 5.0)
	_blink_t -= delta
	if _blink_t < 0.0:
		_blink_t = randf_range(2.5, 5.5)

	var h := _shape.size.y
	if form == Form.GAS:
		if randf() < 26.0 * delta:
			_smoke.append({
				"p": global_position + Vector2(randf_range(-10, 10), randf_range(-20, -4)),
				"v": Vector2(randf_range(-18, 18) - velocity.x * 0.15, randf_range(-55, -20)),
				"r": randf_range(5.0, 12.0),
				"life": randf_range(0.45, 0.85)
			})
	else:
		var rate := heat * 16.0 if form == Form.SOLID else (5.0 if absf(velocity.x) > 10.0 else 0.6)
		if randf() < rate * delta:
			_spawn_drip(Vector2(randf_range(-12, 12), -h * randf_range(0.2, 0.8)), Vector2(randf_range(-15, 15), 0), randf_range(1.2, 2.8))
	if (in_light or in_heater or boil > 0.25) and randf() < 12.0 * delta:
		_steam.append({"p": global_position + Vector2(randf_range(-12, 12), -h), "v": Vector2(randf_range(-14, 14), randf_range(-65, -28)), "life": 1.0})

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
	for sm in _smoke:
		sm["p"] = sm["p"] + sm["v"] * delta
		sm["r"] = sm["r"] + delta * 9.0
		sm["life"] = sm["life"] - delta
	_smoke = _smoke.filter(func(sm): return sm["life"] > 0.0)
	for b in _bursts:
		b["v"] = b["v"] * (1.0 - 3.2 * delta)
		b["p"] = b["p"] + b["v"] * delta
		b["life"] = b["life"] - delta
	_bursts = _bursts.filter(func(b): return b["life"] > 0.0)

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
	for sm in _smoke:
		var lp := to_local(sm["p"])
		var a := clampf(sm["life"] * 0.55, 0.0, 0.55)
		draw_circle(lp, sm["r"], Pal.g(0.18, a), true, -1.0, true)
		draw_arc(lp, sm["r"], 0.0, TAU, 12, Pal.g(0.65, a * 0.45), 1.0, true)
	for b in _bursts:
		var lp := to_local(b["p"])
		var f := clampf(b["life"] / b["max_life"], 0.0, 1.0)
		draw_circle(lp, b["r"] * f, Pal.g(Pal.NEON * 1.2, f), true, -1.0, true)
	if _trans_flash > 0.01:
		draw_arc(Vector2(0, -_shape.size.y * 0.5), 14.0 + (1.0 - _trans_flash) * 26.0, 0.0, TAU, 24, Pal.g(Pal.NEON * 1.3, _trans_flash * 0.7), 2.0, true)
	if form == Form.GAS:
		_draw_gas()
		return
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

func _draw_gas() -> void:
	var c := Vector2(0.0, -13.0)
	# Dönen duman bulutu lobları
	for i in 6:
		var ang := _t * (1.8 + 0.3 * float(i % 2)) + TAU * float(i) / 6.0
		var off := Vector2(cos(ang) * 8.0, sin(ang * 1.3) * 6.0)
		var r := 9.0 + sin(_t * 4.0 + float(i)) * 2.5
		draw_circle(c + off, r, Pal.g(0.08, 0.72), true, -1.0, true)
		draw_arc(c + off, r, 0.0, TAU, 14, Pal.g(Pal.RIM, 0.25), 1.0, true)
	# Merkez karanlık çekirdek
	draw_circle(c, 10.5, Pal.g(Pal.BODY, 0.88), true, -1.0, true)
	draw_arc(c, 10.5, 0.0, TAU, 18, Pal.g(Pal.NEON * 0.9, 0.45), 1.2, true)
	# Parlayan gaz gözleri
	var ex := facing * 3.0
	for k in [-1.0, 1.0]:
		draw_circle(c + Vector2(ex + k * 4.2, -1.5), 2.1, Pal.g(Pal.NEON * 1.35), true, -1.0, true)
