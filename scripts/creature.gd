extends CharacterBody2D
class_name Creature
## Oynanabilir yaratık: Katran.
## KATI  : yürür, zıplar, kol çeker. Izgaralar (katman 2) üstünde durur.
## SIVI  : yavaş akar, zıplayamaz, ızgaralardan ve dar deliklerden geçer.
## Işıkta ısı birikir; ısı dolunca sıvıya döner. Sıvılık süreli: karanlıkta sayaç azalır,
## bitince (üstte yer varsa) tekrar katılaşır.
## GAZ   : ışıkta kalan sıvı buharlaşır. Gaz yükselir, ızgaralardan yukarı süzülür; ışıkta sayacı dolu
##         kalır, karanlıkta sayaç bitince yoğuşup katılaşır (yer yoksa sıvı olarak düşer).

signal form_changed(liquid: bool)
signal finished_level

enum Form { SOLID, LIQUID, GAS }

const SOLID_SIZE := Vector2(28, 50)
const LIQUID_SIZE := Vector2(54, 12)
const GAS_SIZE := Vector2(34, 30)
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
## Işıktaki sıvının buharlaşma süresi (sn).
@export var vapor_time := 1.2
## Gaz kalma süresi (sn), karanlıkta sayılır.
@export var gas_duration := 3.0
@export var speed_gas := 140.0
@export var gas_rise := 120.0
## Gazken W / S ile yükselişi yönlendirme (kayıp damlalar bölümleri: hızlı gaz, boru ve baca).
@export var gaz_kontrol := false

## Boru içinde taşınıyor (liquid_drain_pipe.gd): fizik ve ısı durur.
var in_pipe := false
## Isıtıcı / buhar menfezi üstünde (her fizik adımında yeniden işaretlenir).
var in_heater := false
## Sıcak odada (SicakOda her kare işaretler): katı kendiliğinden erir, sıvı beklemekle katılaşamaz.
var sicak_oda := false
## Rüzgâr bölgesi (Ruzgar) her kare yazar: gaz tam, sıvı ve katı biraz sürüklenir.
var ruzgar := Vector2.ZERO
## Son karede sıcak odada mıydı (ekran yazıları için; sicak_oda her kare sıfırlanır).
var sicakta := false
## Döküm kalıbından kalan serinlik (sn): bu sürede sıcak oda katıyı eritemez.
var serin := 0.0
## Düşman topu değdi (ak_top.gd): bu kadar süre yavaş soğur.
var top_izi := 0.0
## Sıcak odada katının erime süresi (serinlik bitince).
const ODA_ERIME := 1.4

var form := Form.SOLID
var heat := 0.0
var liquid_left := 0.0
var in_light := false
var light_burn := 0.0     # ısınma çarpanı: en güçlü aydınlatan lambanın `burn` değeri
var facing := 1.0
var respawn_point := Vector2.ZERO
var finished := false
var vapor := 0.0          # sıvının buharlaşma ilerlemesi (0..1)
var gas_left := 0.0
var kilitli := false
## Finalde nişan alırken (boss.gd yazar): yürüyemez, zıplayamaz; ışığa karşı açıktır.
var nisanda := false
## Kameranın dışarıdan istenen bakış kayması (boss.gd nişanda depolara baktırır); sıfırsa normal davranış.
var bakis := Vector2.ZERO
## Ak (önsöz, Pal.ters): ışık ısıtır, karanlıkta "heat" donmadır. Donunca son lambaya döner.
@export var don_time := 2.6
var _ak_vis := 0.0
var _don_ses := false
var _don_t := 0.0     # final: kontroller kapalı (ışıklar sönerken)
var ascending := false    # bölüm sonu: ışık sütununda yükseliş
var _ascend_x := 0.0

# --- makineler (Bölüm 11-20): her fizik adımında makine yeniden yazar
## Mıknatıs katıyı tutuyor: beden asili_hedef'e çekilir. Zıplama tuşu bırakır.
var asili := false
var asili_hedef := Vector2.ZERO
var asili_yasak := 0.0
## Piston mancınık fırlattı: yere değene kadar hava kontrolü çok zayıf (yay bozulmasın).
var firlatildi := false
## Buzun üstünde: yavaş hızlanır, yavaş durur.
var kaygan := false
## Bulmaca bölümleri: aynı anda bırakılabilecek parça sayısı (0: yetenek kapalı). OdaYonetici yazar.
var parca_hak := 0
## Kamera odaya oturur (Bolme): bakış kayması yok.
var kamera_sabit := false
var parcalar: Array[Parca] = []

var _shape: RectangleShape2D
var _col: CollisionShape2D
var _t := 0.0
var _walk := 0.0
var _adim := 0.0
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
	"bekleme": 0.207, "yurumeb": 0.214, "ziplamab": 0.25, "inis": 0.188, "surunmeb": 0.262,
	"damla": 0.2, "cekme": 0.131, "irkilme": 0.127, "gaz": 0.19,
	"firlat": 0.146, "firlaty": 0.146}
var _v2 := false          # yeni animasyon seti yüklü mü
var _fall_v := 0.0        # son havadaki düşüş hızı (iniş sertliği için)
var _air_t := 0.0
var _dur_t := 0.0
var _zipladi := false     # havadaysa zıplayarak mı çıktı (kenardan düşüşte/doğuşta yumak pozu gösterilmez)

# --- yumuşak animasyon durumu (yalnız görsel, render hızında güncellenir)
## Kareler arası çapraz geçiş süreleri (sn): aynı aile içinde / aileler arasında.
const XFADE_SAME := 0.001   # ara kareler var; çapraz geçiş çift silüet veriyordu
const XFADE_SWITCH := 0.001   # farklı poz ailesine geçişte çapraz geçiş çift silüet veriyordu; ara kareler yeterli
var _cur_frame := ""
var _prev_frame := ""
var _xfade := 1.0         # 0 -> 1: önceki kare sönüyor
var _xfade_len := XFADE_SWITCH
var _vis_facing := 1.0    # -1..1 arası yumuşak dönüş
var _sq := 0.0            # yay: + basılma (yassı), - esneme (uzun)
var _sq_v := 0.0
var _air_stretch := 0.0
var _tilt := 0.0
var _liq_vis := 0.0
var _heat_vis := 0.0
var _cam: Camera2D
var _cam_off := Vector2.ZERO
var _fx_dirty := false
var _fx: Node2D           # damla/buhar: dünya koordinatında çizilir (interpolasyonla titremesin)
# --- yaratıcı ayrıntılar
var _izler: Array[Dictionary] = []     # zemindeki katran izleri (katı: ayak izi, sıvı: sürünme lekesi)
var _iz_sira := 1.0
var _iz_mesafe := 0.0
var _halkalar: Array[Dictionary] = []  # sert inişte toz halkası
var _toplanma: Array[Dictionary] = []  # yeniden doğuşta etrafından toplanan katran
var _tavan_tozu: Array[Dictionary] = []
var _bos_t := 0.0                      # boşta bekleme süresi
var _bakis_t := 0.0                    # etrafa bakınma (baş çevirme) süresi
var _gaz_vis := 0.0                    # gaz bulutunun görünürlüğü (0..1): belirip söner
var _gaz_puf: Array[Dictionary] = []   # bulutu oluşturan bulutçuklar (yerel, sabit dağılım)
var _gaz_yuk := 0.0                    # yükseliş şiddeti (yumuşak): tümsekleri büyütür
var _gaz_isik := 0.0                   # ışıkta parlama (yumuşak)
var _gaz_kayma := Vector2.ZERO         # hareketin geride bıraktığı eğilme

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
	var sh := get_tree().current_scene
	if sh and sh.has_meta("ters_baslar"):
		Pal.ters = bool(sh.get_meta("ters_baslar"))
	_has_art = Pal.tex("kare/yurume_0") != null
	_v2 = Pal.tex("kare/yurumeb_0") != null and Pal.tex("kare/surunmeb_0") != null
	if _has_art:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/katran.gdshader")
		material = _mat
	_cam = get_node_or_null("Camera2D")
	_fx = Node2D.new()
	_fx.top_level = true
	_fx.z_index = -1
	add_child(_fx)
	_fx.draw.connect(_draw_fx)
	add_child(BoyaAtici.new())   # boya (renk damlası) fırlatma: her bölümde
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
		"move_down": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE, KEY_W, KEY_UP],
		"interact": [KEY_E],
		"parca": [KEY_Q],
		"restart": [KEY_R],
	}
	# oyun kolu: yön tuşları / sol çubuk, A zıpla, X kullan, Back son nokta
	var kol := {
		"move_left": [JOY_BUTTON_DPAD_LEFT],
		"move_right": [JOY_BUTTON_DPAD_RIGHT],
		"move_down": [JOY_BUTTON_DPAD_DOWN],
		"jump": [JOY_BUTTON_A, JOY_BUTTON_DPAD_UP],
		"interact": [JOY_BUTTON_X],
		"parca": [JOY_BUTTON_Y],
		"restart": [JOY_BUTTON_BACK],
	}
	var eksen := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0]}
	for action in map:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.35)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
		for b in kol[action]:
			var jb := InputEventJoypadButton.new()
			jb.button_index = b
			jb.device = -1
			InputMap.action_add_event(action, jb)
		if eksen.has(action):
			var jm := InputEventJoypadMotion.new()
			jm.axis = eksen[action][0]
			jm.axis_value = eksen[action][1]
			jm.device = -1
			InputMap.action_add_event(action, jm)

func _apply_shape(s: Vector2) -> void:
	_shape.size = s
	_col.position = Vector2(0, -s.y * 0.5)
	if is_inside_tree() and not ascending:
		_yerlestir()

## Biçim değişince yeni gövde duvara/kasaya gömülebilir: en yakın boş yere (önce yatay, sonra yukarı) kaydır.
func _yerlestir() -> void:
	if not _carpisiyor(Vector2.ZERO):
		return
	for d in [2, 4, 6, 8, 11, 14, 18, 22, 27, 32]:
		for o in [Vector2(d, 0), Vector2(-d, 0), Vector2(0, -d)]:
			if not _carpisiyor(o):
				global_position += o
				reset_physics_interpolation()
				return

func _carpisiyor(ofs: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = _shape.size - Vector2(1, 1)
	q.shape = r
	q.transform = Transform2D(0.0, global_position + ofs + _col.position)
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()

# ---------------------------------------------------------------- fizik

func _process(delta: float) -> void:
	_t += delta
	_update_fx(delta)
	queue_redraw()
	if not _drips.is_empty() or not _steam.is_empty() or _fx_dirty:
		_fx.queue_redraw()
		_fx_dirty = not _drips.is_empty() or not _steam.is_empty()

func _physics_process(delta: float) -> void:
	if ascending:
		_ascend_step(delta)
		return
	if Oyun.tus("restart") and not finished and not kilitli:
		respawn()
	if parca_hak > 0 and Oyun.tus("parca") and not finished and not kilitli:
		_parca_tusu()
	if in_pipe:
		in_light = false
		_update_camera(delta)
		return
	in_light = _check_light()
	_update_heat(delta)
	in_heater = false
	sicakta = sicak_oda
	sicak_oda = false

	var dir := 0.0 if (finished or kilitli or nisanda or _don_t > 0.0) else Input.get_axis("move_left", "move_right")
	if _demo:
		dir = 1.0
	var spd := speed_solid * lerpf(1.0, 0.6, heat) if form == Form.SOLID else (speed_liquid if form == Form.LIQUID else speed_gas)
	var ruz := ruzgar * (1.0 if form == Form.GAS else (0.35 if form == Form.LIQUID else 0.22))
	ruzgar = Vector2.ZERO
	var ivme := accel * ((0.08 if dir != 0.0 else 0.0) if firlatildi else (0.24 if kaygan and is_on_floor() else 1.0))
	kaygan = false
	velocity.x = move_toward(velocity.x, dir * spd + ruz.x, ivme * delta)
	if dir != 0.0:
		if signf(dir) != facing and is_on_floor():
			_sq_v += 1.2    # dönüşte gövde hafifçe basılır
		facing = signf(dir)

	if form == Form.GAS:
		# gaz: yerçekimi yok, yavaşça yükselir, hafifçe salınır
		var vy_hedef := -gas_rise + sin(_t * 2.3) * 18.0 + ruz.y
		if gaz_kontrol and not finished and not kilitli:
			if Input.is_action_pressed("jump"):
				vy_hedef = -220.0
			elif Input.is_action_pressed("move_down"):
				vy_hedef = 140.0
		velocity.y = move_toward(velocity.y, vy_hedef, (900.0 if gaz_kontrol else 520.0) * delta)
		_coyote = 0.0
	elif is_on_floor():
		_coyote = 0.1
	else:
		_coyote -= delta
		velocity.y = minf(velocity.y + gravity * delta, 1100.0)
	_jump_buf -= delta
	if Oyun.tus("jump") and not finished and not kilitli and not nisanda:
		_jump_buf = 0.12
	if form == Form.SOLID and _jump_buf > 0.0 and _coyote > 0.0 and not finished and not kilitli and not (Pal.ters and heat > 0.8) and _don_t <= 0.0:
		velocity.y = jump_velocity * lerpf(1.0, 0.8, heat)
		_jump_buf = 0.0
		Ses.cal("zipla", global_position)
		_zipladi = true
		if _v2:
			_seq = ["ziplamab_0", "ziplamab_1"]   # çömelme -> ara kare; sonra havada k>=1.5 (kolları başın üstündeki ince kare atlanır)
			_seq_t = 0.0
			_seq_fps = 30.0
		_coyote = 0.0
		_sq_v -= 4.0      # kalkışta yukarı esneme
		for i in 3:
			_spawn_drip(Vector2(randf_range(-10, 10), -3), Vector2(randf_range(-70, 70), randf_range(-140, -60)), randf_range(1.0, 2.0))
	if form != Form.GAS and velocity.y < 0.0 and not firlatildi and not Input.is_action_pressed("jump"):
		velocity.y += gravity * delta * 1.2

	if not is_on_floor():
		_fall_v = maxf(_fall_v, velocity.y)
		_air_t += delta
	asili_yasak = maxf(0.0, asili_yasak - delta)
	if asili and form == Form.SOLID and not finished and not kilitli:
		if Oyun.tus("jump"):
			asili_yasak = 0.8   # kendini bıraktı
			velocity = Vector2(dir * spd, 0.0)
			_jump_buf = 0.0
			Ses.cal("zipla", global_position, -6.0)
		else:
			velocity = ((asili_hedef - global_position) * 11.0).limit_length(640.0)
			firlatildi = false
	asili = false
	var vy_once := velocity.y
	move_and_slide()
	if firlatildi and (is_on_floor() or form == Form.GAS):
		firlatildi = false
	if form == Form.SOLID and dir != 0.0 and is_on_floor():
		_kasa_it(dir, delta)
	if vy_once < -20.0 and is_on_ceiling():
		_kose_duzelt(vy_once)
	if is_on_floor() and not _was_floor:
		_on_land()
		_fall_v = 0.0
	if is_on_floor():
		_air_t = 0.0
		if form != Form.GAS:
			_adim += absf(velocity.x) * delta
			if _adim > (52.0 if form == Form.SOLID else 72.0):
				_adim = 0.0
				Ses.cal(("ak_adim" if Pal.ters else "adim") if form == Form.SOLID else "sivi_adim", global_position)
				if form == Form.SOLID and not Pal.ters:
					_iz_sira = -_iz_sira
					_iz_birak(global_position + Vector2(_iz_sira * 5.0, 0), 0)
			if form == Form.LIQUID and not Pal.ters:
				_iz_mesafe += absf(velocity.x) * delta
				if _iz_mesafe > 16.0:
					_iz_mesafe = 0.0
					_iz_birak(global_position + Vector2(-facing * 14.0, 0), 1)
	_was_floor = is_on_floor()
	var olum_y := 1400.0
	if _cam and _cam.limit_bottom < 100000:
		olum_y = minf(olum_y, float(_cam.limit_bottom) + 160.0)
	if global_position.y > olum_y:
		respawn()
	_update_camera(delta)

## Q: elde parça varsa olduğu yere bırakır (Katran üstünde kalır), yoksa (ya da S basılıyken) son bırakılanı geri çağırır.
func _parca_tusu() -> void:
	parcalar = parcalar.filter(func(p): return is_instance_valid(p))
	if parcalar.size() >= parca_hak or (Input.is_action_pressed("move_down") and not parcalar.is_empty()):
		parca_topla(false)
		return
	if form != Form.SOLID or not is_on_floor() or in_pipe:
		return
	if test_move(global_transform, Vector2(0, -Parca.KATI.y - 2.0)):
		Ses.cal("menu_geri", null, -8.0)   # tavan alçak: parçanın üstüne sığmaz
		return
	var p := Parca.new()
	get_parent().add_child(p)
	p.global_position = global_position
	for dx in [0.0, 4.0, -4.0]:   # duvara yaslıyken (parça Katran'dan geniş) içine girmesin
		if not p.test_move(Transform2D(0.0, global_position + Vector2(dx, -1.0)), Vector2.ZERO):
			p.global_position.x = global_position.x + dx
			break
	parcalar.append(p)
	global_position.y -= Parca.KATI.y + 1.0
	velocity.y = 0.0
	reset_physics_interpolation()
	_sq_v += 3.0
	Ses.cal("inis_sivi", global_position, 0.0)
	for i in 10:
		_spawn_drip(Vector2(randf_range(-14, 14), randf_range(-6, 20)), Vector2(randf_range(-80, 80), randf_range(-90, 0)), randf_range(1.2, 2.8))

func parca_topla(hepsi: bool) -> void:
	while not parcalar.is_empty():
		var p: Parca = parcalar.pop_back()
		if not is_instance_valid(p):
			continue
		for i in 14:   # katran damlaları Katran'a geri uçar
			_toplanma.append({"from": p.global_position + Vector2(randf_range(-18, 18), randf_range(-40, 0)), "t": -randf() * 0.12, "r": randf_range(2.0, 4.0)})
		p.collision_layer = 0
		p.queue_free()
		if not hepsi:
			Ses.cal("yogus", global_position, 2.0)
			break
	
## Katı beden yürürken dayandığı ağır kasayı iter (heavy_crate_shadow_cover.gd).
func _kasa_it(dir: float, delta: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n := c.get_normal()
		if absf(n.x) > 0.5 and signf(-n.x) == signf(dir):
			var k := c.get_collider()
			if k and k.has_method("try_push"):
				k.try_push(dir, delta)

## Platform oyunlarındaki "köşe düzeltmesi": yükselirken bir tavanın köşesine birkaç piksel takılınca
## yana kayıp yola devam eder. Gaz için daha cömert (ızgaranın kenarında asılı kalmasın).
func _kose_duzelt(vy: float) -> void:
	var menzil := 22 if form == Form.GAS else 9
	var yukari := Vector2(0, -6)
	for d in range(2, menzil + 1, 2):
		for yon in [1.0, -1.0]:
			var o := Vector2(d * yon, 0)
			if not _carpisiyor(o) and not _carpisiyor(o + yukari):
				global_position += o
				velocity.y = vy
				return

func _check_light() -> bool:
	var p := global_position + Vector2(0, -_shape.size.y * 0.5)
	var tepe := global_position + Vector2(0, -_shape.size.y * 0.9)
	light_burn = 0.0
	for l in get_tree().get_nodes_in_group("lamps") + get_tree().get_nodes_in_group("yakicilar"):
		if l.illuminates(p) or l.illuminates(tepe):
			light_burn = maxf(light_burn, l.burn)
	return light_burn > 0.0

func _update_ak(delta: float) -> void:
	# normal kural: ışık korur, karanlık dondurur. Ak hep katıdır (erimez, buharlaşmaz).
	if _don_t > 0.0:
		_don_t -= delta
		if _don_t <= 0.0:
			respawn()
		return
	if in_light:
		heat = maxf(0.0, heat - delta / 0.5)
		_don_ses = heat > 0.2 and _don_ses
	else:
		heat = minf(1.0, heat + delta / don_time)
	if heat > 0.3 and not _don_ses:
		_don_ses = true
		Ses.cal("ak_don", global_position, -6.0)
	if heat >= 1.0:
		_don_t = 0.9   # tamamen dondu: bir an kaskatı kalır, sonra son lambada uyanır
		velocity = Vector2.ZERO
		Ses.cal("ak_don", global_position, 0.0, 0.0)
		Pal.add_shake(0.6)

func _update_heat(delta: float) -> void:
	if Pal.ters:
		_update_ak(delta)
		return
	serin = maxf(0.0, serin - delta)
	if form == Form.SOLID:
		if in_light or in_heater:
			heat = minf(1.0, heat + delta * maxf(light_burn, 1.8 if in_heater else 0.0) / melt_time)
		elif sicak_oda and serin <= 0.0:
			heat = minf(1.0, heat + delta / ODA_ERIME)   # oda sıcağı: soğutucu olmadan katı kalınmaz
		else:
			top_izi = maxf(0.0, top_izi - delta)
			heat = maxf(0.0, heat - delta / (maxf(cool_time, 8.0) if top_izi > 0.0 else cool_time))
		if heat >= 1.0:
			_to_liquid()
	elif form == Form.LIQUID:
		if in_light or in_heater:
			liquid_left = liquid_duration
			vapor = minf(1.0, vapor + delta * (2.0 if in_heater else 1.0) / vapor_time)
			if vapor >= 1.0:
				_to_gas()
				return
		elif sicak_oda:
			liquid_left = liquid_duration   # oda sıcağında beklemek işe yaramaz: soğutucu gerek
			vapor = maxf(0.0, vapor - delta / cool_time)
		else:
			liquid_left -= delta
			vapor = maxf(0.0, vapor - delta / cool_time)
		if liquid_left <= 0.0 and not _try_solid():
			liquid_left = 0.0   # üstte yer yok: yer açılana kadar sıvı kal
	else:
		if in_light or in_heater:
			gas_left = gas_duration
		else:
			gas_left -= delta
		if gas_left <= 0.0:
			_condense()

## Yeni gövde boyu burada sığıyor mu (katı/sıvı maskesiyle)?
func _sigar(boy: Vector2, maske: int, poz: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = boy - Vector2(2, 2)
	q.shape = r
	q.transform = Transform2D(0.0, poz + Vector2(0, -boy.y * 0.5 - 1.0))
	q.collision_mask = maske
	var ex: Array[RID] = [get_rid()]
	for b in get_collision_exceptions():   # içinden geçilen gövdeler (peron yolcuları) yer kaplamaz
		ex.append(b.get_rid())
	q.exclude = ex
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()

## Dönüşümden önce: büyüyen gövde duvara/tavana gömülmesin, en yakın boş yere kaydır.
func _yer_ac(boy: Vector2, maske: int) -> bool:
	if not is_inside_tree():
		return true
	var o := global_position
	for dx in [0.0, 4.0, -4.0, 8.0, -8.0, 13.0, -13.0, 18.0, -18.0, 26.0, -26.0]:
		for dy in [0.0, 6.0, 12.0, 18.0]:
			if _sigar(boy, maske, o + Vector2(dx, dy)):
				if dx != 0.0 or dy != 0.0:
					global_position = o + Vector2(dx, dy)
					reset_physics_interpolation()
				return true
	return false

func _to_gas() -> void:
	if not _yer_ac(GAS_SIZE, MASK_LIQUID):
		vapor = 0.95   # yer yok: sıvı kal, az sonra yeniden dene
		return
	form = Form.GAS
	vapor = 0.0
	gas_left = gas_duration
	collision_mask = MASK_LIQUID
	_apply_shape(GAS_SIZE)
	velocity.y = -60.0
	_seq = []
	Ses.cal("gaz", global_position)
	for i in 12:
		_steam.append({"p": global_position + Vector2(randf_range(-20, 20), randf_range(-14, 0)),
			"v": Vector2(randf_range(-30, 30), randf_range(-80, -30)), "life": 1.0, "r": randf_range(3.0, 6.0)})
	form_changed.emit(true)

## Gaz soğur: yer varsa doğrudan katılaşıp düşer, yoksa sıvı damlası olur.
func _condense() -> void:
	vapor = 0.0
	# tavana yapışık gaz: katı beden sığacak kadar aşağıda yer ara
	var y0 := global_position.y
	var ok := false
	for dy in [0.0, -14.0, -28.0, -42.0, 12.0, 24.0, 36.0, 48.0]:   # yükselen gaz: önce yukarı (ızgaranın üstü)
		if dy < 0.0 and test_move(Transform2D(0.0, Vector2(global_position.x, y0)), Vector2(0, dy)):
			continue   # yukarıda katı engel (tente vb.): içinden ışınlanma
		global_position.y = y0 + dy
		if _try_solid():
			ok = true
			break
	if ok:
		heat = 0.2
		velocity.y = 0.0
		reset_physics_interpolation()
	elif not _sivi_yer(y0):
		gas_left = 0.4   # sıvıya da yer yok: gaz biraz daha kalsın
		return
	else:
		form = Form.LIQUID
		liquid_left = liquid_duration
		collision_mask = MASK_LIQUID
		_apply_shape(LIQUID_SIZE)
		form_changed.emit(true)
		Ses.cal("yogus", global_position)
	for i in 10:
		_spawn_drip(Vector2(randf_range(-14, 14), randf_range(-30, -6)), Vector2(randf_range(-60, 60), randf_range(-40, 40)), randf_range(1.2, 2.6))

func _sivi_yer(y0: float) -> bool:
	global_position.y = y0
	return _yer_ac(LIQUID_SIZE, MASK_LIQUID)

func _to_liquid() -> void:
	if not _yer_ac(LIQUID_SIZE, MASK_LIQUID):
		heat = 0.97   # dar yerde yayılamaz: katı kal, az sonra yeniden dene
		return
	form = Form.LIQUID
	heat = 1.0
	liquid_left = liquid_duration
	collision_mask = MASK_LIQUID
	_apply_shape(LIQUID_SIZE)
	_play(["erime_1", "erime_2", "erime_3", "erime_4", "erime_5"], 12.0)
	Ses.cal("eri", global_position)
	_sq_v += 3.0
	for i in 14:
		_spawn_drip(Vector2(randf_range(-14, 14), randf_range(-40, -10)), Vector2(randf_range(-90, 90), randf_range(-120, 0)), randf_range(1.5, 3.5))
	form_changed.emit(true)

## Dış etkiyle anında buharlaşma (şimşek). Yalnız sıvıyken.
func vaporize_now() -> void:
	if form == Form.LIQUID:
		_to_gas()

## Dış etkiyle anında erime (pres). Zaten sıvıysa bir şey yapmaz.
func melt_now() -> void:
	if form == Form.SOLID:
		_to_liquid()

## Sıcak buhar menfezi: hangi hâlde olursa olsun anında gaz.
func force_gas() -> void:
	if finished or kilitli or in_pipe:
		return
	if form != Form.GAS:
		_to_gas()
	if form == Form.GAS:
		gas_left = gas_duration

## Soğuk hava: gaz / sıvı anında katılaşır (yer yoksa sıvı kalır).
func force_solid() -> void:
	if finished or form == Form.SOLID or in_pipe:
		return
	if form == Form.GAS:
		_condense()
	else:
		_try_solid()

## Döküm kalıbı: hangi hâlde olursa olsun katılaştırır ve bir süre sıcak odaya karşı korur.
## Katılaşacak yer yoksa false döner.
func sogut(sure: float) -> bool:
	if finished or in_pipe or Pal.ters:
		return false
	if form == Form.GAS:
		_condense()
	if form == Form.LIQUID:
		_try_solid()
	if form != Form.SOLID:
		return false
	heat = 0.0
	vapor = 0.0
	serin = maxf(serin, sure)
	return true

## Yüksek voltaj: yalnız sıvıyı çarpar (katı yalıtkan, gaz üstünden süzülür).
func trigger_electric_shock() -> void:
	if form != Form.LIQUID or finished or ascending or kilitli or in_pipe:
		return
	Ses.cal("kivilcim", global_position, 6.0)
	Pal.add_shake(2.5)
	respawn()

## Makine parçaladı (testere, hadde, tesla): son kontrol noktasına dön.
func makine_oldur(ses := "ezilme") -> void:
	if finished or ascending or kilitli or in_pipe:
		return
	Ses.cal(ses, global_position, 2.0)
	Pal.add_shake(3.0)
	respawn()

## Piston mancınık: verilen hızla havalanır (yalnız katı).
func firlat(hiz: Vector2) -> void:
	if form != Form.SOLID or finished or kilitli or in_pipe:
		return
	velocity = hiz
	position.y -= 2.0
	firlatildi = true
	_coyote = 0.0
	_jump_buf = 0.0
	_zipladi = true
	_sq_v -= 6.0

## Isı lazeri: katıyı ve sıvıyı yok eder, gaz içinden geçer.
func trigger_laser_kill() -> void:
	if form == Form.GAS or finished or ascending or kilitli or in_pipe:
		return
	Ses.cal("eri", global_position, 2.0)
	Pal.add_shake(3.0)
	respawn()

## Yanlış kapı: gölge Katran'ı başka bir yere geri çeker.
func teleport_to(hedef: Vector2) -> void:
	in_pipe = false
	velocity = Vector2.ZERO
	global_position = hedef
	_halkalar.append({"p": hedef, "t": 0.0, "g": 0.9})
	_yerlestir()
	reset_physics_interpolation()
	if _cam:
		_cam.reset_smoothing()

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
	collision_mask = MASK_SOLID
	_apply_shape(SOLID_SIZE)
	_squash = 0.8
	_sq_v -= 3.5      # yükselirken uzar, sonra yaylanıp oturur
	_play(["erime_5", "erime_4", "erime_3", "erime_2", "erime_1", "erime_0"], 14.0)
	Ses.cal("katilas", global_position)
	form_changed.emit(false)
	return true

func _on_land() -> void:
	if _fall_v > 160.0 and form != Form.GAS:
		Ses.cal(("ak_adim" if Pal.ters else "inis") if form == Form.SOLID else "inis_sivi", global_position, lerpf(-10.0, 0.0, clampf((_fall_v - 160.0) / 700.0, 0.0, 1.0)))
	if _fall_v > 380.0 and form != Form.GAS and not Pal.ters:
		var guc := clampf((_fall_v - 380.0) / 600.0, 0.0, 1.0)
		_halkalar.append({"p": global_position, "t": 0.0, "g": 0.5 + guc})
		if form == Form.SOLID:
			for i in int(4 + guc * 6):
				var yon := -1.0 if i % 2 == 0 else 1.0
				_spawn_drip(Vector2(yon * randf_range(6, 14), -4), Vector2(yon * randf_range(80, 220) * (0.6 + guc), randf_range(-200, -80)), randf_range(1.2, 2.4))
		_iz_birak(global_position, 2)
	# düşüş hızına göre jöle gibi basılıp yaylanma
	_sq_v += lerpf(1.2, 5.0, clampf((_fall_v - 120.0) / 800.0, 0.0, 1.0)) * (1.3 if form == Form.LIQUID else 1.0) * (0.5 if form == Form.SOLID and absf(velocity.x) > 12.0 else 1.0)
	if not _v2:
		_squash = 1.0
		return
	if form == Form.LIQUID:
		if _fall_v > 300.0:
			_play(["damla_3", "damla_3"], 12.0)
			for i in 8:
				_spawn_drip(Vector2(randf_range(-20, 20), -4), Vector2(randf_range(-160, 160), randf_range(-220, -60)), randf_range(1.2, 2.6))
	elif absf(velocity.x) > 12.0:
		_seq = ["ziplamab_9", "ziplamab_10"]   # düşüş -> iniş uzanması (aynı sayfadan), sonra yürüme
		_seq_t = 0.0
		_seq_fps = 30.0
		_squash = 0.25 if _fall_v > 520.0 else 0.0   # koşarak inişte inis karesi yok: basık kare tek karede yürüme boyuna fırlıyordu
	elif _fall_v > 520.0:
		_play(["inis_0", "inis_1", "inis_2", "inis_3"], 16.0)   # asıl kare adları; Pal.seri ara kareleri ekler
		_squash = 0.4
	elif _fall_v > 250.0:
		_play(["inis_0", "inis_1", "inis_2", "inis_3"], 24.0)   # hafif iniş: aynı çömelme, daha hızlı

## Kol çekme animasyonu (lever.gd çağırır).
func play_pull() -> void:
	if _v2:
		_play(["cekme_0", "cekme_1", "cekme_2", "cekme_2", "cekme_3", "cekme_3"], 9.0)

## Boya fırlatma animasyonu (boya.gd, boss.gd). Damlanın elden çıkacağı ana kadar geçen süreyi döndürür.
func play_throw(yukari: bool) -> float:
	var aile := "firlaty" if yukari and Pal.tex("kare/firlaty_0") else "firlat"
	if Pal.tex("kare/%s_0" % aile):
		_play([aile + "_0", aile + "_1", aile + "_2", aile + "_2", aile + "_3", aile + "_3"] as Array[String], BoyaAtici.KARE_FPS)
		return 2.0 / BoyaAtici.KARE_FPS
	play_pull()
	return 0.15

func _play(frames: Array[String], fps: float) -> void:
	_seq = Pal.seri(frames)   # ara kareler (Codex) varsa liste iki kat uzar, hız da iki kat
	_seq_t = 0.0
	_seq_fps = fps * Pal.kat(frames)

func _current_frame() -> String:
	if not _seq.is_empty():
		var i := int(_seq_t * _seq_fps)
		if i < _seq.size():
			return _seq[i]
		_seq = []
	var moving := absf(velocity.x) > 12.0
	if _v2:
		return _frame_v2(moving)
	if form == Form.GAS and Pal.tex("kare/gaz_0"):
		return "gaz_%d" % (int(_t * 7.0) % 6)
	if form != Form.SOLID:
		return "surunme_%d" % (int(_walk) % 4) if moving else "surunme_0"
	if not is_on_floor():
		return "ziplama_1" if velocity.y < -120.0 else "ziplama_2"
	if _squash > 0.55:
		return "ziplama_0"
	if heat > 0.55:
		return "erime_1"
	return "yurume_%d" % (int(_walk) % 6) if moving else "yurume_0"

func _frame_v2(moving: bool) -> String:
	if form == Form.GAS:
		return Pal.ak("gaz", _t * 7.0)
	if form == Form.LIQUID:
		if not is_on_floor() and _air_t > 0.05:
			if velocity.y < 250.0:
				return Pal.ak("damla", 0)
			return Pal.ak("damla", clampf(1.0 + (velocity.y - 300.0) / 600.0, 1.0, 2.0))
		return Pal.ak("surunmeb", _walk * 1.1) if moving else Pal.ak("surunmeb", [0.0, 5.5, 5.0, 5.5][int(_t * 3.0) % 4])
	if is_on_floor():
		_zipladi = false
	if not is_on_floor() and _air_t > (0.04 if _zipladi else 0.12):
		# dikey hıza göre 1..5 arası kesirli kare: ara kareler varsa geçişler yarım adımda akar
		var vy := velocity.y
		var es := [-450.0, -210.0, 15.0, 270.0, 570.0]
		var k := 1.5
		if vy >= es[4]:
			k = 5.0
		elif vy > es[0]:
			for j in 4:
				if vy < es[j + 1]:
					k = 1.0 + j + (vy - es[j]) / (es[j + 1] - es[j])
					break
		if not _zipladi:
			k = maxf(k, 4.0)   # zıplamadan düşerken doğrudan düşüş pozu
		k = clampf(k, 1.5, 4.0)       # son kare (bacaklar aşağı uzamış) inişte tek karede dikleşme yapıyordu
		return Pal.ak("ziplamab", k)
	if heat > 0.5 and in_light and absf(velocity.x) < 70.0:
		return Pal.ak("irkilme", clampf((heat - 0.5) / 0.5 * 4.0, 0.0, 3.0))
	if moving or (_dur_t < 0.2 and not _yuruyus_dik()):
		return Pal.ak("yurumeb", _walk * 1.33)
	return Pal.ak("bekleme", _t * 4.0)

func respawn() -> void:
	if finished or ascending or kilitli:
		return   # bölüm sonu / yükseliş / final: geri dönüş yok
	var onceki := form
	in_pipe = false
	in_heater = false
	get_tree().call_group("heavy_crates", "reset_to_start")
	parca_topla(true)
	get_tree().call_group("bulmaca", "sifirla")
	serin = 0.0
	asili = false
	firlatildi = false
	modulate.a = 1.0
	global_position = respawn_point
	Ses.cal("geri", respawn_point)
	_toplanma.clear()
	for i in 16:
		var a := randf() * TAU
		var r := randf_range(40.0, 90.0)
		_toplanma.append({"from": respawn_point + Vector2(cos(a) * r, -absf(sin(a)) * r * 0.7 - 6.0), "t": -randf() * 0.15, "r": randf_range(2.0, 4.0)})
	_halkalar.append({"p": respawn_point, "t": 0.0, "g": 0.7})
	velocity = Vector2.ZERO
	form = Form.SOLID
	heat = 0.0
	vapor = 0.0
	liquid_left = 0.0
	gas_left = 0.0
	_jump_buf = 0.0
	_fall_v = 0.0
	_was_floor = true
	_melt_vis = 0.0
	collision_mask = MASK_SOLID
	_apply_shape(SOLID_SIZE)
	_seq = []
	_sq = 0.0
	_sq_v = 0.0
	_air_stretch = 0.0
	_tilt = 0.0
	_vis_facing = facing
	_fall_v = 0.0
	_air_t = 0.0
	_was_floor = true
	_coyote = 0.0
	_jump_buf = 0.0
	liquid_left = 0.0
	gas_left = 0.0
	_don_t = 0.0
	_don_ses = false
	# su birikintisinden toplanıp doğrulur
	_liq_vis = 1.0
	_melt_vis = 1.0
	_play(["erime_5", "erime_4", "erime_3", "erime_2", "erime_1", "erime_0"], 12.0)
	_sq_v -= 3.0
	reset_physics_interpolation()
	if _cam:
		_cam.reset_smoothing()
	if onceki != Form.SOLID:
		form_changed.emit(false)

func finish() -> void:
	if finished:
		return
	finished = true
	finished_level.emit()

## Bölüm sonu: ışık sütununun ortasına çekilip otomatik yukarı süzülür.
func ascend(beam_x: float) -> void:
	if ascending:
		return
	ascending = true
	_ascend_x = beam_x
	if form != Form.SOLID:
		form = Form.SOLID
		heat = 0.0
		collision_mask = MASK_SOLID
		_apply_shape(SOLID_SIZE)
		form_changed.emit(false)
	_col.set_deferred("disabled", true)
	Ses.cal("yukselis")
	velocity = Vector2.ZERO
	_sq_v -= 3.0
	finish()

func _ascend_step(delta: float) -> void:
	global_position.x = lerpf(global_position.x, _ascend_x, 1.0 - exp(-4.0 * delta))
	velocity.x = 0.0
	velocity.y = move_toward(velocity.y, -230.0, 260.0 * delta)
	global_position.y += velocity.y * delta
	_air_t += delta
	if randf() < 10.0 * delta:
		_spawn_drip(Vector2(randf_range(-10, 10), -randf_range(5, 40)), Vector2(randf_range(-20, 20), 60), randf_range(1.0, 2.2))

# ---------------------------------------------------------------- görsel

## Zemine katran izi: tür 0 ayak izi, 1 sürünme lekesi, 2 iniş lekesi. Yalnız katı zemine bırakılır.
func _iz_birak(p: Vector2, tur: int) -> void:
	if not is_on_floor():
		return
	_izler.append({"p": p, "l": 1.0, "k": tur, "s": randf_range(0.85, 1.15), "f": facing})
	if _izler.size() > 60:
		_izler.pop_front()

func _spawn_drip(local_from: Vector2, vel: Vector2, r: float) -> void:
	_drips.append({"p": global_position + local_from, "v": vel, "r": r, "life": 0.9, "floor": global_position.y, "landed": false})

func _yuruyus_dik() -> bool:
	return int(floor(_walk * 1.33 * 2.0)) % 16 in [0, 8]   # duruş (bekleme_0) boyuna en yakın iki yürüme karesi

static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)

func _update_fx(delta: float) -> void:
	var dt := minf(delta, 1.0 / 30.0)
	var target := 1.0 if form != Form.SOLID else heat * 0.35
	_melt_vis = move_toward(_melt_vis, target, delta * (3.5 if form == Form.LIQUID else 2.0))
	_seq_t += delta
	_walk += absf(velocity.x) * delta * (0.045 if form == Form.SOLID else 0.06)
	# durunca yürüme adımı en yakın dik kareye (0/6/14) tamamlanır; alçak kareden duruşa sıçramaz
	if form == Form.SOLID and absf(velocity.x) <= 12.0 and is_on_floor():
		_dur_t += delta
		if not _yuruyus_dik():
			_walk += delta * 3.0
	else:
		_dur_t = 0.0
	_liq_vis = move_toward(_liq_vis, 1.0 if form != Form.SOLID else 0.0, delta * 3.0)
	if form == Form.GAS and randf() < 9.0 * delta:
		_steam.append({"p": global_position + Vector2(randf_range(-16, 16), randf_range(-26, -4)),
			"v": Vector2(randf_range(-14, 14) - velocity.x * 0.2, randf_range(10, 40)), "life": 1.0, "r": randf_range(2.5, 5.0)})
	_heat_vis = lerpf(_heat_vis, heat if form == Form.SOLID else 0.0, 1.0 - exp(-8.0 * dt))
	_gaz_vis = move_toward(_gaz_vis, 1.0 if form == Form.GAS else 0.0, delta * (3.5 if form == Form.GAS else 4.5))
	if _gaz_vis > 0.0:
		_gaz_yuk = lerpf(_gaz_yuk, clampf(-velocity.y / 130.0, 0.0, 1.2), 1.0 - exp(-5.0 * dt))
		_gaz_isik = lerpf(_gaz_isik, 1.0 if in_light else 0.0, 1.0 - exp(-6.0 * dt))
		_gaz_kayma = _gaz_kayma.lerp(Vector2(-velocity.x * 0.06, 0.0), 1.0 - exp(-4.0 * dt))
		# yoğuşmaya az kala ağırlaşır, damlalar düşer
		if form == Form.GAS and not in_light and gas_left < 1.2 and randf() < 10.0 * delta:
			_spawn_drip(Vector2(randf_range(-16, 16), -6), Vector2(randf_range(-10, 10), 40), randf_range(1.0, 1.8))
	if _mat:
		_ak_vis = move_toward(_ak_vis, 1.0 if Pal.ters else 0.0, delta * 2.5)
		_mat.set_shader_parameter("heat", 0.0 if Pal.ters else _heat_vis)
		_mat.set_shader_parameter("liquid", _liq_vis)
		_mat.set_shader_parameter("ak", _ak_vis)
		_mat.set_shader_parameter("don", _heat_vis if Pal.ters else 0.0)
	_squash = move_toward(_squash, 0.0, delta * 5.0)
	_blink_t -= delta
	if _blink_t < 0.0:
		_blink_t = randf_range(2.5, 5.5)

	# kare seçimi + çapraz geçiş: kareler birbirine kesilmeden erir
	if _has_art:
		var f := _current_frame()
		if f != _cur_frame:
			var same := _cur_frame != "" and _cur_frame.get_slice("_", 0) == f.get_slice("_", 0)
			if _xfade >= 0.5 or _prev_frame == "":
				_prev_frame = _cur_frame
				_xfade = 0.0
			_cur_frame = f
			_xfade_len = XFADE_SAME if same else XFADE_SWITCH
		_xfade = minf(1.0, _xfade + delta / _xfade_len)

	# yön: tek karede ters dönmek yerine kısa bir dönüş
	var bak := -facing if _bakis_t > 0.0 and _bakis_t < 0.85 else facing
	if _bakis_t <= 0.0 and signf(_vis_facing) != signf(bak):
		_vis_facing = bak * 0.5   # yürüyerek dönüşte yön aynı karede değişir; genişlik 0.82->1 açılır
	_vis_facing = lerpf(_vis_facing, bak, 1.0 - exp(-(9.0 if _bakis_t > 0.0 else 16.0) * dt))
	# yaylı basılma / esneme (az sönümlü: katran gibi titrer)
	_sq_v += (-330.0 * _sq - 15.0 * _sq_v) * dt
	_sq = clampf(_sq + _sq_v * dt, -0.45, 0.55)
	var air := 0.0
	if form != Form.GAS and not is_on_floor() and _air_t > 0.04:
		air = clampf(absf(velocity.y) / 1500.0, 0.0, 0.12) * (1.0 - _liq_vis)
	_air_stretch = lerpf(_air_stretch, air, 1.0 - exp(-10.0 * dt))
	var tt := 0.0
	if form == Form.SOLID:
		tt = clampf(velocity.x / speed_solid, -1.0, 1.0) * (0.05 if is_on_floor() else 0.08)
	_tilt = lerpf(_tilt, tt, 1.0 - exp(-9.0 * dt))

	var h := _shape.size.y
	var rate := heat * 16.0 if form == Form.SOLID else (5.0 if absf(velocity.x) > 10.0 else 0.6)
	if form == Form.GAS or Pal.ters:
		rate = 0.0   # Ak erimez: damlamaz, ışıkta tütmez
	if randf() < rate * delta:
		_spawn_drip(Vector2(randf_range(-12, 12), -h * randf_range(0.2, 0.8)), Vector2(randf_range(-15, 15), 0), randf_range(1.2, 2.8))
	if in_light and not Pal.ters and randf() < 14.0 * delta:
		_steam.append({"p": global_position + Vector2(randf_range(-12, 12), -h * randf_range(0.6, 1.0)),
			"v": Vector2(randf_range(-12, 12), randf_range(-55, -25)), "life": 1.0, "r": randf_range(2.5, 4.5)})

	# izler söner; halkalar açılır; toplanan katran bedene akar
	for z in _izler:
		z["l"] = z["l"] - delta / (9.0 if z["k"] != 0 else 6.0)
	if not _izler.is_empty() and _izler[0]["l"] <= 0.0:
		_izler = _izler.filter(func(z): return z["l"] > 0.0)
	for hk in _halkalar:
		hk["t"] = hk["t"] + delta
	if not _halkalar.is_empty():
		_halkalar = _halkalar.filter(func(x): return x["t"] < 0.6)
	for g in _toplanma:
		g["t"] = g["t"] + delta * 2.4
	if not _toplanma.is_empty():
		_toplanma = _toplanma.filter(func(g): return g["t"] < 1.0)
	# boşta: arada bir başını çevirip etrafa bakar, silkinir
	if form == Form.SOLID and is_on_floor() and absf(velocity.x) < 12.0 and not finished:
		_bos_t += delta
		if _bos_t > 3.5 and _bakis_t <= 0.0 and randf() < delta * 0.6:
			_bakis_t = randf_range(0.7, 1.2)
			_bos_t = 0.0
			if randf() < 0.4:
				_sq_v += 2.6   # silkinme
				for i in 4:
					_spawn_drip(Vector2(randf_range(-12, 12), -_shape.size.y * randf_range(0.4, 0.9)), Vector2(randf_range(-90, 90), randf_range(-120, -40)), randf_range(1.0, 2.0))
	else:
		_bos_t = 0.0
		_bakis_t = 0.0
	_bakis_t = maxf(0.0, _bakis_t - delta)
	# büyük sarsıntıda tavandan toz dökülür
	if Pal.shake > 2.5 and randf() < delta * Pal.shake * 6.0:
		var vr := Pal.view_rect(self)
		_tavan_tozu.append({"p": Vector2(randf_range(vr.position.x, vr.end.x), vr.position.y - 4.0), "v": Vector2(randf_range(-8, 8), randf_range(40, 90)), "l": 1.0, "r": randf_range(0.8, 1.8)})
	for t in _tavan_tozu:
		t["v"] = t["v"] + Vector2(sin(_t * 3.0 + t["r"] * 5.0) * 10.0 * delta, 160.0 * delta)
		t["p"] = t["p"] + t["v"] * delta
		t["l"] = t["l"] - delta * 0.45
	if not _tavan_tozu.is_empty():
		_tavan_tozu = _tavan_tozu.filter(func(t): return t["l"] > 0.0)
	if not _izler.is_empty() or not _halkalar.is_empty() or not _toplanma.is_empty() or not _tavan_tozu.is_empty() or heat > 0.2:
		_fx_dirty = true

	for d in _drips:
		d["life"] = d["life"] - delta
		if d["landed"]:
			continue
		d["v"] = d["v"] + Vector2(0, 900.0 * delta)
		d["p"] = d["p"] + d["v"] * delta
		if d["p"].y >= d["floor"]:
			# yere değen damla küçük bir leke olup söner
			d["p"] = Vector2(d["p"].x, d["floor"])
			d["landed"] = true
			if d["r"] > 2.0 and randf() < 0.3:
				Ses.cal("damla", d["p"], -4.0, 0.25)
			d["life"] = minf(d["life"], 0.35)
	if not _drips.is_empty() and _drips.any(func(d): return d["life"] <= 0.0):
		_drips = _drips.filter(func(d): return d["life"] > 0.0)
	for s in _steam:
		s["v"] = s["v"] * (1.0 - 0.6 * delta) + Vector2(sin(_t * 2.0 + s["r"]) * 6.0 * delta, 0)
		s["p"] = s["p"] + s["v"] * delta
		s["life"] = s["life"] - delta * 0.7
	if not _steam.is_empty() and _steam[0]["life"] <= 0.0:
		_steam = _steam.filter(func(s): return s["life"] > 0.0)

## Kamera hareket yönüne doğru yavaşça önden bakar, hızlı düşüşte aşağı iner.
func _update_camera(delta: float) -> void:
	if _cam == null:
		return
	var look := Vector2(facing * 46.0 + clampf(velocity.x * 0.1, -30.0, 30.0), 0.0)
	if not is_on_floor() and velocity.y > 250.0:
		look.y = clampf((velocity.y - 250.0) * 0.12, 0.0, 70.0)
	if bakis != Vector2.ZERO:
		look = bakis
	elif kamera_sabit:
		look = Vector2.ZERO
	_cam_off = _cam_off.lerp(look, 1.0 - exp(-2.2 * minf(delta, 0.1)))
	var sh := Vector2.ZERO
	if Pal.darbe > 0.01:
		sh = Vector2(sin(_t * 61.0), sin(_t * 47.0 + 1.3)) * maxf(Pal.darbe - Pal.shake, 0.0)
		Pal.darbe = move_toward(Pal.darbe, 0.0, delta * 9.0)
	if Pal.shake > 0.01:
		sh += Vector2(sin(_t * 61.0), sin(_t * 47.0 + 1.3)) * Pal.shake
		Pal.shake = move_toward(Pal.shake, 0.0, delta * 5.0)
	_cam.offset = _cam_off + sh

## Damla ve buhar: dünya koordinatında (üst düzey düğüm).
func _draw_fx() -> void:
	var rim_v := Pal.RIM * (1.0 + heat * 0.9)
	# zemindeki katran izleri: yaş parlaklık önce söner, sonra leke
	for z in _izler:
		var l: float = z["l"]
		var p: Vector2 = z["p"] + Vector2(0, -0.5)
		var a := clampf(l * 1.6, 0.0, 1.0)
		var sc: float = z["s"]
		match int(z["k"]):
			0:
				_fx.draw_set_transform(p, 0.0, Vector2(1.0, 0.32))
				Ciz.daire(_fx, Vector2.ZERO, 5.0 * sc, Color(0, 0, 0, 0.55 * a))
				Ciz.daire(_fx, Vector2(z["f"] * 4.0, 0), 2.6 * sc, Color(0, 0, 0, 0.5 * a))
			1:
				_fx.draw_set_transform(p, 0.0, Vector2(2.6, 0.22))
				Ciz.daire(_fx, Vector2.ZERO, 7.0 * sc, Color(0, 0, 0, 0.45 * a))
			_:
				_fx.draw_set_transform(p, 0.0, Vector2(3.0, 0.3))
				Ciz.daire(_fx, Vector2.ZERO, 9.0 * sc, Color(0, 0, 0, 0.6 * a))
		if l > 0.6:
			Ciz.daire(_fx, Vector2(-2, -1.5), 1.4, Pal.g(0.9, (l - 0.6) * 0.8))
		_fx.draw_set_transform(Vector2.ZERO)
	# sert iniş / doğuş halkası
	for h in _halkalar:
		var k: float = h["t"] / 0.6
		var g: float = h["g"]
		_fx.draw_set_transform(h["p"], 0.0, Vector2(1.0, 0.18))
		Ciz.yay(_fx, Vector2.ZERO, 12.0 + k * 70.0 * g, 0.0, TAU, 40, Pal.g(0.7, 0.35 * (1.0 - k) * g), 3.0 * (1.0 - k) + 0.5)
		_fx.draw_set_transform(Vector2.ZERO)
	# yeniden doğuş: katran damlaları bedene akar
	for q in _toplanma:
		var u := clampf(q["t"], 0.0, 1.0)
		if u <= 0.0:
			continue
		var e := u * u * (3.0 - 2.0 * u)
		var hedef := global_position + Vector2(0, -16)
		var pos: Vector2 = (q["from"] as Vector2).lerp(hedef, e)
		Ciz.daire(_fx, pos, q["r"] * (1.0 - e * 0.6), Pal.g(Pal.BODY))
		Ciz.yay(_fx, pos, q["r"] * (1.0 - e * 0.6), 0.0, TAU, 10, Pal.g(rim_v, 0.4), 1.0)
	# ısınınca başın üstünde titreyen sıcak hava
	if heat > 0.2 and form == Form.SOLID:
		var top := global_position + Vector2(0, -_shape.size.y - 4)
		for k in 3:
			var u := fposmod(_t * 0.9 + k * 0.33, 1.0)
			var pts := PackedVector2Array()
			for i in 7:
				var y := -u * 46.0 - i * 4.0
				pts.append(top + Vector2((k - 1) * 9.0 + sin(_t * 7.0 + i * 0.9 + k * 2.0) * 3.0, y))
			Ciz.egri(_fx, pts, Pal.g(1.0, 0.18 * (heat - 0.2) * sin(PI * u)), 1.2)
	# tavandan dökülen toz
	for t in _tavan_tozu:
		Ciz.daire(_fx, t["p"], t["r"], Pal.g(0.6, 0.5 * t["l"]))
	for s in _steam:
		var life: float = s["life"]
		Ciz.daire(_fx, s["p"], s["r"] * 0.7 + (1.0 - life) * 4.0, Pal.g(0.95, 0.14 * sin(PI * life)))
	for d in _drips:
		var p: Vector2 = d["p"]
		var r: float = d["r"] * clampf(d["life"] * 4.0, 0.0, 1.0)
		if d["landed"]:
			_fx.draw_set_transform(p, 0.0, Vector2(1.8, 0.4))
			Ciz.daire(_fx, Vector2.ZERO, r, Pal.g(Pal.BODY))
			_fx.draw_set_transform(Vector2.ZERO)
			continue
		var stretch := clampf(d["v"].length() / 500.0, 0.0, 1.0)
		_fx.draw_set_transform(p, d["v"].angle() - PI * 0.5, Vector2(1.0 - stretch * 0.25, 1.0 + stretch * 0.8))
		Ciz.daire(_fx, Vector2.ZERO, r, Pal.g(Pal.BODY))
		Ciz.yay(_fx, Vector2.ZERO, r, 0.0, TAU, 10, Pal.g(rim_v, 0.35), 1.0)
		_fx.draw_set_transform(Vector2.ZERO)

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
	if _gaz_vis > 0.0:
		_draw_gaz()
	if form == Form.GAS:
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

	draw_colored_polygon(pts, Pal.g(Pal.BODY))
	var closed := pts.duplicate()
	closed.append(pts[0])
	Ciz.egri(self, closed, rim, 1.6)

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
		Ciz.daire(self, Vector2.ZERO, er, Pal.g(Pal.NEON * 1.2))
	draw_set_transform(Vector2.ZERO)

## Gaz: yumuşak, kenarları dağılan koyu duman. Her bulutçuk kenarı şeffaflaşan bir leke
## (radyal doku); üst üste binince kabarık, tümsekli bir duman sınırı oluşur.
## Tümsekler alttan üste dalga gibi kabarır (yükselirken çok daha belirgin, mantar gibi taşar),
## alttan dağılan duman iplikleri sarkar, ışık hüzmesinde duman aydınlanır, tepeyi ışık yalar.
static var _leke: Texture2D

static func _leke_dokusu() -> Texture2D:
	if _leke == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.45, 0.75, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.82), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_leke = t
	return _leke

func _leke_ciz(p: Vector2, r: float, c: Color) -> void:
	draw_texture_rect(_leke_dokusu(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

func _draw_gaz() -> void:
	if _gaz_puf.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for i in 16:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf())
			_gaz_puf.append({"b": Vector2(cos(a) * 17.0 * r, sin(a) * 11.0 * r), "r": rng.randf_range(8.0, 12.5),
				"f": rng.randf() * TAU, "h": rng.randf_range(1.2, 2.2)})
	var g := _ease(_gaz_vis)
	var olcek := 1.22 * lerpf(0.35, 1.0, g) * (0.82 if (form == Form.GAS and gas_left < 1.2 and not in_light) else 1.0)
	var merkez := Vector2(0, -20)
	var yuk := _gaz_yuk
	var isik := _gaz_isik
	# ışık hüzmesindeki duman aydınlanır (gerçekte olduğu gibi): koyu griden açık griye
	var govde := Pal.g(0.06 + 0.42 * isik)
	var hale := Pal.g(0.1 + 0.55 * isik)
	# duman iplikleri: alttan sarkar, uca doğru incelip dağılır; yükselirken uzar, harekette geride kalır
	for k in 5:
		var kx := (k - 2) * 7.0
		var uz := (18.0 + 8.0 * sin(_t * 1.3 + k * 1.7)) * (1.0 + yuk * 1.1) * olcek
		for j in 8:
			var u := float(j + 1) / 8.0
			var p := merkez + Vector2(kx * olcek + sin(_t * 2.4 + k * 1.3 + u * 4.0) * 5.0 * u + _gaz_kayma.x * u * 2.0, 6.0 * olcek + uz * u)
			_leke_ciz(p, lerpf(6.5, 2.5, u) * olcek, Color(hale, 0.5 * g * (1.0 - u)))
	# bulutçukların konumu ve boyu
	var pufler: Array = []
	for q in _gaz_puf:
		var b: Vector2 = q["b"]
		var ust := clampf(-b.y / 11.0, 0.0, 1.0)            # 1: tepede
		# alttan üste yürüyen kabarma dalgası: tümsekler aşağıdan doğup yukarı yuvarlanır
		var dalga := sin(_t * (2.0 + yuk * 2.8) * q["h"] * 0.6 + q["f"] + b.y * 0.4)
		var r: float = q["r"] * (1.0 + 0.18 * dalga + yuk * ust * (0.38 + 0.3 * maxf(dalga, 0.0))) * olcek
		var pos := merkez + (b + Vector2(sin(_t * 0.9 + q["f"]) * 1.8, -yuk * ust * 7.0 - maxf(dalga, 0.0) * yuk * ust * 4.5) + _gaz_kayma * (1.0 - ust)) * olcek
		pufler.append([pos, r, ust])
	# dış hale (dağılan kenar), gövde, alt gölge, tepe ışığı
	for pf in pufler:
		_leke_ciz(pf[0], pf[1] * 1.7, Color(hale, 0.22 * g))
	# kenar ışığı: karanlıkta da dumanın sınırı seçilsin (gövde ortasını örter, kenarda ince açık saçak kalır)
	for pf in pufler:
		_leke_ciz(pf[0] - Vector2(0, pf[1] * 0.12), pf[1] * 1.45, Pal.g(0.55, (0.16 - 0.08 * isik) * g))
	for pf in pufler:
		_leke_ciz(pf[0], pf[1] * 1.2, Color(govde, 0.95 * g))
	for pf in pufler:
		if pf[2] < 0.4:
			_leke_ciz(pf[0] + Vector2(0, pf[1] * 0.3), pf[1] * 0.8, Color(govde.darkened(0.55), 0.45 * g))
	for pf in pufler:
		if pf[2] > 0.3:
			var tepe: Vector2 = pf[0] - Vector2(pf[1] * 0.15, pf[1] * 0.45)
			_leke_ciz(tepe, pf[1] * 0.8, Pal.g(0.3 + 0.5 * isik, (0.1 + 0.16 * isik) * g * pf[2]))
	# içte yavaş dönen koyu girdaplar (duman kıvrılıyor)
	for k in 3:
		var a := _t * (0.7 + k * 0.3) + k * 2.1
		var c := merkez + Vector2(cos(a) * 8.0, sin(a) * 4.5) * olcek
		_leke_ciz(c, (6.0 + k * 1.5) * olcek, Color(govde.darkened(0.6), 0.35 * g))
	# gözler: duman içinde süzülür, yöne bakar, kırpar
	var open := 0.15 if _blink_t < 0.12 else 1.0
	var ey := merkez + Vector2(facing * 6.0 + sin(_t * 1.1) * 1.5, -3.0 + sin(_t * 1.7) * 1.5 - yuk * 2.0) * olcek
	for k in [-1.0, 1.0]:
		var e := ey + Vector2(k * 5.0, 0) * olcek
		_leke_ciz(e, 6.0 * olcek, Pal.g(1.2, 0.18 * g))
		draw_set_transform(e, 0.0, Vector2(1.0, open))
		Ciz.daire(self, Vector2.ZERO, 2.1 * olcek, Pal.g(Pal.NEON * 1.25, g))
		draw_set_transform(Vector2.ZERO)

func _draw_art() -> void:
	if _cur_frame == "":
		return
	var breath := 0.0
	if form == Form.SOLID and is_on_floor() and absf(velocity.x) < 12.0:
		breath = sin(_t * 2.2) * 0.012
	var sq := Vector2(1.0 + _sq * 0.22 - _air_stretch * 0.55, 1.0 - _sq * 0.26 + _air_stretch + breath)
	var fs := signf(_vis_facing) if absf(_vis_facing) > 0.001 else facing
	var fx := fs * lerpf(0.82, 1.0, absf(_vis_facing))
	var titre := Vector2.ZERO
	if Pal.ters and heat > 0.5:
		var k := (heat - 0.5) * 2.0 * (1.6 if _don_t > 0.0 else 1.0)
		titre = Vector2(sin(_t * 113.0), sin(_t * 71.0 + 1.3) * 0.5) * 1.6 * k
	draw_set_transform(titre, _tilt, Vector2(fx * sq.x, sq.y))
	_draw_frame(_cur_frame, 1.0)
	if _xfade < 1.0 and _prev_frame != "" and _prev_frame != _cur_frame and not _prev_frame.begins_with("gaz"):
		_draw_frame(_prev_frame, 1.0 - _ease(_xfade))
	draw_set_transform(Vector2.ZERO)

## Su birikintisi yansıması için: o anki kareyi ci üzerine, ayak noktası "koken" olacak şekilde, dikey aynalı çizer.
func yansima_ciz(ci: CanvasItem, koken: Vector2, alpha: float, basik := 1.0) -> void:
	if not _has_art or _cur_frame == "":
		return
	var fs := signf(_vis_facing) if absf(_vis_facing) > 0.001 else facing
	var fx := fs * lerpf(0.82, 1.0, absf(_vis_facing))
	var sq := Vector2(1.0 + _sq * 0.22 - _air_stretch * 0.55, 1.0 - _sq * 0.26 + _air_stretch)
	ci.draw_set_transform(koken, -_tilt, Vector2(fx * sq.x, -sq.y * basik))
	var t := Pal.tex("kare/" + _cur_frame)
	if t:
		var sc: float = ART_SCALE.get(_cur_frame.get_slice("_", 0), 0.2)
		var sz := t.get_size() * sc
		ci.draw_texture_rect(t, Rect2(-sz.x * 0.5, -sz.y + 4.0 * sc, sz.x, sz.y), false, Color(1, 1, 1, alpha))
	ci.draw_set_transform(Vector2.ZERO)

func _draw_frame(fname: String, alpha: float) -> void:
	var t := Pal.tex("kare/" + fname)
	if t == null:
		return
	var sc: float = ART_SCALE.get(fname.get_slice("_", 0), 0.2)
	var sz := t.get_size() * sc
	draw_texture_rect(t, Rect2(-sz.x * 0.5, -sz.y + 4.0 * sc, sz.x, sz.y), false, Color(1, 1, 1, alpha))
