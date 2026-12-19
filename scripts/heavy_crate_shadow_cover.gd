@tool
extends RigidBody2D
class_name HeavyCrateShadowCover
## Ağır kasa. Yalnız KATI formdaki oyuncu tarafından yavaşça itilebilir (sıvı itemez).
## Fizik katmanı 1 (dunya): Lamp ışınlarını keserek arkasında gerçek zamanlı gölge cebi oluşturur.
## İtme çağrısı creature.gd `_kasa_it` içinden gelir; oyuncu son noktaya dönünce kasa da yerine döner.

@export var size := Vector2(64, 64):
	set(v):
		size = v
		_sync()
## Katı oyuncunun kasayı itme hızı (düşük hız = ışık altında bilinçli, ağır hareket).
@export_range(20.0, 200.0, 5.0) var push_speed := 65.0
## İtme ivmesi.
@export_range(50.0, 800.0, 10.0) var push_accel := 280.0
## İtilmediğinde yatay sönümleme (yüksek sürtünme hissi).
@export_range(100.0, 1500.0, 20.0) var stop_friction := 600.0

var _col: CollisionShape2D
var _push_left := 0.0      # son itmeden sonra hızın korunduğu kısa süre (temas kare kare kopabiliyor)
var _start := Vector2.ZERO

func _ready() -> void:
	add_to_group("heavy_crates")
	collision_layer = 1
	collision_mask = 1 | 2
	lock_rotation = true
	mass = 80.0
	linear_damp = 0.0
	# Sürtünmeyi stop_friction yönetir: motorun zemin sürtünmesi itmeyi her adımda sıfırlıyordu.
	var pm := PhysicsMaterial.new()
	pm.friction = 0.0
	physics_material_override = pm
	_start = global_position

	_col = CollisionShape2D.new()
	_col.shape = ConvexPolygonShape2D.new()
	add_child(_col)
	_sync()

func _sync() -> void:
	if _col:
		# alt köşeler pahlı: kasa iki zemin parçasının ek yerine takılmasın
		var w := size.x * 0.5
		(_col.shape as ConvexPolygonShape2D).points = PackedVector2Array([Vector2(-w, -size.y), Vector2(w, -size.y),
			Vector2(w, -4.0), Vector2(w - 4.0, 0.0), Vector2(-w + 4.0, 0.0), Vector2(-w, -4.0)])
	queue_redraw()

## Yalnız Creature (Form.SOLID) tarafından yatay temas sırasında çağrılır.
func try_push(dir: float, delta: float) -> void:
	if Engine.is_editor_hint() or absf(dir) < 0.05:
		return
	# Havada düşerken yatay itmeyi kısıtla
	if absf(linear_velocity.y) > 40.0:
		return
	if absf(linear_velocity.x) < 5.0:
		Ses.cal("inis", global_position, -8.0, 0.2)   # yerinden oynama gıcırtısı
	_push_left = 0.12
	linear_velocity.x = move_toward(linear_velocity.x, signf(dir) * push_speed, push_accel * delta)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_push_left -= delta
	if _push_left <= 0.0:
		linear_velocity.x = move_toward(linear_velocity.x, 0.0, stop_friction * delta)

## Oyuncu geri dönünce kasa da başlangıç yerine döner (köşeye sıkışan kasa bölümü kilitlemesin).
## Plakaya oturmuş kasa yerinde kalır: çözülmüş bulmaca bozulmaz.
func reset_to_start() -> void:
	for pl in get_tree().get_nodes_in_group("pressure_plates"):
		if pl.is_pressed and pl.overlaps_body(self):
			return
	linear_velocity = Vector2.ZERO
	_push_left = 0.0
	global_position = _start
	reset_physics_interpolation()

func _draw() -> void:
	var r := Rect2(-size.x * 0.5, -size.y, size.x, size.y)
	var t := Pal.tex("kare/kasa")
	if t:
		draw_texture_rect(t, r, false)
	else:
		draw_rect(r, Pal.g(0.09))
		var inset := r.grow(-5)
		draw_line(inset.position, inset.end, Pal.g(0.22), 3.0, true)
		draw_line(Vector2(inset.position.x, inset.end.y), Vector2(inset.end.x, inset.position.y), Pal.g(0.22), 3.0, true)
		draw_rect(inset, Pal.g(0.2), false, 2.0, true)
		draw_rect(r, Pal.g(0.42), false, 2.0, true)
	# Ağır itilebilir kasa olduğunu belli eden metal köşe perçinleri
	for corner in [r.position + Vector2(5, 5), Vector2(r.end.x - 5, r.position.y + 5), Vector2(r.position.x + 5, r.end.y - 5), r.end - Vector2(5, 5)]:
		draw_circle(corner, 1.8, Pal.g(Pal.METAL_HI), true, -1.0, true)
