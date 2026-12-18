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
@export_enum("Sokak Lambasi", "Ampul", "Yok") var fixture := 0
## Sokak lambası direğinin zemine değdiği nokta (yerel).
@export var post_base := Vector2(-56, 250)
@export var wire_length := 22.0
@export var flicker := false
## Tabela gibi yanıp söner: bir süre yanar, sonra kesik kesik çakıp kısa sönük kalır.
@export var blink := false

const RAYS := 64
var fan := PackedVector2Array()   # global koordinat: [kaynak, kenar noktaları...]
var _t := 0.0
var _flick := 1.0
var _flick_t := 0.0
var _blink_seq: Array[float] = []   # [süre, parlaklık, süre, parlaklık...]
var _cone: Node2D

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
	return deg_to_rad(direction_deg + swing_deg * sin(_t * swing_speed + swing_phase))

func lit() -> bool:
	return _flick > 0.5

func illuminates(p: Vector2) -> bool:
	return melts and lit() and fan.size() > 2 and Geometry2D.is_point_in_polygon(p, fan)

func _physics_process(delta: float) -> void:
	_t += delta
	if flicker and not Engine.is_editor_hint():
		_flick_t -= delta
		if _flick_t <= 0.0:
			_flick = 1.0
			if randf() < 0.01:
				_flick_t = randf_range(0.05, 0.25)
				_flick = 0.2
	if blink and not Engine.is_editor_hint():
		_update_blink(delta)
	_update_fan()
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
	_flick = _blink_seq.pop_front()

func _update_fan() -> void:
	var o := global_position
	var a := current_angle()
	var sp := deg_to_rad(spread_deg)
	var pts := PackedVector2Array([o])
	var space: PhysicsDirectSpaceState2D = null
	if not Engine.is_editor_hint() and is_inside_tree():
		space = get_world_2d().direct_space_state
	for i in RAYS + 1:
		var ang := a - sp * 0.5 + sp * float(i) / RAYS
		var to := o + Vector2.from_angle(ang) * length
		if space:
			var q := PhysicsRayQueryParameters2D.create(o, to, 1)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				to = hit.position
		pts.append(to)
	fan = pts

func _draw_cone() -> void:
	if fan.size() < 3:
		return
	var o := global_position
	var base := 0.3 * intensity * _flick
	var lo := Vector2.ZERO
	var c0 := Pal.g(1.0, base)
	for i in range(1, fan.size() - 1):
		var p1 := fan[i]
		var p2 := fan[i + 1]
		var a1 := base * pow(1.0 - clampf((p1 - o).length() / length, 0.0, 1.0), 1.4)
		var a2 := base * pow(1.0 - clampf((p2 - o).length() / length, 0.0, 1.0), 1.4)
		_cone.draw_primitive(PackedVector2Array([lo, to_local(p1), to_local(p2)]),
			PackedColorArray([c0, Pal.g(1.0, a1), Pal.g(1.0, a2)]), PackedVector2Array())
	# kaynak halesi
	for k in 4:
		_cone.draw_circle(lo, 34.0 - k * 8.0, Pal.g(1.0, 0.035 * intensity * _flick), true, -1.0, true)
	# zemindeki ışık havuzu (orta ışının değdiği yer)
	var mid := fan[fan.size() / 2]
	var frac := (mid - o).length() / length
	if frac < 0.98:
		var pool := 0.06 * intensity * _flick * (1.0 - frac)
		_cone.draw_set_transform(to_local(mid), 0.0, Vector2(1.0, 0.22))
		for k in 4:
			_cone.draw_circle(Vector2.ZERO, 110.0 - k * 24.0, Pal.g(1.0, pool), true, -1.0, true)
		_cone.draw_set_transform(Vector2.ZERO)
	# ışında süzülen toz
	var a := current_angle()
	var sp := deg_to_rad(spread_deg)
	for i in 22:
		var u := fposmod(float(i) * 0.137 + _t * (0.03 + 0.01 * (i % 3)), 1.0)
		var v := fposmod(float(i) * 0.618 + sin(_t * 0.4 + i) * 0.05, 1.0)
		var p := o + Vector2.from_angle(a + (v - 0.5) * sp) * (u * length)
		if Geometry2D.is_point_in_polygon(p, fan):
			_cone.draw_circle(to_local(p), 1.1, Pal.g(1.0, 0.35 * _flick * (1.0 - u)), true, -1.0, true)

## Boyalı lamba sprite'ları. Sabitler: dokudaki ampul merkezi ve direk tabanı (piksel).
const STREET_BULB := Vector2(103, 76)
const STREET_BASE_Y := 293.0
const HANG_BULB := Vector2(46, 209)

func _draw() -> void:
	var glow := Pal.g(Pal.NEON * 1.4 * _flick * intensity)
	if fixture == 0 and Pal.tex("kare/lamba_sokak"):
		var t := Pal.tex("kare/lamba_sokak")
		var s := post_base.y / (STREET_BASE_Y - STREET_BULB.y)
		draw_texture_rect(t, Rect2(-STREET_BULB * s, t.get_size() * s), false)
		draw_circle(Vector2(0, 2), 5.0, glow, true, -1.0, true)
		return
	if fixture == 1 and Pal.tex("kare/ampul"):
		var t := Pal.tex("kare/ampul")
		var s := 0.36
		var tilt := current_angle() - PI * 0.5
		draw_set_transform(Vector2.ZERO, tilt, Vector2(s, s))
		draw_texture_rect(t, Rect2(-HANG_BULB, t.get_size()), false)
		draw_set_transform(Vector2.ZERO)
		draw_circle(Vector2.ZERO, 4.0, glow, true, -1.0, true)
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
			draw_polyline(arm, Pal.g(0.2), 4.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(-18, -9), Vector2(18, -9), Vector2(11, 2), Vector2(-11, 2)]), Pal.g(0.18))
			draw_polyline(PackedVector2Array([Vector2(-18, -9), Vector2(18, -9), Vector2(11, 2), Vector2(-11, 2), Vector2(-18, -9)]), Pal.g(0.4), 1.2, true)
			draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.35))
			draw_circle(Vector2.ZERO, 8.0, glow, true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
		1:
			var up := -Vector2.from_angle(current_angle())
			var hook := up * wire_length
			draw_line(hook, Vector2.ZERO, Pal.g(0.3), 1.2, true)
			draw_circle(hook, 2.0, Pal.g(0.3), true, -1.0, true)
			var shade_pts := PackedVector2Array()
			var rot := up.angle() + PI * 0.5
			for p in [Vector2(-4, -6), Vector2(4, -6), Vector2(13, 2), Vector2(-13, 2)]:
				shade_pts.append((p as Vector2).rotated(rot))
			draw_colored_polygon(shade_pts, Pal.g(0.22))
			draw_circle(Vector2.ZERO + (-up * 2.0), 4.5, glow, true, -1.0, true)
