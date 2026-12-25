extends Node2D
class_name Huzme
## Mercekten çıkan ince ışık huzmesi: aynalarda (Yansi) seker, gövdede durur, gözleri (Goz) açar, katranı
## eritir. Katı parça eriyene kadar, kütük süresiz keser; sıvı parçanın üstünden geçer.

@export var yon_deg := 0.0
@export var girdi := PackedStringArray()
@export var burn := 1.0
const KALIN := 11.0

var melts := true
var _pr: Array = []        # [a, b] dünya parçaları
var _uc: Array = []        # çarptığı noktalar
var _t := 0.0

func _ready() -> void:
	add_to_group("yakicilar")
	add_to_group("huzmeler")
	z_index = 2
	process_physics_priority = -5

func lit() -> bool:
	return girdi.is_empty() or Devre.acik(self, girdi)

func _yakin(p: Vector2, r: float) -> bool:
	for s in _pr:
		if Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p) < r:
			return true
	return false

func illuminates(p: Vector2) -> bool:
	return _yakin(p, 27.0)

## Göz için: huzme tam ortasından geçiyor mu.
func degdi(p: Vector2) -> bool:
	return _yakin(p, 14.0)

func _physics_process(delta: float) -> void:
	_t += delta
	_pr.clear()
	_uc.clear()
	if lit():
		var uz := get_world_2d().direct_space_state
		var is_l: Array = [[global_position, Vector2.from_angle(deg_to_rad(yon_deg)), null, 0]]
		while not is_l.is_empty() and _pr.size() < 24:
			var i: Array = is_l.pop_back()
			var a: Vector2 = i[0]
			var v: Vector2 = i[1]
			var q := PhysicsRayQueryParameters2D.create(a, a + v * 2600.0, 1 | 4, Lamp.cam)
			q.hit_from_inside = false
			var r := uz.intersect_ray(q)
			var b: Vector2 = a + v * 2600.0 if r.is_empty() else r["position"]
			var ay: Node2D = null
			for m in get_tree().get_nodes_in_group("aynalar"):
				if m == i[2]:
					continue
				var u: PackedVector2Array = m.uclar()
				var k: Variant = Geometry2D.segment_intersects_segment(a, b, u[0], u[1])
				if k != null:
					b = k
					ay = m
			_pr.append([a, b])
			if ay and i[3] < 12:
				var u: PackedVector2Array = ay.uclar()
				var n := (u[1] - u[0]).orthogonal().normalized()
				is_l.append([b, v.bounce(n), ay, i[3] + 1])
				if ay.yari:
					is_l.append([b, v, ay, i[3] + 1])
			else:
				_uc.append(b)
	queue_redraw()

func _draw() -> void:
	var v := Vector2.from_angle(deg_to_rad(yon_deg))
	var n := v.orthogonal()
	var tit := 0.92 + 0.08 * sin(_t * 31.0)
	for s in _pr:
		var a := to_local(s[0])
		var b := to_local(s[1])
		draw_line(a, b, Pal.g(1.0, 0.10), KALIN * 3.2)
		draw_line(a, b, Pal.g(1.2, 0.30 * tit), KALIN)
		draw_line(a, b, Pal.g(2.2, 0.95), 3.0)
		var l := a.distance_to(b)   # içinde süzülen toz
		var w := (b - a).normalized()
		for i in int(l / 46.0):
			var d := fmod(i * 46.0 + _t * 22.0, l)
			Ciz.daire(self, a + w * d + w.orthogonal() * sin(i * 2.3 + _t) * 7.0, 1.3, Pal.g(1.4, 0.6))
	for p in _uc:
		var q := to_local(p)
		Ciz.daire(self, q, 16.0 + 2.0 * sin(_t * 17.0), Pal.g(1.4, 0.25))
		Ciz.daire(self, q, 5.0, Pal.g(2.2))
	# mercek yuvası
	draw_colored_polygon(PackedVector2Array([-v * 26.0 - n * 13.0, -v * 26.0 + n * 13.0, v * 2.0 + n * 17.0, v * 2.0 - n * 17.0]), Pal.g(0.3))
	Ciz.egri(self, PackedVector2Array([-v * 26.0 - n * 13.0, v * 2.0 - n * 17.0, v * 2.0 + n * 17.0, -v * 26.0 + n * 13.0, -v * 26.0 - n * 13.0]), Pal.g(0.95), 1.8)
	draw_line(-n * 13.0 + v * 3.0, n * 13.0 + v * 3.0, Pal.g(2.0 if lit() else 0.4), 5.0)
