@tool
extends AnimatableBody2D
class_name FreightElevator
## Yük asansörü. Katman 1 (dunya) üzerindedir; ışıkları da keserek hareketli gölge oluşturur.
## active = false başlarsa Lever veya başka bir tetikle activate() çağrılınca çalışır.

signal elevator_activated

@export var size := Vector2(110, 22):
	set(v):
		size = v
		_sync()
@export var travel_offset := Vector2(0, -240)
@export var speed := 95.0
@export var active := true
## İki uçta bekleme (sn): binmeye zaman tanır.
@export var mola := 0.0
## Asansör çalışınca açılan zemin kapağı (Block).
@export var hatch_path: NodePath

var _col: CollisionShape2D
var _origin := Vector2.ZERO
var _progress := 0.0
var _dir := 1.0
var _dur := 0.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	_origin = position
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	_sync()

func _sync() -> void:
	if _col:
		(_col.shape as RectangleShape2D).size = size
		_col.position = Vector2(0.0, size.y * 0.5)
	queue_redraw()

func activate() -> void:
	if active:
		return
	active = true
	var kapak := get_node_or_null(hatch_path)
	if kapak and kapak.has_method("retract"):
		kapak.retract()
	elevator_activated.emit()
	Ses.cal("kapi", global_position)
	Pal.add_shake(2.0)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not active:
		return
	if _dur > 0.0:
		_dur -= delta
		return
	if _creature_in_way():
		_dir = -_dir   # altında kalan oyuncuyu zemine gömme: geri dön
	var dist := maxf(travel_offset.length(), 1.0)
	_progress += (_dir * speed / dist) * delta
	if _progress >= 1.0:
		_progress = 1.0
		_dir = -1.0
		_dur = mola
	elif _progress <= 0.0:
		_progress = 0.0
		_dir = 1.0
		_dur = mola
	position = _origin.lerp(_origin + travel_offset, _progress)

## Asansör oyuncuyu ezmek üzere mi? İnerken tabanın altında kalan, çıkarken platformun üstünde
## dururken başı döşemeye değen oyuncu. İkisinde de platform geri döner.
func _creature_in_way() -> bool:
	var vy := travel_offset.y * _dir
	if is_zero_approx(vy):
		return false
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	q.shape = r
	q.collision_mask = 4
	if vy > 0.0:
		r.size = Vector2(size.x - 4.0, 5.0)
		q.transform = Transform2D(0.0, global_position + Vector2(0.0, size.y + 3.5))
		return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()
	r.size = Vector2(size.x, 6.0)
	q.transform = Transform2D(0.0, global_position + Vector2(0.0, -4.0))
	for h in get_world_2d().direct_space_state.intersect_shape(q, 4):
		var b: Node = h["collider"]
		if b is Creature and b.form != Creature.Form.GAS and b.test_move(b.global_transform, Vector2(0.0, -6.0)):
			return true
	return false

func _draw() -> void:
	var r := Rect2(-size.x * 0.5, 0.0, size.x, size.y)
	# halatlar: yukarı çıkan iki çelik tel
	for k in [-1.0, 1.0]:
		draw_line(Vector2(k * size.x * 0.42, 0), Vector2(k * size.x * 0.42, -520.0), Pal.g(0.16, 0.5), 1.5, true)
	var t := Pal.tex("doku/celik")
	if t:
		var s := size.y / t.get_height()
		draw_texture_rect_region(t, r, Rect2(0, 0, size.x / s, t.get_height()))
	else:
		draw_rect(r, Pal.g(0.18))
	Ciz.cerceve(self, r, Pal.g(0.55), 1.5)
	draw_line(Vector2(-size.x * 0.4, 3.0), Vector2(size.x * 0.4, 3.0), Pal.g(Pal.NEON if active else 0.25), 1.5, true)
