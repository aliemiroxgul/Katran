extends StaticBody2D
class_name Surgu
## Devreye bağlı sürgü kapı: girdiler sağlandıkça açık, bozulunca kapanır. Aradakini ezmez, bekler.
## Düğüm konumu = açıklığın üst ortası; aşağı uzanır. yatay: sağa uzanan zemin kapağı.

@export var girdi := PackedStringArray()
@export var veya := false
@export var boy := 80.0
@export var kalin := 26.0
@export var yatay := false
@export var ters := false

var _k := 0.0        # 0 kapalı .. 1 açık
var _ac := false
var _col: CollisionShape2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_col = CollisionShape2D.new()
	_col.shape = RectangleShape2D.new()
	add_child(_col)
	_ac = ters
	_k = 1.0 if ters else 0.0
	_kur()

func acik_mi() -> bool:
	return _k > 0.9

func _r(k: float) -> Rect2:
	var u := maxf(boy * (1.0 - k), 3.0)
	return Rect2(0, 0, u, kalin) if yatay else Rect2(-kalin * 0.5, 0, kalin, u)

func _kur() -> void:
	var r := _r(_k)
	(_col.shape as RectangleShape2D).size = r.size
	_col.position = r.get_center()
	queue_redraw()

func _dolu() -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var s := RectangleShape2D.new()
	var r := _r(0.0).grow(-1.5)
	s.size = r.size
	q.shape = s
	q.transform = Transform2D(0.0, global_position + r.get_center())
	q.collision_mask = 1 | 4
	q.exclude = [get_rid()]
	for h in get_world_2d().direct_space_state.intersect_shape(q, 6):
		var b: Object = h["collider"]
		if b is Creature or b is Parca or b is Sandik:
			return true
	return false

func _physics_process(delta: float) -> void:
	var a := Devre.acik(self, girdi, veya) != ters
	if a != _ac:
		_ac = a
		Ses.cal("kepenk" if a else "kapi", global_position + _r(0.0).get_center(), -5.0)
	var h := 1.0 if a else 0.0
	if absf(_k - h) > 0.001:
		if h < _k and _dolu():
			return
		_k = move_toward(_k, h, delta * (3.2 if a else 4.0))
		_kur()

func _draw() -> void:
	var r := _r(_k)
	Mak.celik(self, r, 2.1, true)
	Ciz.cerceve(self, r, Pal.g(0.7), 1.6)
	var n := int(boy / 22.0)
	for i in n:   # yatay dilimler
		var p := (i + 0.5) * boy / n
		if p < boy * (1.0 - _k):
			if yatay:
				draw_line(Vector2(p, 3), Vector2(p, kalin - 3), Pal.g(0.05), 2.0)
			else:
				draw_line(Vector2(-kalin * 0.5 + 3, p), Vector2(kalin * 0.5 - 3, p), Pal.g(0.05), 2.0)
	var l := Vector2(-10, kalin * 0.5) if yatay else Vector2(0, -12)
	Mak.lamba(self, l, 4.5, 1.0 if _ac else 0.0)
