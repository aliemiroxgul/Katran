extends Node2D
class_name Temas
## Kopuk devre: iki bakır pabuç arasındaki boşluğu SIVI katran (parça ya da Katran) ya da çelik kütük
## kapatır. Katı katran akımı geçirmez. Düğüm konumu = zemin, boşluğun ortası.

var _on := false
var _t := 0.0
var _pl: Creature

func _ready() -> void:
	z_index = 1

func devrede() -> bool:
	return _on

func _kapali() -> bool:
	var ic := func(n: Node2D) -> bool:
		var d := n.global_position - global_position
		return absf(d.x) < 21.0 and absf(d.y) < 14.0
	for p in get_tree().get_nodes_in_group("parcalar"):
		if not p.kati and not p.in_pipe and not p.is_queued_for_deletion() and ic.call(p):
			return true
	for s in get_tree().get_nodes_in_group("sandiklar"):
		if s.metal and ic.call(s):
			return true
	return _pl != null and _pl.form == Creature.Form.LIQUID and not _pl.in_pipe and ic.call(_pl)

func _physics_process(delta: float) -> void:
	_t += delta
	_pl = Mak.oyuncu(self, _pl)
	var o := _kapali()
	if o != _on:
		_on = o
		Ses.cal("kivilcim" if o else "salter", global_position, 6.0 if o else -4.0)
	queue_redraw()

func _draw() -> void:
	for s in [-1.0, 1.0]:
		var x: float = s * 32.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + s * 14.0, 0), Vector2(x + s * 12.0, -9), Vector2(x - s * 6.0, -9), Vector2(x - s * 13.0, 0)]), Pal.g(0.7 if not _on else 1.3))
		draw_line(Vector2(x + s * 12.0, -9), Vector2(x - s * 6.0, -9), Pal.g(1.6), 2.0)
		draw_rect(Rect2(x + (4.0 if s > 0 else -10.0), -26, 6, 17), Pal.g(0.4))
		for i in 3:   # izolatör halkaları
			draw_line(Vector2(x + s * 7.0 - 7.0, -13 - i * 5), Vector2(x + s * 7.0 + 7.0, -13 - i * 5), Pal.g(0.95), 2.2)
	if _on:
		Mak.ark(self, Vector2(-22, -4), Vector2(22, -4), 5.0, Pal.g(2.0, 0.9), 2.0)
		Ciz.daire(self, Vector2(0, -6), 44.0, Pal.g(1.0, 0.10 + 0.04 * sin(_t * 23.0)))
	else:
		if fmod(_t, 1.7) < 0.12:   # boşlukta cılız kıvılcım: burası kopuk
			Mak.ark(self, Vector2(-20, -5), Vector2(20, -5), 9.0, Pal.g(1.3, 0.7), 1.2)
		for i in 4:
			draw_line(Vector2(-15 + i * 9, -1), Vector2(-11 + i * 9, -1), Pal.g(0.6), 1.5)
