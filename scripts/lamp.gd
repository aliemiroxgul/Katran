@tool
extends Node2D
class_name Lamp
## Işık kaynağı. Işını ışın izleme (raycast) ile kırpılır: kasaların arkası gerçek gölgedir.
## Yaratık bu çokgenin içindeyse ısınır ve erir.

@export var length := 320.0
@export_range(4.0, 170.0) var spread_deg := 46.0
## 90 = aşağı.
@export var direction_deg := 90.0
@export var swing_deg := 0.0
@export var swing_speed := 1.0
@export var swing_phase := 0.0
## Kapalıysa ışık sadece süstür (ay ışığı gibi), eritmez.
@export var melts := true
@export_range(0.0, 2.0) var intensity := 1.0
## Isıtma gücü: 1 normal; deniz feneri gibi güçlü ışık daha hızlı eritir.
@export var burn := 1.0
@export_enum("Sokak Lambasi", "Ampul", "Yok", "Kafes", "Projektor", "Ocak", "Fener") var fixture := 0
## Sokak lambası direğinin zemine değdiği nokta (yerel).
@export var post_base := Vector2(-56, 250)
@export var wire_length := 22.0
@export var flicker := false
## Tabela gibi yanıp söner: bir süre yanar, sonra kesik kesik çakıp kısa sönük kalır.
@export var blink := false
## Ölü lamba: armatür durur, ışık yok. Şalter (lever.gd) açıp kapatabilir.
@export var off := false
## 0'dan büyükse koni yerine bu genişlikte paralel (yayılmayan) bir ışık sütunu.
@export var beam_width := 0.0
## Vardiya: > 0 ise lamba bu sürelerle (sn) düzenli yanar / söner. Yanmadan önce kısa kekeleme uyarır.
@export var cycle_on := 0.0
@export var cycle_off := 0.0
@export var cycle_phase := 0.0
## Sürekli dönüş (derece/sn): deniz feneri.
@export var spin_speed := 0.0
## Ocak (fixture 5): ağzın ışık kaynağına göre yeri; gövde bunun altına çizilir.
@export var mouth := Vector2.ZERO

const RAYS := 48
## Işığı geçiren katı gövdeler (Cam).
static var cam: Array[RID] = []
var fan := PackedVector2Array()   # global koordinat: [kaynak, kenar noktaları...]
var _parlamaz := PackedByteArray()   # fan noktası parlamaz bir gövdeye mi değdi (yolcu silüeti)
var _t := 0.0
var _flick := 1.0          # görünen parlaklık (yumuşak)
var _flick_on := 1.0       # hedef / oyun mantığı (1 açık, 0.15 sönük)
var _flick_t := 0.0
var _blink_seq: Array[float] = []   # [süre, parlaklık, süre, parlaklık...]
var _stutter := 0
var _hum := 1.0
var _cone: Node2D
var _fan_tick := 0
var _fan_idx := PackedInt32Array()
var _player: Node2D
var _patla := 0.0          # sönme anındaki parlama (1 -> 0)
var _kor := 0.0            # sönen telin kızıl kalan izi
var _kivilcim: Array[Dictionary] = []
var _acilis := 0.0         # yanarken kekeleme süresi
var _havuz := -1.0         # ışık sütununun zemindeki havuzunun yarı genişliği

func _ready() -> void:
	add_to_group("lamps")
	_cone = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_cone.material = mat
	_cone.z_index = 4
	add_child(_cone)
	_cone.draw.connect(_draw_cone)
	_update_fan()

func current_angle() -> float:
	return deg_to_rad(direction_deg + swing_deg * sin(_t * swing_speed + swing_phase) + spin_speed * _t)

func lit() -> bool:
	return not off and _flick_on > 0.5

## Şalter: lambayı açar / kapatır.
func set_power(on: bool) -> void:
	var onceden := lit()
	off = not on
	if off:
		_flick_on = 0.0
		if onceden and not Engine.is_editor_hint():
			# ampul patlar gibi söner: kısa parlama, düşen kıvılcımlar, soğuyan tel
			_patla = 1.0
			_kor = 1.0
			for i in 12:
				_kivilcim.append({"p": Vector2.ZERO, "v": Vector2(randf_range(-110, 110), randf_range(-140, 20)), "l": randf_range(0.6, 1.0)})
			Ses.cal("kivilcim", global_position, 2.0)
	else:
		_acilis = 0.5
		_flick_on = 1.0
		_blink_seq.clear()
		_flick_t = 0.0

## Tabela yanıp sönmesini durdurup sürekli yakar (bölüm sonu yükselişi).
func hold_on() -> void:
	blink = false
	off = false
	_flick_on = 1.0

## Görsel parlaklık (0..~1): yağmur, su birikintisi gibi dış efektler okur.
func glow_level() -> float:
	return _flick * _hum * intensity

func illuminates(p: Vector2) -> bool:
	return melts and lit() and fan.size() > 2 and Geometry2D.is_point_in_polygon(p, fan)

func _physics_process(delta: float) -> void:
	_t += delta
	if off:
		_flick_on = 0.0
	if flicker and not off and not Engine.is_editor_hint():
		# eski ampul: arada bir birkaç kez kekeleyerek söner/yanar
		_flick_t -= delta
		if _flick_t <= 0.0:
			if _stutter > 0:
				_stutter -= 1
				_flick_on = 0.15 if _flick_on > 0.5 else 1.0
				_flick_t = randf_range(0.03, 0.14) if _flick_on < 0.5 else randf_range(0.04, 0.2)
			else:
				_flick_on = 1.0
				if randf() < 0.01:
					_stutter = randi_range(1, 3) * 2 - 1
					_flick_t = 0.0
	if _acilis > 0.0 and not off:
		_acilis -= delta
		_flick_on = 1.0 if (_acilis <= 0.0 or fmod(_acilis * 13.0, 1.0) < 0.55) else 0.1
	if blink and not off and not Engine.is_editor_hint():
		_update_blink(delta)
	if cycle_on > 0.0 and not off and not Engine.is_editor_hint():
		var per := cycle_on + cycle_off
		var c := fmod(_t + cycle_phase, per)
		if c < cycle_on:
			_flick_on = 1.0
		elif c > per - 0.7:
			# uyarı: yanmadan önce sönük kekeleme (eritmez)
			_flick_on = 0.32 if fmod(c * 9.0, 1.0) < 0.45 else 0.06
		else:
			_flick_on = 0.0
	# Işın yelpazesi (49 raycast) pahalı: ekran dışındaki lamba seyrek yenilenir.
	# Ekrandaki lamba (pres gibi hareketli gölgeler için) ve oyuncu yakınındaki sallanan lamba her adım.
	_fan_tick -= 1
	var busy := _on_screen() or ((swing_deg != 0.0 or spin_speed != 0.0) and _near_player())
	if _fan_tick <= 0 or busy:
		_update_fan()
		_fan_tick = 8 if _near_player() else 30

func _near_player() -> bool:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return false
	return _player.global_position.distance_squared_to(global_position) < pow(length + 250.0, 2.0)

func _on_screen() -> bool:
	return Rect2(global_position - Vector2(length, length), Vector2(length, length) * 2.0).intersects(Pal.view_rect(self))

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_cone.queue_redraw()
		queue_redraw()
		return
	# telli ampul gibi: ani kesilme yerine çok kısa sönüş / yanış.
	# Tabela (blink) gaz tüpüdür: çakması keskin kalsın diye geçiş çok daha hızlı.
	var rate := (60.0 if _flick_on > _flick else 40.0) if blink else (14.0 if _flick_on > _flick else 9.0)
	_flick = move_toward(_flick, _flick_on, delta * rate)
	_hum = 1.0 + 0.03 * sin(_t * 7.3) * sin(_t * 2.1 + swing_phase)
	if fixture == 5:
		# ocak ağzı: alev gibi düzensiz nefes
		_hum = 1.0 + 0.09 * sin(_t * 11.0) * sin(_t * 3.7) + 0.05 * sin(_t * 23.0 + 1.0)
	if _patla > 0.0 or _kor > 0.0 or not _kivilcim.is_empty():
		_patla = maxf(0.0, _patla - delta * 5.0)
		_kor = maxf(0.0, _kor - delta * 0.7)
		for k in _kivilcim:
			k["v"] = k["v"] + Vector2(0, 600.0 * delta)
			k["p"] = k["p"] + k["v"] * delta
			k["l"] = k["l"] - delta * 0.9
		_kivilcim = _kivilcim.filter(func(k): return k["l"] > 0.0)
	if _on_screen():
		_cone.queue_redraw()
		queue_redraw()

func _update_blink(delta: float) -> void:
	_flick_t -= delta
	if _flick_t > 0.0:
		return
	if _blink_seq.is_empty():
		# yeni tur: uzun yanma, ardından 2-4 kesik çakma, bazen kısa karanlık
		_blink_seq = [randf_range(1.2, 3.2), 1.0]
		for i in randi_range(2, 4):
			_blink_seq.append_array([randf_range(0.04, 0.12), 0.12, randf_range(0.04, 0.14), 1.0])
		if randf() < 0.5:
			_blink_seq.append_array([randf_range(0.3, 0.9), 0.05])
	_flick_t = _blink_seq.pop_front()
	_flick_on = _blink_seq.pop_front()   # hedef; görünen parlaklık _process'te ona yetişir

func _update_fan() -> void:
	if beam_width > 0.0:
		_update_beam()
		return
	var o := global_position
	var a := current_angle()
	var sp := deg_to_rad(spread_deg)
	var pts := PackedVector2Array([o])
	var space: PhysicsDirectSpaceState2D = null
	if not Engine.is_editor_hint() and is_inside_tree():
		space = get_world_2d().direct_space_state
	_parlamaz.resize(RAYS + 2)
	_parlamaz.fill(0)
	for i in RAYS + 1:
		var ang := a - sp * 0.5 + sp * float(i) / RAYS
		var to := o + Vector2.from_angle(ang) * length
		if space:
			var q := PhysicsRayQueryParameters2D.create(o, to, 1, cam)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				to = hit.position
				if hit.collider is Yolcu:
					_parlamaz[i + 1] = 1
		pts.append(to)
	fan = pts

## Paralel ışın: başlangıçları kaynak çizgisine yayılmış RAYS+1 ışın.
## fan = [sol baş, uçlar..., sağ baş]  (poligon testi için kapalı şekil)
func _update_beam() -> void:
	var o := global_position
	var a := current_angle()
	var d := Vector2.from_angle(a)
	var side := d.orthogonal()
	var space: PhysicsDirectSpaceState2D = null
	if not Engine.is_editor_hint() and is_inside_tree():
		space = get_world_2d().direct_space_state
	var ends := PackedVector2Array()
	for i in RAYS + 1:
		var s0 := o + side * beam_width * (float(i) / RAYS - 0.5)
		var to := s0 + d * length
		if space:
			var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(s0, to, 1, cam))
			if not hit.is_empty():
				to = hit.position
		ends.append(to)
	var pts := PackedVector2Array([o - side * beam_width * 0.5])
	pts.append_array(ends)
	pts.append(o + side * beam_width * 0.5)
	fan = pts
	_havuz = _floor_half(fan[fan.size() / 2], beam_width * 1.6, space) if space else beam_width * 1.6

func _draw_beam() -> void:
	var o := global_position
	var a := current_angle()
	var d := Vector2.from_angle(a)
	var side := d.orthogonal()
	var base := 0.34 * intensity * _flick * _hum
	if base <= 0.002:
		return
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in RAYS + 1:
		var u := float(i) / RAYS
		var s0 := side * beam_width * (u - 0.5)
		var e := fan[i + 1] - o
		var edge := smoothstep(0.0, 0.3, minf(u, 1.0 - u))
		var l := (e - s0).length() / length
		pts.append(s0)
		pts.append(e)
		cols.append(Color(1, 1, 1, base * edge))
		cols.append(Color(1, 1, 1, base * edge * (0.35 + 0.65 * (1.0 - l))))
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(_cone.get_canvas_item(), idx, pts, cols)
	# kaynakta parlak çizgi + değdiği yerde ışık havuzu
	_cone.draw_line(-side * beam_width * 0.5, side * beam_width * 0.5, Pal.g(1.6, 0.8 * _flick), 2.0, true)
	var mid := fan[fan.size() / 2] - o
	var olcek := clampf(_havuz / (beam_width * 1.6), 0.0, 1.0)
	_cone.draw_set_transform(mid, 0.0, Vector2(maxf(olcek, 0.01), 0.25 * maxf(olcek, 0.01)))
	for k in 3:
		Ciz.daire(_cone, Vector2.ZERO, beam_width * (1.6 - k * 0.4), Pal.g(1.0, 0.08 * base / 0.34))
	_cone.draw_set_transform(Vector2.ZERO)
	# sütunda yukarı süzülen toz
	for i in 26:
		var u := fposmod(float(i) * 0.173 - _t * (0.05 + 0.02 * (i % 3)), 1.0)
		var v := fposmod(float(i) * 0.618, 1.0)
		var p := side * beam_width * (v - 0.5) * 0.9 + d * (u * (mid.length()))
		Ciz.daire(_cone, p, 1.1, Color(1, 1, 1, 0.4 * _flick * sin(PI * u)))

func _draw_cone() -> void:
	if off or fan.size() < 3:
		return
	if beam_width > 0.0:
		_draw_beam()
		return
	var o := global_position
	var base := 0.3 * intensity * _flick * _hum
	var lo := Vector2.ZERO
	# tek çizim çağrısı: yelpaze üçgenleri (merkez + kenar noktaları) indeks dizisiyle
	var n := fan.size()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.resize(n)
	cols.resize(n)
	pts[0] = lo
	cols[0] = Color(1.0, 1.0, 1.0, base)
	for i in range(1, n):
		var p1 := fan[i]
		# kenarlara doğru yumuşak sönüm: keskin üçgen yerine hacimli ışık
		var a1 := base * pow(1.0 - clampf((p1 - o).length() / length, 0.0, 1.0), 1.4) * _edge(i - 1)
		pts[i] = p1 - o
		cols[i] = Color(1.0, 1.0, 1.0, a1)
	if _fan_idx.size() != (n - 2) * 3:
		_fan_idx.resize((n - 2) * 3)
		for i in n - 2:
			_fan_idx[i * 3] = 0
			_fan_idx[i * 3 + 1] = i + 1
			_fan_idx[i * 3 + 2] = i + 2
	# sıcak çekirdek: ortada daha parlak, kısa ikinci katman (hacimli ışık hissi)
	var cols2 := PackedColorArray()
	cols2.resize(n)
	cols2[0] = Color(1.0, 1.0, 1.0, base * 0.9)
	for i in range(1, n):
		var e := float(mini(i - 1, RAYS - (i - 1))) / float(RAYS) * 2.0   # 0 kenar, 1 orta
		var d := clampf((fan[i] - o).length() / length, 0.0, 1.0)
		cols2[i] = Color(1.0, 1.0, 1.0, base * 0.55 * pow(e, 2.2) * pow(1.0 - d, 2.4))
	# iki katman + hüzmeler tek çağrıda (her çağrı ekran kartında yeni tampon açar)
	var hepsi := pts.duplicate()
	hepsi.append_array(pts)
	cols.append_array(cols2)
	var idx := _fan_idx.duplicate()
	for k in _fan_idx:
		idx.append(k + n)
	_hesapla_rays(o, base, hepsi, cols, idx)
	RenderingServer.canvas_item_add_triangle_array(_cone.get_canvas_item(), idx, hepsi, cols)
	_draw_splash(o, base)
	# kaynak halesi + yatay parlama çizgisi (mercek parlaması)
	for k in 4:
		Ciz.daire(_cone, lo, 34.0 - k * 8.0, Pal.g(1.0, 0.035 * intensity * _flick))
	_flare(lo, 1.0)
	# zemindeki ışık havuzu (orta ışının değdiği yer)
	var mid := fan[fan.size() / 2]
	var frac := (mid - o).length() / length
	if frac < 0.98:
		var pool := 0.06 * intensity * _flick * (1.0 - frac)
		# havuz, ışığın o yatay yüzeyde aydınlattığı genişliği aşmasın (dar platformdan taşıyor, duvarda havada duruyordu)
		var yari := _pool_half(mid)
		if yari >= 8.0:
			_cone.draw_set_transform(to_local(mid), 0.0, Vector2(yari / 110.0, 0.22 * minf(1.0, yari / 60.0)))
			for k in 4:
				Ciz.daire(_cone, Vector2.ZERO, 110.0 - k * 24.0, Pal.g(1.0, pool))
		_cone.draw_set_transform(Vector2.ZERO)
	# ışında süzülen toz
	var a := current_angle()
	var sp := deg_to_rad(spread_deg)
	for i in 36:
		var u := fposmod(float(i) * 0.137 + _t * (0.03 + 0.01 * (i % 3)), 1.0)
		var v := fposmod(float(i) * 0.618 + sin(_t * 0.4 + i) * 0.05, 1.0)
		var p := o + Vector2.from_angle(a + (v - 0.5) * sp) * (u * length)
		# yelpaze açıya göre sıralı: o yöndeki ışının boyuyla kıyasla (poligon testi yerine)
		var j := clampi(roundi(v * RAYS), 0, RAYS) + 1
		if u * length < (fan[j] - o).length():
			# toz zerresi: boyu değişken, arada bir ışığı yakalayıp parlar
			var tw := 1.0 + 1.6 * maxf(0.0, sin(_t * (1.3 + (i % 5) * 0.4) + i * 2.3) - 0.85) * 6.0
			Ciz.daire(_cone, p - o, 0.7 + float(i % 4) * 0.35, Color(1.0, 1.0, 1.0, 0.4 * _flick * (1.0 - u) * tw))

## Işık hüzmeleri: koninin içinde yavaşça kayan, gölgeyle kesilen soluk çizgiler (tanrı ışınları).
func _hesapla_rays(o: Vector2, base: float, pts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	for k in 6:
		var v := fposmod(float(k) * 0.193 + 0.08 * sin(_t * (0.21 + k * 0.05) + k * 1.7), 1.0)
		var j := clampi(roundi(v * RAYS), 1, RAYS - 1) + 1
		var w := 1.5 + float(k % 3)
		var j2 := mini(j + int(w), fan.size() - 1)
		var a := base * (0.18 + 0.12 * sin(_t * (0.7 + k * 0.23) + k)) * _edge(j - 1)
		if a <= 0.004:
			continue
		var b := pts.size()
		pts.append(Vector2.ZERO)
		pts.append(fan[j] - o)
		pts.append(fan[j2] - o)
		cols.append(Color(1, 1, 1, a))
		cols.append(Color(1, 1, 1, 0.0))
		cols.append(Color(1, 1, 1, 0.0))
		idx.append(b)
		idx.append(b + 1)
		idx.append(b + 2)

## Işığın değdiği yüzeyler parlar: zemin, duvar ve kasa kenarlarında ince ışık çizgisi.
func _draw_splash(o: Vector2, base: float) -> void:
	var prev := Vector2.INF
	var pa := 0.0
	for i in range(1, fan.size()):
		var p := fan[i]
		var d := (p - o).length() / length
		var a := 0.0
		if d < 0.985 and (i >= _parlamaz.size() or _parlamaz[i] == 0):
			a = base * 2.4 * pow(1.0 - d, 1.3) * _edge(i - 1)
		if a > 0.01 and pa > 0.01 and prev.distance_squared_to(p) < 900.0:
			var c := Color(1.6, 1.6, 1.6, minf(a, pa))
			_cone.draw_line(prev - o, p - o, c, 2.0, true)
			_cone.draw_line(prev - o + Vector2(0, -3), p - o + Vector2(0, -3), Color(1, 1, 1, minf(a, pa) * 0.25), 6.0, true)
		prev = p
		pa = a

## Kaynakta yatay ince parlama + küçük yıldız. s: boy çarpanı.
func _flare(at: Vector2, s: float) -> void:
	var a := 0.22 * intensity * _flick * _hum
	if a <= 0.01:
		return
	_cone.draw_set_transform(at, 0.0, Vector2(1.0, 0.03))
	Ciz.daire(_cone, Vector2.ZERO, 90.0 * s, Pal.g(1.0, a * 0.3))
	Ciz.daire(_cone, Vector2.ZERO, 40.0 * s, Pal.g(1.4, a * 0.7))
	_cone.draw_set_transform(Vector2.ZERO)
	_cone.draw_line(at + Vector2(0, -10 * s), at + Vector2(0, 10 * s), Pal.g(1.4, a * 0.6), 1.0, true)

## Orta ışının değdiği yatay yüzeyde aydınlanan yarı genişlik (duvarda 0).
func _pool_half(mid: Vector2) -> float:
	var m := fan.size() / 2
	var sol := 0.0
	var sag := 0.0
	for yon: int in [-1, 1]:
		var i := m + yon
		while i > 0 and i < fan.size() and absf(fan[i].y - mid.y) < 3.0:
			sol = minf(sol, fan[i].x - mid.x)
			sag = maxf(sag, fan[i].x - mid.x)
			i += yon
	return minf(minf(-sol, sag), 110.0)

## Işık sütununun değdiği zeminin iki yana ne kadar sürdüğü (havuz kenardan taşmasın).
func _floor_half(mid: Vector2, en_cok: float, space: PhysicsDirectSpaceState2D) -> float:
	var r := 0.0
	while r < en_cok:
		for yon: float in [-1.0, 1.0]:
			var x := mid.x + yon * (r + 8.0)
			if space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, mid.y - 4.0), Vector2(x, mid.y + 4.0), 1)).is_empty():
				return r
		r += 8.0
	return en_cok

func _edge(j: int) -> float:
	var e := float(mini(j, RAYS - j)) / float(RAYS)
	return smoothstep(0.0, 0.24, e)

## Lambanın etrafında dönen pervaneler (yalnız oyunda).
func _draw_moths() -> void:
	if Engine.is_editor_hint() or fixture == 2 or off:
		return
	var lvl := clampf(_flick, 0.15, 1.0)
	for i in 3:
		var ph := float(i) * 2.1 + swing_phase * 3.0 + position.x * 0.01
		var p := Vector2(sin(_t * (1.3 + i * 0.37) + ph) * (14.0 + i * 7.0) + sin(_t * 4.1 + ph * 3.0) * 4.0,
			cos(_t * (1.7 + i * 0.29) + ph * 1.3) * (7.0 + i * 4.0) + 12.0 + sin(_t * 5.3 + ph) * 3.0)
		var flap := absf(sin(_t * 34.0 + ph * 7.0))
		var c := Pal.g(0.9 * lvl + 0.1)
		draw_line(p + Vector2(-2.6 * flap - 0.4, -1.2), p, c, 1.0, true)
		draw_line(p + Vector2(2.6 * flap + 0.4, -1.2), p, c, 1.0, true)
		Ciz.daire(self, p, 0.9, c)

## Boyalı lamba sprite'ları. Sabitler: dokudaki ampul merkezi ve direk tabanı (piksel).
const STREET_BULB := Vector2(103, 76)
const STREET_BASE_Y := 293.0
const HANG_BULB := Vector2(46, 209)

func _draw() -> void:
	_draw_fixture()
	_draw_moths()
	_draw_sonme()

## Sönme efekti: beyaz parlama, soğuyan tel, yere süzülen kıvılcımlar.
func _draw_sonme() -> void:
	if _patla > 0.0:
		Ciz.daire(self, Vector2.ZERO, 10.0 + 50.0 * (1.0 - _patla), Pal.g(2.0, 0.35 * _patla))
		Ciz.daire(self, Vector2.ZERO, 6.0, Pal.g(3.0 * _patla))
	if _kor > 0.0:
		Ciz.daire(self, Vector2.ZERO, 2.5, Pal.g(1.6 * _kor, _kor))
	for k in _kivilcim:
		var p: Vector2 = k["p"]
		var v: Vector2 = k["v"]
		draw_line(p, p - v * 0.03, Pal.g(2.4, k["l"]), 1.2, true)

func _draw_fixture() -> void:
	# sönükken ampulün üstüne siyah nokta basılmaz: parıltı saydamlaşır, armatür kararır
	var glow := Pal.g(Pal.NEON * 1.4 * _flick * _hum * intensity, clampf(_flick * 3.0, 0.0, 1.0))
	var govde := Pal.g(lerpf(0.5, 1.0, clampf(_flick, 0.0, 1.0)))
	if fixture == 0 and Pal.tex("kare/lamba_sokak"):
		var t := Pal.tex("kare/lamba_sokak")
		var s := post_base.y / (STREET_BASE_Y - STREET_BULB.y)
		draw_texture_rect(t, Rect2(-STREET_BULB * s, t.get_size() * s), false, govde)
		Ciz.daire(self, Vector2(0, 2), 5.0, glow)
		return
	if fixture == 1 and Pal.tex("kare/ampul"):
		var t := Pal.tex("kare/ampul")
		var s := 0.36
		var tilt := current_angle() - PI * 0.5
		draw_set_transform(Vector2.ZERO, tilt, Vector2(s, s))
		draw_texture_rect(t, Rect2(-HANG_BULB, t.get_size()), false, govde)
		draw_set_transform(Vector2.ZERO)
		Ciz.daire(self, Vector2.ZERO, 4.0, glow)
		return
	if fixture == 3:
		_draw_cage(glow, govde)
		return
	if fixture == 4:
		_draw_flood(glow)
		return
	if fixture == 5:
		_draw_furnace(glow)
		return
	if fixture == 6:
		_draw_lens(glow)
		return
	match fixture:
		0:
			var top := Vector2(post_base.x, -26)
			draw_line(post_base, top, Pal.g(0.17), 5.0, true)
			draw_line(post_base + Vector2(1.5, 0), top + Vector2(1.5, 0), Pal.g(0.3), 1.0, true)
			draw_rect(Rect2(post_base.x - 7, post_base.y - 16, 14, 16), Pal.g(0.15))
			var arm := PackedVector2Array()
			for i in 13:
				var s := float(i) / 12.0
				var p0 := top
				var p1 := Vector2(post_base.x, -46)
				var p2 := Vector2(0, -8)
				arm.append(p0.lerp(p1, s).lerp(p1.lerp(p2, s), s))
			Ciz.egri(self, arm, Pal.g(0.2), 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-18, -9), Vector2(18, -9), Vector2(11, 2), Vector2(-11, 2)]), Pal.g(0.18))
			Ciz.egri(self, PackedVector2Array([Vector2(-18, -9), Vector2(18, -9), Vector2(11, 2), Vector2(-11, 2), Vector2(-18, -9)]), Pal.g(0.4), 1.2)
			draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.35))
			Ciz.daire(self, Vector2.ZERO, 8.0, glow)
			draw_set_transform(Vector2.ZERO)
		1:
			var up := -Vector2.from_angle(current_angle())
			var hook := up * wire_length
			draw_line(hook, Vector2.ZERO, Pal.g(0.3), 1.2, true)
			Ciz.daire(self, hook, 2.0, Pal.g(0.3))
			var shade_pts := PackedVector2Array()
			var rot := up.angle() + PI * 0.5
			for p in [Vector2(-4, -6), Vector2(4, -6), Vector2(13, 2), Vector2(-13, 2)]:
				shade_pts.append((p as Vector2).rotated(rot))
			draw_colored_polygon(shade_pts, Pal.g(0.22))
			Ciz.daire(self, Vector2.ZERO + (-up * 2.0), 4.5, glow)

## Kafesli sanayi lambası: zincirle asılı. Sprite (kare/kafes_lamba) varsa o.
const CAGE_BULB := Vector2(0.5, 0.69)   # dokudaki ampulün göreli yeri
func _draw_cage(glow: Color, govde: Color) -> void:
	var up := -Vector2.from_angle(current_angle())
	var rot := up.angle() + PI * 0.5
	var t := Pal.tex("kare/kafes_lamba")
	if t:
		var h := 58.0 + wire_length
		var w := h * t.get_width() / t.get_height()
		draw_set_transform(Vector2.ZERO, rot, Vector2.ONE)
		draw_texture_rect(t, Rect2(-w * CAGE_BULB.x, -h * CAGE_BULB.y, w, h), false, govde)
		draw_set_transform(Vector2.ZERO)
		Ciz.daire(self, Vector2.ZERO, 4.5, glow)
		return
	var hook := up * (wire_length + 14.0)
	for i in 5:
		var p := hook.lerp(up * 14.0, float(i) / 4.0)
		Ciz.yay(self, p, 2.2, 0.0, TAU, 8, Pal.g(0.32), 1.2)
	draw_set_transform(Vector2.ZERO, rot, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -16), Vector2(6, -16), Vector2(12, -8), Vector2(-12, -8)]), Pal.g(0.2))
	for x in [-8.0, -3.0, 3.0, 8.0]:
		draw_line(Vector2(x * 1.2, -8), Vector2(x, 6), Pal.g(0.45), 1.2, true)
	Ciz.yay(self, Vector2(0, 0), 9.0, 0.0, PI, 10, Pal.g(0.45), 1.2)
	draw_set_transform(Vector2.ZERO)
	Ciz.daire(self, Vector2.ZERO, 4.5, glow)

## Duvar projektörü: kola bağlı dikdörtgen far, camı ışık yönüne bakar.
func _draw_flood(glow: Color) -> void:
	var a := current_angle()
	var t := Pal.tex("kare/projektor")
	if t:
		var w := 62.0
		var h := w * t.get_height() / t.get_width()
		# dokudaki cam yukarı-sağa (~-25°) bakıyor: ışın yönüne çevir
		draw_set_transform(Vector2.ZERO, a + 0.44, Vector2.ONE)
		draw_texture_rect(t, Rect2(-w * 0.78, -h * 0.55, w, h), false)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_set_transform(Vector2.ZERO, a, Vector2.ONE)
		draw_rect(Rect2(-26, -13, 26, 26), Pal.g(0.18))
		Ciz.cerceve(self, Rect2(-26, -13, 26, 26), Pal.g(0.42), 1.5)
		draw_line(Vector2(-26, 0), Vector2(-40, 10), Pal.g(0.3), 4.0, true)
		draw_set_transform(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, a, Vector2(0.3, 1.0))
	Ciz.daire(self, Vector2.ZERO, 11.0, glow)
	draw_set_transform(Vector2.ZERO)

## Döküm ocağı: ışık kaynağı ocak ağzıdır, gövde aşağıda. Doku: kare/ocak (ağız üst ortada).
func _draw_furnace(glow: Color) -> void:
	var lv := _flick * _hum * intensity
	draw_set_transform(mouth)
	var t := Pal.tex("kare/ocak")
	if t:
		var w := 150.0
		var h := w * t.get_height() / t.get_width()
		draw_texture_rect(t, Rect2(-w * 0.5, -6.0, w, h), false)
	else:
		draw_rect(Rect2(-70, 0, 140, 110), Pal.g(0.07))
		Ciz.cerceve(self, Rect2(-70, 0, 140, 110), Pal.g(0.24), 2.0)
		draw_rect(Rect2(-78, -8, 156, 14), Pal.g(0.13))
		draw_line(Vector2(-78, -8), Vector2(78, -8), Pal.g(0.42), 1.5, true)
		for i in 5:
			var x := -56.0 + i * 28.0
			draw_line(Vector2(x, 14), Vector2(x, 100), Pal.g(0.04), 3.0)
		draw_rect(Rect2(-40, 40, 80, 46), Pal.g(0.03))
		# kapak yarığından sızan kor
		draw_rect(Rect2(-36, 76, 72, 6), Pal.g(1.1 * lv, 0.9))
	# ağız: geniş sıcak parıltı
	draw_set_transform(mouth + Vector2(0, -2), 0.0, Vector2(1.0, 0.22))
	Ciz.daire(self, Vector2.ZERO, 44.0, Pal.g(1.4 * lv, 0.25))
	Ciz.daire(self, Vector2.ZERO, 30.0, Pal.g(1.8 * lv))
	draw_set_transform(Vector2.ZERO)
	# kıvılcımlar
	for i in 6:
		var ph := float(i) * 1.7
		var u := fmod(_t * 0.8 + ph * 0.37, 1.0)
		var p := mouth + Vector2(sin(ph * 3.1 + _t) * 22.0 * u + (i - 3) * 6.0, -u * 90.0)
		Ciz.daire(self, p, 1.3 * (1.0 - u), Pal.g(2.2 * lv, 1.0 - u))

## Fener merceği: katmanlı cam silindir, ortasında lamba. Doku: kare/fener_mercek.
func _draw_lens(glow: Color) -> void:
	var t := Pal.tex("kare/fener_mercek")
	if t:
		var h := 110.0
		var w := h * t.get_width() / t.get_height()
		draw_texture_rect(t, Rect2(-w * 0.5, -h * 0.55, w, h), false)
	else:
		draw_rect(Rect2(-34, -58, 68, 116), Pal.g(0.12, 0.85))
		for i in 9:
			var y := -54.0 + i * 13.0
			draw_line(Vector2(-34, y), Vector2(34, y), Pal.g(0.45), 1.5, true)
		Ciz.cerceve(self, Rect2(-34, -58, 68, 116), Pal.g(0.5), 2.0)
		draw_rect(Rect2(-44, 58, 88, 14), Pal.g(0.14))
		draw_rect(Rect2(-40, -72, 80, 14), Pal.g(0.14))
	var lv := _flick * _hum * intensity
	Ciz.daire(self, Vector2.ZERO, 22.0, Pal.g(1.2 * lv, 0.3))
	Ciz.daire(self, Vector2.ZERO, 10.0, Pal.g(2.4 * lv))
	# ışının çıktığı yüzde parlama
	var d := Vector2.from_angle(current_angle())
	draw_set_transform(d * 26.0, current_angle(), Vector2(0.35, 1.0))
	Ciz.daire(self, Vector2.ZERO, 30.0, Pal.g(1.6 * lv, 0.6))
	draw_set_transform(Vector2.ZERO)
