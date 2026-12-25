extends CharacterBody2D
class_name Sandik
## İtilebilir sandık (ağırlık 2): yalnız KATI Katran yürüyerek iter. Işığı keser. Bulmaca sıfırlanınca yerine döner.
## metal: dökümden çıkan kütük; mıknatıs çeker, elektrik iletir.

@export var size := Vector2(56, 56)
@export var kutle := 2
@export var metal := false
const ITME := 105.0

var _bas := Vector2.ZERO
var _it := 0.0
var _yon := 0.0
var _col: CollisionShape2D
## Dış etki (mıknatıs, bant): bu kare için hız.
var dis := Vector2.ZERO
var dis_var := false
var ucuyor := false
## Su yüzeyi (SuSeviye her kare yazar): sandık yüzer, kütük batar.
var su_y := INF
var yuzen := true

func _ready() -> void:
	add_to_group("bulmaca")
	add_to_group("sandiklar")
	collision_layer = 1
	collision_mask = 1 | 2
	floor_snap_length = 6.0
	_bas = global_position
	_col = CollisionShape2D.new()
	var w := size.x * 0.5
	var s := ConvexPolygonShape2D.new()
	s.points = PackedVector2Array([Vector2(-w, -size.y), Vector2(w, -size.y), Vector2(w, -3), Vector2(w - 3, 0), Vector2(-w + 3, 0), Vector2(-w, -3)])
	_col.shape = s
	add_child(_col)

func agirlik() -> int:
	return kutle

func sifirla() -> void:
	global_position = _bas
	velocity = Vector2.ZERO
	reset_physics_interpolation()

func firlat(v: Vector2) -> void:
	velocity = v
	ucuyor = true

## creature.gd `_kasa_it` yürürken dayanınca çağırır.
func try_push(dir: float, _delta: float) -> void:
	if is_on_floor() or su_y < INF or _yuzuyor():
		if _it <= 0.0:
			Ses.cal("inis", global_position, -10.0, 0.2)
		_it = 0.1
		_yon = signf(dir)

var _su_t := 0.0
func _yuzuyor() -> bool:
	return _su_t > 0.0

func _physics_process(delta: float) -> void:
	_it -= delta
	var h := _yon * ITME if _it > 0.0 else 0.0
	if not ucuyor:
		velocity.x = move_toward(velocity.x, h, 900.0 * delta)
	velocity.y = minf(velocity.y + 1500.0 * delta, 900.0)
	if su_y < INF and not metal:
		var fark := su_y + 20.0 - global_position.y
		if fark < 0.0:
			velocity.y = maxf(fark * 7.0, -230.0)
		elif fark < 6.0:
			velocity.y = fark * 7.0
	_su_t = 0.1 if su_y < INF else _su_t - delta
	su_y = INF
	if dis_var:
		velocity = dis
		dis_var = false
	move_and_slide()
	if ucuyor and (is_on_floor() or is_on_wall()):
		ucuyor = false
	if global_position.y > _bas.y + 2000.0:
		sifirla()

func _draw() -> void:
	var r := Rect2(-size.x * 0.5, -size.y, size.x, size.y)
	if metal:
		Mak.celik(self, r, 1.7)
		draw_line(r.position + Vector2(6, 6), Vector2(r.end.x - 6, r.position.y + 6), Pal.g(1.1, 0.7), 2.0)
	elif Pal.tex("kare/kasa"):
		draw_texture_rect(Pal.tex("kare/kasa"), r, false, Pal.g(1.5))
		draw_rect(r, Pal.g(0.55), false, 1.5)
	else:
		draw_rect(r, Pal.g(0.15))
