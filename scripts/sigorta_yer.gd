extends Node2D
class_name SigortaYer
## Yuvadan sökülmüş sigorta: Katran'ın elinde ya da yerde. Katran eriyince elinden düşer; ızgaradan geçer
## (ince cam), yarıktan sürüklenemez. Yerdeyken E ile alınır.

var tasinan := false
var _v := 0.0
var _a := 0.0
var _pl: Creature
var _t := 0.0

func _ready() -> void:
	add_to_group("bulmaca")
	if tasinan:
		add_to_group("sigorta_el")
	z_index = 4

static func elde(n: Node) -> SigortaYer:
	for s in n.get_tree().get_nodes_in_group("sigorta_el"):
		if not s.is_queued_for_deletion():
			return s
	return null

func sifirla() -> void:
	remove_from_group("sigorta_el")
	queue_free()

func _physics_process(delta: float) -> void:
	_t += delta
	_pl = Mak.oyuncu(self, _pl)
	if _pl == null:
		return
	if tasinan:
		if _pl.form != Creature.Form.SOLID:
			tasinan = false
			remove_from_group("sigorta_el")
			_v = 0.0
			global_position = _pl.global_position + Vector2(0, -14)
			Ses.cal("damla", global_position, 6.0)
		else:
			var h := _pl.global_position + Vector2(_pl.facing * 17.0, -30.0 + sin(_t * 4.0) * 1.5)
			global_position = h if global_position.distance_to(h) > 160.0 else global_position.lerp(h, 1.0 - exp(-22.0 * delta))
			_a = lerpf(_a, 0.25 * _pl.facing, 0.2)
	else:
		_v = minf(_v + 1400.0 * delta, 800.0)
		var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, _v * delta + 9.0), 1)
		var r := get_world_2d().direct_space_state.intersect_ray(q)
		if r.is_empty():
			global_position.y += _v * delta
			_a += delta * 5.0
		else:
			if _v > 200.0:
				Ses.cal("damla", global_position, 6.0)
			_v = 0.0
			global_position.y = r["position"].y - 8.0
			_a = PI * 0.5
			var d := _pl.global_position - global_position
			if absf(d.x) < 34.0 and absf(d.y - 8.0) < 26.0 and _pl.form == Creature.Form.SOLID and Oyun.tus("interact") and elde(self) == null:
				tasinan = true
				add_to_group("sigorta_el")
				Ses.cal("salter", global_position)
	queue_redraw()

static func ciz(ci: CanvasItem, p: Vector2, a: float, n: float) -> void:
	ci.draw_set_transform(p, a)
	Ciz.daire(ci, Vector2.ZERO, 24.0, Pal.g(1.0, 0.10 * n))
	ci.draw_rect(Rect2(-6, -11, 12, 22), Pal.g(0.9 * n, 0.55))
	ci.draw_line(Vector2(0, -11), Vector2(0, 11), Pal.g(2.0 * n), 2.2)
	for y in [-17.0, 10.0]:
		ci.draw_rect(Rect2(-7, y, 14, 7), Pal.g(0.5))
		ci.draw_rect(Rect2(-7, y, 14, 7), Pal.g(1.4), false, 1.4)
	ci.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	ciz(self, Vector2.ZERO, _a, 1.0)
	if not tasinan and _v == 0.0:
		Ciz.yay(self, Vector2.ZERO, 18.0 + 3.0 * sin(_t * 4.0), 0.0, TAU, 24, Pal.g(1.0, 0.4), 1.2)
